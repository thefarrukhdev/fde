#!/usr/bin/env python3
"""Backend of the clipboard panel (quickshell/ClipboardPanel.qml), on top of cliphist.

  list                 print pinned and history entries as JSON
  show KEY             print one entry in full (capped) as JSON
  use KEY [--paste]    put the entry on the clipboard, optionally paste it
  open KEY             open a link entry in the browser
  delete KEY           remove it from the history (or unpin it)
  pin KEY              toggle: keep a copy outside the rotating history
  wipe                 clear the history and the thumbnails; pins stay

KEY is "h:<cliphist id>" or "p:<digest>".
"""

from __future__ import annotations

import colorsys
import hashlib
import json
import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import time
from dataclasses import asdict, dataclass
from pathlib import Path

PREVIEW_WIDTH = 400          # characters cliphist returns per entry, also what search sees
SHOW_LIMIT = 6000            # characters shown in the preview pane
PIN_LIMIT = 10 * 1024 * 1024
PASTE_DELAY = 0.15           # let focus return to the window below the panel
TERMINALS = {"kitty", "foot", "alacritty", "org.wezfurlong.wezterm", "com.mitchellh.ghostty", "org.kde.konsole"}

_IMAGE_PREVIEW = re.compile(r"^\[\[ binary data (\d+(?:\.\d+)?) (B|KiB|MiB) (\w+) (\d+)x(\d+) \]\]$")
_LINK = re.compile(r"^(?:(?:https?|ftp)://|www\.)\S+$", re.IGNORECASE)
_HEX = re.compile(r"^#(?:[0-9a-f]{3}|[0-9a-f]{6}|[0-9a-f]{8})$", re.IGNORECASE)
_RGB = re.compile(r"^rgba?\(\s*(\d{1,3})\s*,\s*(\d{1,3})\s*,\s*(\d{1,3})\s*(?:,\s*[\d.]+\s*)?\)$", re.IGNORECASE)
_HSL = re.compile(r"^hsla?\(\s*(\d{1,3})\s*,\s*(\d{1,3})%\s*,\s*(\d{1,3})%\s*(?:,\s*[\d.]+\s*)?\)$", re.IGNORECASE)
_TOKEN = re.compile(
    r"^(?:ghp_|gho_|ghs_|github_pat_|glpat-|sk-|xox[abprs]-|AKIA|AIza|ya29\.)[\w./+=-]{12,}$"
    r"|^eyJ[\w-]+\.[\w-]+\.[\w-]+$"
)
_KEY_BLOCK = re.compile(r"-----BEGIN [A-Z ]*PRIVATE KEY-----")


class ClipboardError(Exception):
    """A message that is safe to show to the user (never contains clipboard data)."""


@dataclass(frozen=True)
class Item:
    key: str
    kind: str            # text | link | color | image | binary
    preview: str
    detail: str = ""
    secret: bool = False
    pinned: bool = False
    image: str = ""      # file to draw for image entries
    swatch: str = ""     # #AARRGGBB for color entries


# ── Classification ───────────────────────────────────────────────────────────


def swatch_of(text: str) -> str:
    """CSS color -> Qt's #AARRGGBB, or "" if the text is not a color."""
    if _HEX.match(text):
        digits = text[1:]
        if len(digits) == 3:
            digits = "".join(c * 2 for c in digits)
        alpha = digits[6:8] or "ff"
        return f"#{alpha}{digits[:6]}".lower()
    if match := _RGB.match(text):
        r, g, b = (int(v) for v in match.groups())
        return f"#ff{r:02x}{g:02x}{b:02x}" if max(r, g, b) <= 255 else ""
    if match := _HSL.match(text):
        h, s, light = (int(v) for v in match.groups())
        if h > 360 or s > 100 or light > 100:
            return ""
        r, g, b = (round(v * 255) for v in colorsys.hls_to_rgb(h / 360, light / 100, s / 100))
        return f"#ff{r:02x}{g:02x}{b:02x}"
    return ""


def looks_secret(text: str) -> bool:
    """Heuristic for passwords and tokens: they are masked on screen, not removed."""
    if _KEY_BLOCK.search(text):
        return True
    if _TOKEN.match(text):
        return True
    if not 8 <= len(text) <= 64 or any(c.isspace() for c in text):
        return False
    if _LINK.match(text) or swatch_of(text) or text.startswith(("/", "~", "./")) or "://" in text:
        return False
    if re.match(r"^[^@]+@[^@]+\.[a-z]{2,}$", text, re.IGNORECASE):
        return False
    has_digit = any(c.isdigit() for c in text)
    has_lower = any(c.islower() for c in text)
    has_upper = any(c.isupper() for c in text)
    has_symbol = any(c in "!@#$%^&*+=?|" for c in text)
    return has_digit and (has_lower or has_upper) and (has_symbol or (has_lower and has_upper))


def classify(preview: str) -> Item:
    """Everything that can be told from cliphist's one-line preview (key left empty)."""
    if match := _IMAGE_PREVIEW.match(preview):
        size, unit, fmt, width, height = match.groups()
        return Item("", "image", "Rasm", f"{fmt.upper()} · {width}×{height} · {size} {unit}")
    if preview.startswith("[[ binary data"):
        return Item("", "binary", "Binar ma'lumot", preview.strip("[] ").removeprefix("binary data "))
    text = preview.strip()
    if swatch := swatch_of(text):
        return Item("", "color", text, swatch=swatch)
    if _LINK.match(text):
        host = re.sub(r"^[a-z]+://", "", text, flags=re.IGNORECASE).split("/")[0].split("@")[-1]
        return Item("", "link", text, host)
    return Item("", "text", preview, secret=looks_secret(text))


def image_info(data: bytes) -> tuple[str, str] | None:
    """(format, "WxH" or "") for data that is an image we can draw."""
    if data.startswith(b"\x89PNG\r\n\x1a\n") and len(data) >= 24:
        width, height = struct.unpack(">II", data[16:24])
        return "png", f"{width}×{height}"
    if data.startswith(b"\xff\xd8\xff"):
        return "jpeg", ""
    if data[:6] in (b"GIF87a", b"GIF89a"):
        width, height = struct.unpack("<HH", data[6:10])
        return "gif", f"{width}×{height}"
    if data.startswith(b"RIFF") and data[8:12] == b"WEBP":
        return "webp", ""
    if data.startswith(b"BM"):
        return "bmp", ""
    return None


def human_size(size: int) -> str:
    if size < 1024:
        return f"{size} B"
    if size < 1024 * 1024:
        return f"{size / 1024:.0f} KiB"
    return f"{size / 1024 / 1024:.1f} MiB"


# ── Processes and places ─────────────────────────────────────────────────────


def run(args: list[str], stdin: bytes | None = None) -> bytes:
    try:
        done = subprocess.run(args, input=stdin, capture_output=True, timeout=20)
    except (OSError, subprocess.TimeoutExpired) as error:
        raise ClipboardError(f"{args[0]} ishlamadi: {type(error).__name__}") from error
    if done.returncode != 0:
        raise ClipboardError(f"{args[0]} xato qaytardi ({done.returncode})")
    return done.stdout


def pin_dir() -> Path:
    state = os.environ.get("XDG_STATE_HOME") or str(Path.home() / ".local/state")
    return Path(state) / "fde" / "clipboard-pins"


def thumb_dir() -> Path:
    base = os.environ.get("XDG_RUNTIME_DIR") or f"{tempfile.gettempdir()}/fde-{os.getuid()}"
    return Path(base) / "fde-clipboard"


def private_dir(path: Path) -> Path:
    path.mkdir(parents=True, exist_ok=True, mode=0o700)
    path.chmod(0o700)
    return path


def write_private(path: Path, data: bytes) -> None:
    descriptor = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(descriptor, "wb") as handle:
        handle.write(data)


# ── Entries ──────────────────────────────────────────────────────────────────


def history_id(key: str) -> str:
    if not (match := re.fullmatch(r"h:(\d+)", key)):
        raise ClipboardError("noto'g'ri kalit")
    return match.group(1)


def pin_path(key: str) -> Path:
    if not re.fullmatch(r"p:[0-9a-f]{24}", key):
        raise ClipboardError("noto'g'ri kalit")
    return pin_dir() / key[2:]


def content(key: str) -> bytes:
    if key.startswith("p:"):
        try:
            return pin_path(key).read_bytes()
        except OSError as error:
            raise ClipboardError("qadalgan yozuv topilmadi") from error
    return run(["cliphist", "decode"], stdin=f"{history_id(key)}\t\n".encode())


def pinned_items() -> list[Item]:
    try:
        files = sorted(pin_dir().iterdir(), key=lambda p: p.stat().st_mtime, reverse=True)
    except FileNotFoundError:
        return []
    items: list[Item] = []
    for path in files:
        if not re.fullmatch(r"[0-9a-f]{24}", path.name):
            continue
        data = path.read_bytes()
        if info := image_info(data):
            fmt, dims = info
            detail = " · ".join(part for part in (fmt.upper(), dims, human_size(len(data))) if part)
            item = Item("", "image", "Rasm", detail, image=str(path))
        else:
            text = " ".join(data[: PREVIEW_WIDTH * 4].decode("utf-8", "replace").split())
            item = classify(text[:PREVIEW_WIDTH])
        items.append(Item(**{**asdict(item), "key": f"p:{path.name}", "pinned": True}))
    return items


def thumbnail(key: str, preview: str) -> str:
    """Decode an image entry into the runtime directory (tmpfs, private) once."""
    match = _IMAGE_PREVIEW.match(preview)
    assert match
    size, _, fmt, width, height = match.groups()
    path = private_dir(thumb_dir()) / f"{history_id(key)}-{width}x{height}-{size}.{fmt}"
    if not path.exists():
        write_private(path, content(key))
    return str(path)


def history_items() -> list[Item]:
    listing = run(["cliphist", "-preview-width", str(PREVIEW_WIDTH), "list"]).decode("utf-8", "replace")
    items: list[Item] = []
    for line in listing.splitlines():
        ident, tab, preview = line.partition("\t")
        if not tab or not ident.isdigit():
            continue
        item = classify(preview)
        image = ""
        if item.kind == "image":
            try:
                image = thumbnail(f"h:{ident}", preview)
            except (ClipboardError, OSError):
                image = ""          # the row still works, only without a picture
        items.append(Item(**{**asdict(item), "key": f"h:{ident}", "image": image}))
    return items


def prune_thumbnails(keep: set[str]) -> None:
    try:
        for path in thumb_dir().iterdir():
            if str(path) not in keep:
                path.unlink(missing_ok=True)
    except FileNotFoundError:
        pass


def entries() -> list[Item]:
    pins = pinned_items()
    history = history_items()
    prune_thumbnails({item.image for item in history if item.image})
    # A pinned entry that is still in the history is listed once, as pinned.
    seen = {(item.kind, item.preview.strip(), item.detail) for item in pins}
    return pins + [i for i in history if (i.kind, i.preview.strip(), i.detail) not in seen]


def show(key: str) -> dict[str, object]:
    data = content(key)
    if image_info(data):
        return {"key": key, "text": "", "chars": 0, "lines": 0, "truncated": False}
    text = data.decode("utf-8", "replace")
    return {
        "key": key,
        "text": text[:SHOW_LIMIT],
        "chars": len(text),
        "lines": text.count("\n") + 1,
        "truncated": len(text) > SHOW_LIMIT,
    }


# ── Actions ──────────────────────────────────────────────────────────────────


def copy(data: bytes) -> None:
    args = ["wl-copy"]
    if not image_info(data):
        try:
            data.decode("utf-8")
            args += ["--type", "text/plain;charset=utf-8"]
        except UnicodeDecodeError:
            pass
    # wl-copy stays behind to serve the selection: capturing its output would hang.
    done = subprocess.run(args, input=data, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=20)
    if done.returncode != 0:
        raise ClipboardError("wl-copy xato qaytardi")


def paste_mods(window_class: str, is_image: bool) -> str:
    # Terminals paste text with Ctrl+Shift+V; programs inside them read images on Ctrl+V.
    return "CTRL SHIFT" if window_class.lower() in TERMINALS and not is_image else "CTRL"


def paste(is_image: bool) -> None:
    window = json.loads(run(["hyprctl", "activewindow", "-j"]) or b"{}")
    if not window.get("class"):
        return                      # empty workspace: the entry is on the clipboard anyway
    mods = paste_mods(window["class"], is_image)
    run(["hyprctl", "dispatch", f'hl.dsp.send_shortcut({{ mods = "{mods}", key = "V" }})'])


def use(key: str, then_paste: bool) -> None:
    data = content(key)
    copy(data)
    if then_paste:
        time.sleep(PASTE_DELAY)
        paste(image_info(data) is not None)


def open_link(key: str) -> None:
    text = content(key).decode("utf-8", "replace").strip()
    if not _LINK.match(text):
        raise ClipboardError("bu havola emas")
    url = f"https://{text}" if text.lower().startswith("www.") else text
    subprocess.Popen(
        ["xdg-open", url], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True
    )


def delete(key: str) -> None:
    if key.startswith("p:"):
        pin_path(key).unlink(missing_ok=True)
    else:
        run(["cliphist", "delete"], stdin=f"{history_id(key)}\t\n".encode())


def toggle_pin(key: str) -> None:
    if key.startswith("p:"):
        pin_path(key).unlink(missing_ok=True)
        return
    data = content(key)
    if len(data) > PIN_LIMIT:
        raise ClipboardError("qadash uchun juda katta (10 MiB dan ortiq)")
    path = private_dir(pin_dir()) / hashlib.sha256(data).hexdigest()[:24]
    if path.exists():
        path.unlink()
    else:
        write_private(path, data)


def wipe() -> None:
    run(["cliphist", "wipe"])
    shutil.rmtree(thumb_dir(), ignore_errors=True)


def main(argv: list[str]) -> int:
    match argv:
        case ["list"]:
            try:
                result: dict[str, object] = {"items": [asdict(item) for item in entries()], "error": ""}
            except ClipboardError as error:
                result = {"items": [], "error": str(error)}
            print(json.dumps(result, ensure_ascii=False))
        case ["show", key]:
            print(json.dumps(show(key), ensure_ascii=False))
        case ["use", key]:
            use(key, then_paste=False)
        case ["use", key, "--paste"]:
            use(key, then_paste=True)
        case ["open", key]:
            open_link(key)
        case ["delete", key]:
            delete(key)
        case ["pin", key]:
            toggle_pin(key)
        case ["wipe"]:
            wipe()
        case _:
            print(__doc__, file=sys.stderr)
            return 2
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main(sys.argv[1:]))
    except ClipboardError as error:
        print(f"clipboard: {error}", file=sys.stderr)
        subprocess.run(["notify-send", "📋 Clipboard", str(error)], check=False)
        sys.exit(1)
