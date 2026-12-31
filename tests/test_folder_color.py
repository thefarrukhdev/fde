"""scripts/folder-color.py against a tiny stand-in for Papirus-Dark."""
from __future__ import annotations

import configparser
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parent.parent / "scripts" / "folder-color.py"


class FolderColorTest(unittest.TestCase):
    def setUp(self) -> None:
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        base = Path(temp.name)

        self.source = base / "Papirus-Dark"
        places = self.source / "64x64" / "places"
        places.mkdir(parents=True)
        for name in ("folder-blue.svg", "folder-indigo.svg", "folder-blue-download.svg",
                     "folder-indigo-download.svg", "user-blue-home.svg", "user-indigo-home.svg", "user-trash.svg"):
            (places / name).write_text(name)
        for link, target in (("folder.svg", "folder-blue.svg"), ("inode-directory.svg", "folder.svg"),
                             ("folder-download.svg", "folder-blue-download.svg"), ("user-home.svg", "user-blue-home.svg")):
            (places / link).symlink_to(target)
        (self.source / "index.theme").write_text(
            "[Icon Theme]\nName=Papirus-Dark\nDirectories=64x64/places\n\n"
            "[64x64/places]\nContext=Places\nSize=64\nType=Fixed\n"
        )

        self.data = base / "data"
        self.theme = self.data / "icons" / "Papirus-Dark-FDE"
        # Stand-ins, so that the test can never change the real desktop.
        fake = base / "bin"
        fake.mkdir()
        self.log = base / "calls.log"
        for name in ("kwriteconfig6", "dbus-send"):
            tool = fake / name
            tool.write_text(f'#!/usr/bin/env bash\necho "{name} ${{*: -1}}" >>"{self.log}"\n')
            tool.chmod(0o755)
        self.env = {"PATH": f"{fake}{os.pathsep}{os.environ['PATH']}", "XDG_DATA_HOME": str(self.data), "HOME": str(base)}

    def run_script(self, *args: str) -> subprocess.CompletedProcess[str]:
        command = [sys.executable, "-B", str(SCRIPT), "--source", str(self.source), *args]
        return subprocess.run(command, env=self.env, capture_output=True, text=True, timeout=60)

    def test_dry_run_changes_nothing(self) -> None:
        result = self.run_script()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("Dry run", result.stdout)
        self.assertFalse(self.data.exists())
        self.assertFalse(self.log.exists())

    def test_apply_repoints_every_generic_name(self) -> None:
        result = self.run_script("indigo", "--apply")
        self.assertEqual(result.returncode, 0, result.stderr)
        places = self.theme / "64x64" / "places"
        expected = {
            "folder.svg": "folder-indigo.svg",
            "inode-directory.svg": "folder-indigo.svg",
            "folder-download.svg": "folder-indigo-download.svg",
            "user-home.svg": "user-indigo-home.svg",
        }
        self.assertEqual({p.name: p.read_text() for p in places.iterdir()}, expected)
        index = configparser.ConfigParser()
        index.read(self.theme / "index.theme")
        self.assertTrue(index["Icon Theme"]["Inherits"].startswith("Papirus-Dark,"))
        self.assertEqual(index["64x64/places"]["Size"], "64")
        self.assertIn("kwriteconfig6 Papirus-Dark-FDE", self.log.read_text())

    def test_reapply_replaces_and_remove_restores(self) -> None:
        self.assertEqual(self.run_script("indigo", "--apply").returncode, 0)
        self.assertEqual(self.run_script("indigo", "--apply").returncode, 0)
        self.assertEqual([p.name for p in (self.data / "icons").iterdir()], ["Papirus-Dark-FDE"])
        self.assertEqual(self.run_script("--remove", "--apply").returncode, 0)
        self.assertFalse(self.theme.exists())
        self.assertIn("kwriteconfig6 Papirus-Dark\n", self.log.read_text())

    def test_unknown_colour_lists_the_choices(self) -> None:
        result = self.run_script("chartreuse", "--apply")
        self.assertEqual(result.returncode, 2)
        self.assertIn("indigo", result.stderr)
        self.assertFalse(self.theme.exists())

    def test_a_theme_made_by_someone_else_is_left_alone(self) -> None:
        self.theme.mkdir(parents=True)
        (self.theme / "index.theme").write_text("[Icon Theme]\nName=mine\n")
        for args in (("--apply",), ("--remove", "--apply")):
            self.assertEqual(self.run_script(*args).returncode, 1)
        self.assertEqual((self.theme / "index.theme").read_text(), "[Icon Theme]\nName=mine\n")


if __name__ == "__main__":
    unittest.main()
