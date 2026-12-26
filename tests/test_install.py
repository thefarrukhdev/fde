"""scripts/install.sh, run against a throw-away HOME."""
from __future__ import annotations

import os
import subprocess
import tempfile
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
INSTALL = REPO / "scripts" / "install.sh"


def tracked_home_files() -> list[str]:
    """Repository files that belong somewhere under $HOME."""
    listed = subprocess.run(
        ["git", "-C", str(REPO), "ls-files", "-z"], capture_output=True, text=True, check=True
    ).stdout.split("\0")
    return [
        path
        for path in listed
        if path.startswith((".config/", ".local/"))
        or (path.startswith(".") and "/" not in path and path != ".gitignore")
    ]


class InstallTest(unittest.TestCase):
    def setUp(self) -> None:
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.home = Path(temp.name)

    def run_install(self, *args: str) -> subprocess.CompletedProcess[str]:
        env = {"HOME": str(self.home), "PATH": os.environ["PATH"]}
        return subprocess.run(
            ["bash", str(INSTALL), *args], env=env, capture_output=True, text=True, timeout=60
        )

    def test_dry_run_touches_nothing(self) -> None:
        result = self.run_install()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("Dry run", result.stdout)
        self.assertEqual(list(self.home.iterdir()), [])

    def test_apply_reaches_every_tracked_file(self) -> None:
        result = self.run_install("--apply")
        self.assertEqual(result.returncode, 0, result.stderr)
        missing = [path for path in tracked_home_files() if not (self.home / path).exists()]
        self.assertEqual(missing, [], "add these to the lists in scripts/install.sh")

    def test_tracked_links_stay_inside_the_repository(self) -> None:
        # A link into somebody's home directory works on their machine and nowhere else.
        def git(*args: str) -> str:
            return subprocess.run(
                ["git", "-C", str(REPO), *args], capture_output=True, text=True, check=True
            ).stdout

        for entry in git("ls-files", "-s", "-z").split("\0"):
            if not entry.startswith("120000 "):
                continue
            path = entry.split("\t", 1)[1]
            target = git("cat-file", "-p", f":{path}")
            with self.subTest(path=path):
                self.assertFalse(os.path.isabs(target), target)
                resolved = os.path.normpath(os.path.join(os.path.dirname(path), target))
                self.assertFalse(resolved.startswith(".."), target)

    def test_existing_files_are_kept_in_a_backup(self) -> None:
        (self.home / ".zshrc").write_text("mine\n")
        (self.home / ".config" / "hypr").mkdir(parents=True)
        (self.home / ".config" / "hypr" / "old.conf").write_text("old\n")
        result = self.run_install("--apply")
        self.assertEqual(result.returncode, 0, result.stderr)
        (backup,) = (self.home / ".local" / "state" / "fde").iterdir()
        self.assertEqual((backup / ".zshrc").read_text(), "mine\n")
        self.assertEqual((backup / ".config" / "hypr" / "old.conf").read_text(), "old\n")
        self.assertEqual((self.home / ".zshrc").resolve(), REPO / ".zshrc")

    def test_application_owned_files_are_not_overwritten(self) -> None:
        mine = self.home / ".config" / "mimeapps.list"
        mine.parent.mkdir(parents=True)
        mine.write_text("mine\n")
        self.assertEqual(self.run_install("--apply").returncode, 0)
        self.assertEqual(mine.read_text(), "mine\n")
        self.assertFalse(mine.is_symlink())

    def test_second_run_changes_nothing(self) -> None:
        self.assertEqual(self.run_install("--apply").returncode, 0)
        result = self.run_install("--apply")
        self.assertIn("Everything is already in place", result.stdout)
        self.assertFalse((self.home / ".local" / "state" / "fde").exists())

    def test_unknown_argument_is_rejected(self) -> None:
        result = self.run_install("--force")
        self.assertEqual(result.returncode, 2)
        self.assertEqual(list(self.home.iterdir()), [])


if __name__ == "__main__":
    unittest.main()
