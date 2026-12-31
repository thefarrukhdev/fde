"""The help panel's list (shortcuts.lua) must cover every bind of keybinds.lua."""
import json
import re
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SCRIPT = ROOT / ".config/hypr/scripts/shortcuts.lua"
KEYBINDS = ROOT / ".config/hypr/conf/keybinds.lua"
PANEL = ROOT / ".config/quickshell/ShortcutsPanel.qml"


def listing(keybinds):
    out = subprocess.run(["lua", str(SCRIPT), str(keybinds)], check=True, capture_output=True, text=True)
    return json.loads(out.stdout)


@unittest.skipUnless(shutil.which("lua"), "lua is not installed")
class ShortcutsTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rows = listing(KEYBINDS)
        cls.by_text = {(r["category"], r["text"]): r for r in cls.rows}

    def test_every_bind_has_a_category_the_panel_knows(self):
        order = re.search(r"property var order: \[(.*?)\]", PANEL.read_text(), re.S).group(1)
        known = set(re.findall(r'"([^"]+)"', order))
        # A bind without a "Category: text" description falls back to "Boshqa".
        unknown = [(r["category"], r["text"]) for r in self.rows if r["category"] not in known]
        self.assertEqual(unknown, [])

    def test_help_key_opens_the_panel(self):
        rows = [r for r in self.rows if r["command"] == "qs ipc call shortcuts toggle"]
        self.assertEqual([r["combos"] for r in rows], [[["SUPER", "/"]]])

    def test_loops_and_arrows_merge_into_one_row(self):
        self.assertEqual(self.by_text["Ish stollari", "Raqamli ish stoliga o'tish"]["combos"], [["SUPER", "1…0"]])
        self.assertEqual(self.by_text["Oynalar", "Fokusni o'tkazish"]["combos"], [["SUPER", "← → ↑ ↓"]])
        self.assertEqual(self.by_text["Oynalar", "Fokusni o'tkazish"]["command"], "")

    def test_weather_rows_carry_the_command_the_badge_compares(self):
        commands = {r["command"] for r in self.rows if r["category"] == "Ob-havo"}
        self.assertEqual(commands, {f"qs ipc call weather {m}" for m in ("snow", "rain", "stars", "aurora", "auto")})

    def test_wiping_the_clipboard_is_not_clickable(self):
        self.assertFalse([r for r in self.rows if "--wipe" in r["command"]])

    def test_awkward_commands_stay_valid_json(self):
        with tempfile.TemporaryDirectory() as tmp:
            fake = Path(tmp) / "keybinds.lua"
            fake.write_text("hl.bind('SUPER + X', hl.dsp.exec_cmd('echo \"a\\\\b\"\\n✂️'), { description = 'Tizim: \"q\"' })\n"
                            "hl.bind('SUPER + Y', hl.dsp.window.close())\n")
            rows = listing(fake)
        self.assertEqual(rows[0]["command"], 'echo "a\\b"\n✂️')
        self.assertEqual(rows[0]["text"], '"q"')
        self.assertEqual((rows[1]["category"], rows[1]["command"]), ("Boshqa", ""))


if __name__ == "__main__":
    unittest.main()
