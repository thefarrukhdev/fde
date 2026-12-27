"""Package lists, scripts/install-system.sh and scripts/desktop-settings.sh."""
from __future__ import annotations

import os
import re
import subprocess
import tempfile
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
PACKAGE_LISTS = ("desktop.txt", "aur.txt", "laptop-fx506hm.txt")


def lines(name: str) -> list[str]:
    return (REPO / "packages" / name).read_text(encoding="utf-8").splitlines()


def files_below(root: Path) -> dict[str, bytes]:
    return {str(p.relative_to(root)): p.read_bytes() for p in root.rglob("*") if p.is_file()}


class PackageListTest(unittest.TestCase):
    def test_lists_can_be_piped_into_pacman(self) -> None:
        # "pacman -S - < file" takes every line as a package name: no comments, no blanks.
        for name in PACKAGE_LISTS:
            with self.subTest(name=name):
                entries = lines(name)
                self.assertEqual(entries, sorted(set(entries)))
                for entry in entries:
                    self.assertRegex(entry, r"^[a-z0-9][a-z0-9@._+-]*$")

    def test_no_package_is_listed_twice(self) -> None:
        everything = [entry for name in PACKAGE_LISTS for entry in lines(name)]
        self.assertEqual(len(everything), len(set(everything)))

    def test_extension_ids(self) -> None:
        for entry in lines("vscode-extensions.txt"):
            self.assertRegex(entry, re.compile(r"^[a-z0-9-]+\.[a-z0-9-]+$", re.IGNORECASE))


class InstallSystemTest(unittest.TestCase):
    def setUp(self) -> None:
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        base = Path(temp.name)
        self.root = base / "root"
        self.root.mkdir()
        self.stock = base / "stock"
        self.stock.mkdir()
        for name in ("box", "lock"):
            (self.stock / f"{name}.png").write_bytes(name.encode())

    def run_script(self, *args: str) -> subprocess.CompletedProcess[str]:
        env = {"PATH": os.environ["PATH"], "DESTDIR": str(self.root), "FDE_STOCK_THEME": str(self.stock)}
        script = REPO / "scripts" / "install-system.sh"
        return subprocess.run(["bash", str(script), *args], env=env, capture_output=True, text=True, timeout=60)

    def test_splash_gets_every_picture_it_loads(self) -> None:
        theme = "usr/share/plymouth/themes/arch-kali-white"
        script = (REPO / "system" / "common" / theme / "arch-kali-white.script").read_text(encoding="utf-8")
        self.assertEqual(self.run_script("--apply").returncode, 0)
        for name in set(re.findall(r'Image\("([^"]+)"\)', script)):
            with self.subTest(name=name):
                self.assertTrue((self.root / theme / name).is_file())

    def test_dry_run_touches_nothing(self) -> None:
        result = self.run_script("--laptop")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("Dry run", result.stdout)
        self.assertEqual(list(self.root.iterdir()), [])

    def test_common_files_only_unless_laptop_is_asked_for(self) -> None:
        result = self.run_script("--apply")
        self.assertEqual(result.returncode, 0, result.stderr)
        installed = files_below(self.root)
        common = files_below(REPO / "system" / "common")
        self.assertEqual({path: installed.get(path) for path in common}, common)
        laptop = files_below(REPO / "system" / "laptop-fx506hm")
        self.assertFalse(set(laptop) & set(installed))
        self.assertIn("usr/share/plymouth/themes/arch-kali-white/box.png", installed)
        self.assertEqual(self.run_script("--apply", "--laptop").returncode, 0)
        self.assertLessEqual(set(laptop), set(files_below(self.root)))

    def test_replaced_files_are_backed_up_and_reruns_are_quiet(self) -> None:
        mine = self.root / "etc" / "sddm.conf.d" / "theme.conf"
        mine.parent.mkdir(parents=True)
        mine.write_text("mine\n")
        self.assertEqual(self.run_script("--apply").returncode, 0)
        (backup,) = (self.root / "var" / "backups").iterdir()
        self.assertEqual((backup / "etc" / "sddm.conf.d" / "theme.conf").read_text(), "mine\n")
        self.assertIn("Everything is already in place", self.run_script("--apply").stdout)

    def test_unknown_argument_is_rejected(self) -> None:
        self.assertEqual(self.run_script("--force").returncode, 2)


class DesktopSettingsTest(unittest.TestCase):
    def setUp(self) -> None:
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.bin = Path(temp.name)
        self.log = self.bin / "set.log"
        # A stand-in so that the test can never change the real desktop.
        fake = self.bin / "gsettings"
        fake.write_text(f'#!/usr/bin/env bash\nif [[ $1 == set ]]; then echo "$3" >>"{self.log}"; else echo 24; fi\n')
        fake.chmod(0o755)

    def run_script(self, *args: str) -> subprocess.CompletedProcess[str]:
        env = {"PATH": f"{self.bin}{os.pathsep}{os.environ['PATH']}"}
        script = REPO / "scripts" / "desktop-settings.sh"
        return subprocess.run(["bash", str(script), *args], env=env, capture_output=True, text=True, timeout=60)

    def test_dry_run_sets_nothing(self) -> None:
        result = self.run_script()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("Dry run", result.stdout)
        self.assertFalse(self.log.exists())

    def test_apply_sets_only_what_differs(self) -> None:
        self.assertEqual(self.run_script("--apply").returncode, 0)
        changed = self.log.read_text().split()
        self.assertIn("color-scheme", changed)
        self.assertNotIn("cursor-size", changed)          # the stand-in already answers 24


if __name__ == "__main__":
    unittest.main()
