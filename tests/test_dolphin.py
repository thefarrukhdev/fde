"""The files that shape Dolphin on a fresh machine."""
from __future__ import annotations

import configparser
import re
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
PRESET = REPO / ".config/fde-presets/midnight-slate/konsole.colorscheme"
SEED = REPO / ".local/share/konsole/FDE.colorscheme"
TEMPLATE = REPO / ".config/matugen/templates/konsole.colorscheme.tpl"


def ini(path: Path) -> configparser.ConfigParser:
    parser = configparser.ConfigParser(interpolation=None)
    parser.optionxform = str  # type: ignore[assignment, method-assign]
    parser.read_string(path.read_text(encoding="utf-8"))
    return parser


def sections(path: Path) -> list[str]:
    return re.findall(r"^\[([^\]]+)\]$", path.read_text(encoding="utf-8"), re.M)


class DolphinSeedTest(unittest.TestCase):
    def test_first_start_is_not_mistaken_for_an_old_install(self) -> None:
        # With "Version=" present Dolphin skips its first-run layout and opens every panel at once.
        self.assertNotIn("Version", ini(REPO / ".config/dolphinrc")["General"])

    def test_git_status_is_enabled(self) -> None:
        self.assertEqual(ini(REPO / ".config/dolphinrc")["VersionControl"]["enabledPlugins"], "Git")


class TerminalPanelTest(unittest.TestCase):
    def test_every_theme_source_defines_the_same_colours(self) -> None:
        self.assertEqual(sections(PRESET), sections(TEMPLATE))
        self.assertEqual(SEED.read_text(), PRESET.read_text())

    def test_the_default_profile_and_its_colours_exist(self) -> None:
        profile_name = ini(REPO / ".config/konsolerc")["Desktop Entry"]["DefaultProfile"]
        profile = ini(REPO / ".local/share/konsole" / profile_name)
        self.assertTrue((REPO / ".local/share/konsole" / f"{profile['Appearance']['ColorScheme']}.colorscheme").is_file())


if __name__ == "__main__":
    unittest.main()
