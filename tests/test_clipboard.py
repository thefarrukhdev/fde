"""hypr/scripts/clipboard.py with cliphist, wl-copy and hyprctl replaced."""
from __future__ import annotations

import io
import os
import struct
import sys
import tempfile
import unittest
from contextlib import redirect_stderr
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / ".config/hypr/scripts"))

import clipboard  # noqa: E402

PNG = b"\x89PNG\r\n\x1a\n" + struct.pack(">I", 13) + b"IHDR" + struct.pack(">II", 640, 480) + bytes(9)
IMAGE_PREVIEW = "[[ binary data 12 KiB png 640x480 ]]"


class FakeCliphist:
    """Stands in for clipboard.run: a history of {id: bytes}."""

    def __init__(self, history: dict[str, bytes]) -> None:
        self.history = history
        self.calls: list[tuple[list[str], bytes | None]] = []

    def __call__(self, args: list[str], stdin: bytes | None = None) -> bytes:
        self.calls.append((args, stdin))
        if args[-1] == "list":
            lines = []
            for ident, data in self.history.items():
                preview = IMAGE_PREVIEW if data == PNG else " ".join(data.decode().split())
                lines.append(f"{ident}\t{preview}")
            return "\n".join(lines).encode()
        if args[-1] == "decode":
            assert stdin
            ident = stdin.decode().split("\t")[0]
            if ident not in self.history:
                raise clipboard.ClipboardError("cliphist xato qaytardi (1)")
            return self.history[ident]
        return b""


class ClipboardTest(unittest.TestCase):
    def setUp(self) -> None:
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        root = Path(temp.name)
        env = mock.patch.dict(os.environ, {"XDG_STATE_HOME": str(root / "state"), "XDG_RUNTIME_DIR": str(root / "run")})
        env.start()
        self.addCleanup(env.stop)

    def use_history(self, history: dict[str, bytes]) -> FakeCliphist:
        fake = FakeCliphist(history)
        patch = mock.patch.object(clipboard, "run", fake)
        patch.start()
        self.addCleanup(patch.stop)
        return fake

    def test_kinds(self) -> None:
        cases = {
            IMAGE_PREVIEW: "image",
            "[[ binary data 2 KiB ]]": "binary",
            "https://example.com/a?b=1": "link",
            "www.example.com": "link",
            "#7c8cf8": "color",
            "rgb(10, 20, 30)": "color",
            "see https://example.com today": "text",
            "#1234567": "text",
            "rgb(999, 0, 0)": "text",
        }
        for preview, kind in cases.items():
            with self.subTest(preview=preview):
                self.assertEqual(clipboard.classify(preview).kind, kind)
        self.assertEqual(clipboard.classify(IMAGE_PREVIEW).detail, "PNG · 640×480 · 12 KiB")
        self.assertEqual(clipboard.classify("https://user@example.com/x").detail, "example.com")

    def test_swatch_is_in_qt_order(self) -> None:
        self.assertEqual(clipboard.swatch_of("#abc"), "#ffaabbcc")
        self.assertEqual(clipboard.swatch_of("#11223380"), "#80112233")     # CSS puts alpha last
        self.assertEqual(clipboard.swatch_of("hsl(0, 100%, 50%)"), "#ffff0000")

    def test_passwords_and_tokens_are_flagged(self) -> None:
        # Assembled at run time so that secret scanners do not trip over this file.
        for text in (
            "Demo-Passw0rd!",
            "Abcdef12",
            "ghp_" + "x" * 36,
            "sk-" + "a1" * 20,
            "eyJhbGciOi.eyJzdWIiOi.c2lnbmF0dXJl",
            "-----BEGIN OPENSSH " + "PRIVATE KEY----- abc",
        ):
            with self.subTest(text=text):
                self.assertTrue(clipboard.looks_secret(text))

    def test_ordinary_text_is_not_flagged(self) -> None:
        for text in (
            "hello world",
            "password",
            "Salom dunyo 2026",
            "https://Example.com/Path1",
            "/home/User/File1.txt",
            "Someone99@example.com",
            "#A1b2C3",
            "550e8400-e29b-41d4-a716-446655440000",
            "80e08b6f4773168f03de55",
        ):
            with self.subTest(text=text):
                self.assertFalse(clipboard.looks_secret(text))

    def test_list_has_thumbnails_and_prunes_stale_ones(self) -> None:
        self.use_history({"2": PNG, "1": b"first"})
        stale = clipboard.private_dir(clipboard.thumb_dir()) / "old.png"
        stale.write_bytes(b"x")
        image, text = clipboard.entries()
        self.assertEqual((image.key, image.kind, text.key, text.preview), ("h:2", "image", "h:1", "first"))
        self.assertEqual(Path(image.image).read_bytes(), PNG)
        self.assertEqual(Path(image.image).stat().st_mode & 0o777, 0o600)
        self.assertFalse(stale.exists())

    def test_pin_keeps_a_private_copy_and_is_listed_once(self) -> None:
        fake = self.use_history({"1": b"keep me"})
        clipboard.toggle_pin("h:1")
        (pinned,) = clipboard.entries()
        self.assertTrue(pinned.pinned)
        self.assertEqual(clipboard.pin_path(pinned.key).stat().st_mode & 0o777, 0o600)
        fake.history.clear()                                     # rotated out of the history
        self.assertEqual(clipboard.content(pinned.key), b"keep me")
        clipboard.toggle_pin(pinned.key)
        self.assertEqual(clipboard.entries(), [])

    def test_wipe_keeps_pins(self) -> None:
        fake = self.use_history({"1": b"pinned", "2": PNG})
        clipboard.toggle_pin("h:1")
        clipboard.entries()
        clipboard.wipe()
        self.assertIn((["cliphist", "wipe"], None), fake.calls)
        self.assertFalse(clipboard.thumb_dir().exists())
        self.assertEqual(len(clipboard.pinned_items()), 1)

    def test_delete_names_one_entry(self) -> None:
        fake = self.use_history({})
        clipboard.delete("h:12")
        self.assertEqual(fake.calls, [(["cliphist", "delete"], b"12\t\n")])

    def test_keys_cannot_escape(self) -> None:
        self.use_history({})
        for key in ("p:../../etc/passwd", "p:abc", "h:1;rm", "h:", "x:1"):
            with self.subTest(key=key), self.assertRaises(clipboard.ClipboardError):
                clipboard.delete(key)

    def test_show_caps_long_text(self) -> None:
        self.use_history({"1": ("a\n" * 5000).encode()})
        shown = clipboard.show("h:1")
        self.assertEqual((shown["chars"], shown["lines"], shown["truncated"]), (10000, 5001, True))
        self.assertEqual(len(str(shown["text"])), clipboard.SHOW_LIMIT)

    def test_terminals_paste_with_shift_except_images(self) -> None:
        self.assertEqual(clipboard.paste_mods("kitty", False), "CTRL SHIFT")
        self.assertEqual(clipboard.paste_mods("kitty", True), "CTRL")
        self.assertEqual(clipboard.paste_mods("google-chrome", False), "CTRL")

    def test_copy_declares_text_but_lets_wl_copy_detect_images(self) -> None:
        with mock.patch.object(clipboard.subprocess, "run") as run:
            run.return_value.returncode = 0
            clipboard.copy("salom".encode())
            clipboard.copy(PNG)
        self.assertEqual(run.call_args_list[0].args[0], ["wl-copy", "--type", "text/plain;charset=utf-8"])
        self.assertEqual(run.call_args_list[1].args[0], ["wl-copy"])

    def test_only_links_are_opened(self) -> None:
        self.use_history({"1": b"file:///etc/passwd", "2": b"www.example.com"})
        with mock.patch.object(clipboard.subprocess, "Popen") as popen:
            with self.assertRaises(clipboard.ClipboardError):
                clipboard.open_link("h:1")
            clipboard.open_link("h:2")
        self.assertEqual(popen.call_args.args[0], ["xdg-open", "https://www.example.com"])

    def test_unknown_command(self) -> None:
        with redirect_stderr(io.StringIO()):
            self.assertEqual(clipboard.main(["frobnicate"]), 2)


if __name__ == "__main__":
    unittest.main()
