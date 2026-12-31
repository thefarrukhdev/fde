"""The menu cascade style: built by scripts/menu-cascade.sh, then driven frame by frame."""
from __future__ import annotations

import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
SCRIPT = REPO / "scripts" / "menu-cascade.sh"


def has_qt_toolchain() -> bool:
    if not (shutil.which("g++") and shutil.which("pkg-config")):
        return False
    return subprocess.run(["pkg-config", "--exists", "Qt6Widgets"], check=False).returncode == 0


@unittest.skipUnless(has_qt_toolchain(), "needs g++ and the Qt 6 development files")
class MenuCascadeTest(unittest.TestCase):
    temp: tempfile.TemporaryDirectory[str]
    home: Path
    env: dict[str, str]
    harness: Path

    @classmethod
    def setUpClass(cls) -> None:
        cls.temp = tempfile.TemporaryDirectory()
        base = Path(cls.temp.name)
        cls.home = base / "home"
        fake = base / "bin"
        cls.home.mkdir()
        fake.mkdir()
        # A stand-in, so that the test can never restyle the real desktop.
        (fake / "kwriteconfig6").write_text(f'#!/usr/bin/env bash\necho "${{*: -1}}" >>"{base / "style.log"}"\n')
        (fake / "kwriteconfig6").chmod(0o755)
        cls.env = {"PATH": f"{fake}{os.pathsep}{os.environ['PATH']}", "HOME": str(cls.home)}
        built = subprocess.run(["bash", str(SCRIPT), "--apply"], env=cls.env, capture_output=True, text=True, timeout=600)
        if built.returncode:
            raise AssertionError(built.stderr)

        cls.harness = base / "harness"
        flags = subprocess.run(["pkg-config", "--cflags", "--libs", "Qt6Widgets"], capture_output=True, text=True, check=True)
        subprocess.run(
            ["g++", "-std=c++17", "-fPIC", str(REPO / "tests" / "cascade_harness.cpp"), "-o", str(cls.harness),
             *flags.stdout.split()],
            check=True, timeout=600,
        )

    @classmethod
    def tearDownClass(cls) -> None:
        cls.temp.cleanup()

    def frames(self, *times: int, base: str = "Fusion") -> dict[int, list[tuple[int, int]]]:
        env = {
            **self.env,
            "QT_QPA_PLATFORM": "offscreen",
            "QT_PLUGIN_PATH": str(self.home / ".local/lib/qt6/plugins"),
            "FDE_CASCADE_BASE": base,
            "XDG_CONFIG_HOME": str(self.home / ".config"),
            "XDG_RUNTIME_DIR": self.temp.name,
        }
        run = subprocess.run(
            [str(self.harness), "-style", "fde-cascade", "-", *map(str, times)],
            env=env, capture_output=True, text=True, timeout=120,
        )
        self.assertEqual(run.returncode, 0, run.stdout + run.stderr)
        result = {}
        for line in run.stdout.splitlines():
            ms, *items = line.split()
            result[int(ms)] = [(int(painted), int(top)) for painted, top in (item.split(":") for item in items)]
        return result

    def test_items_arrive_one_after_another(self) -> None:
        frames = self.frames(0, 100, 1000)
        self.assertEqual([painted for painted, _ in frames[0]], [0] * 10)
        self.assertGreater(frames[100][0][0], 0)        # the first item is already there
        self.assertEqual(frames[100][-1][0], 0)         # the last one has not started
        self.assertTrue(all(painted > 0 for painted, _ in frames[1000]))

    def test_fades_over_kvantum_which_resets_painter_opacity(self) -> None:
        # Falls back to Fusion where Kvantum is not installed.
        frames = self.frames(0, 1000, base="kvantum")
        self.assertEqual([painted for painted, _ in frames[0]], [0] * 10)
        self.assertTrue(all(painted > 0 for painted, _ in frames[1000]))

    def test_an_item_rises_into_place(self) -> None:
        frames = self.frames(40, 1000)
        self.assertGreater(frames[40][0][1], frames[1000][0][1])

    def test_script_selected_the_style_and_can_undo_it(self) -> None:
        log = Path(self.temp.name) / "style.log"
        self.assertEqual(log.read_text().split()[0], "fde-cascade")
        with tempfile.TemporaryDirectory() as other:
            env = {**self.env, "HOME": other}
            dry = subprocess.run(["bash", str(SCRIPT)], env=env, capture_output=True, text=True, timeout=60)
            self.assertIn("Dry run", dry.stdout)
            self.assertEqual(list(Path(other).iterdir()), [])
            undone = subprocess.run(["bash", str(SCRIPT), "--remove", "--apply"], env=env, capture_output=True, timeout=60)
            self.assertEqual(undone.returncode, 0)
        self.assertEqual(log.read_text().split()[-1], "kvantum")


if __name__ == "__main__":
    unittest.main()
