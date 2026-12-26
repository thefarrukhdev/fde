"""The JSON(C) configs must parse: one stray comma and Waybar or SwayNC will not start."""
from __future__ import annotations

import json
import re
import unittest
from pathlib import Path

CONFIG = Path(__file__).resolve().parent.parent / ".config"

# Strings are matched first so that "//" inside a URL is not taken for a comment.
_COMMENTS = re.compile(r'("(?:\\.|[^"\\])*")|//[^\n]*|/\*.*?\*/', re.S)
_TRAILING_COMMA = re.compile(r'("(?:\\.|[^"\\])*")|,(?=\s*[}\]])')


def load_jsonc(path: Path) -> object:
    text = _COMMENTS.sub(lambda m: m.group(1) or "", path.read_text(encoding="utf-8"))
    return json.loads(_TRAILING_COMMA.sub(lambda m: m.group(1) or "", text))


def config_files() -> list[Path]:
    waybar = CONFIG / "waybar"
    return sorted(
        {
            *CONFIG.rglob("*.json"),
            *CONFIG.rglob("*.jsonc"),
            waybar / "config",
            *waybar.glob("modes/*/config"),
            *waybar.glob("variants/*.config"),
        }
    )


class ConfigTest(unittest.TestCase):
    def test_json_configs_parse(self) -> None:
        for path in config_files():
            with self.subTest(path=str(path.relative_to(CONFIG))):
                load_jsonc(path)


if __name__ == "__main__":
    unittest.main()
