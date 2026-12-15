#!/usr/bin/env python3
"""Colour the keyboard backlight (ASUS TUF via OpenRGB / rgb-panel) from the active theme palette.

Called by theme.sh after every palette change (Midnight Slate or matugen, i.e. wallpaper changes).

How it picks the colour (the keyboard has ONE zone / ONE LED, so exactly one colour):
  1. If a wallpaper image is known (--image, or $FDE_THEME_IMAGE exported by theme.sh in matugen mode),
     the most eye-catching colour OF THE IMAGE is used: the quantised cluster with the best
     population x saturation x mid-lightness score. (matugen's `primary` tracks the biggest area, usually
     sky or water, so it is blue for most wallpapers even when the picture is orange or pink.)
  2. Otherwise (Midnight Slate preset, or a grey image) the hue of the palette's `primary` is used.
  Only the HUE is kept and re-saturated to a vivid LED colour (HSL: s = 1.0, l = 0.5), because pastels
  look nearly white on an RGB LED.

What it touches:
  * COLOR= in ~/.config/rgb_last_config (the file rgb-panel loads at boot), so the colour survives reboot;
  * then runs `rgb-panel --restore` once to apply it now.
  MODE / SPEED / BRIGHTNESS are left exactly as you set them.

It does nothing when:
  * the saved mode is an effect that has no single colour (e.g. "Spectrum Cycle"),
  * ~/.config/rgb_last_config does not exist yet (the keyboard was never configured),
  * the file ~/.config/fde-presets/kbd-sync.off exists (opt-out: `touch` it to disable, `rm` to enable).

The very first run keeps a copy of your original settings in ~/.config/rgb_last_config.pre-sync.

Usage: kbd_sync.py [--colors PATH] [--image PATH] [--dry-run]
"""
from __future__ import annotations

import argparse
import colorsys
import fcntl
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HOME = Path(os.environ.get("HOME", "~")).expanduser()
CFG = Path(os.environ.get("XDG_CONFIG_HOME", HOME / ".config"))
CACHE = Path(os.environ.get("XDG_CACHE_HOME", HOME / ".cache")) / "fde"
SAVE_FILE = CFG / "rgb_last_config"
BACKUP = CFG / "rgb_last_config.pre-sync"
OPT_OUT = CFG / "fde-presets" / "kbd-sync.off"
RGB_PANEL = HOME / ".local" / "bin" / "rgb-panel"
COLOURS = CFG / "waybar" / "colors.css"
SINGLE_COLOUR_MODES = {"Static", "Breathing", "Flashing"}

DEFINE = re.compile(r"@define-color\s+(\w+)\s+#([0-9a-fA-F]{6})\b")
COLOR_LINE = re.compile(r'(?m)^COLOR="?[0-9a-fA-F]{6}"?\s*$')
MODE_LINE = re.compile(r'(?m)^MODE="?([^"\n]*)"?\s*$')


def hue_from_image(path: Path) -> float | None:
    """Hue (0..1) of the most eye-catching colour in the image, or None for greyscale/unreadable images."""
    try:
        from PIL import Image  # Pillow; optional, we fall back to the palette without it
        with Image.open(path) as src:
            im = src.convert("RGB")
        im.thumbnail((192, 108))
        q = im.quantize(colors=16, method=Image.Quantize.MEDIANCUT)
        pal = q.getpalette() or []
        clusters = q.getcolors() or []
    except Exception:
        return None
    best_score, best_hue = 0.0, None
    for count, idx in clusters:
        r, g, b = (v / 255 for v in pal[idx * 3: idx * 3 + 3])
        h, l, s = colorsys.rgb_to_hls(r, g, b)
        if s < 0.25 or l < 0.12 or l > 0.92:   # greys, near-black, near-white carry no hue
            continue
        score = (count ** 0.7) * (s ** 1.5) * max(0.0, 1.0 - abs(l - 0.5) * 1.4)
        if score > best_score:
            best_score, best_hue = score, h
    return best_hue


def vivid_from_primary(colours: Path, image: Path | None = None) -> str:
    """Vivid LED colour for the theme: image hue when available, else hue of `primary`. RRGGBB uppercase."""
    found = {m.group(1): m.group(2) for m in DEFINE.finditer(colours.read_text(encoding="utf-8"))}
    if "primary" not in found:
        raise SystemExit(f"kbd_sync: no @define-color primary in {colours}")
    p = found["primary"]
    r, g, b = (int(p[i:i + 2], 16) / 255 for i in (0, 2, 4))
    hue, _light, _sat = colorsys.rgb_to_hls(r, g, b)
    if image is not None and image.is_file():
        img_hue = hue_from_image(image)
        if img_hue is not None:
            hue = img_hue
    vr, vg, vb = colorsys.hls_to_rgb(hue, 0.5, 1.0)
    return "{:02X}{:02X}{:02X}".format(round(vr * 255), round(vg * 255), round(vb * 255))


def write_atomic(dest: Path, data: str) -> None:
    fd, tmp = tempfile.mkstemp(dir=dest.parent, prefix=dest.name + ".")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as fh:
            fh.write(data)
        os.chmod(tmp, 0o644)
        os.replace(tmp, dest)
    except BaseException:
        Path(tmp).unlink(missing_ok=True)
        raise


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--colors", type=Path, default=COLOURS)
    ap.add_argument("--image", type=Path, default=None, help="wallpaper to take the colour from")
    ap.add_argument("--dry-run", action="store_true", help="print the colour, change nothing")
    args = ap.parse_args()
    image = args.image or (Path(os.environ["FDE_THEME_IMAGE"]) if os.environ.get("FDE_THEME_IMAGE") else None)

    if OPT_OUT.exists():
        print("kbd_sync: disabled (kbd-sync.off present)")
        return 0
    if not args.colors.is_file():
        print(f"kbd_sync: no palette at {args.colors}", file=sys.stderr)
        return 1

    colour = vivid_from_primary(args.colors, image)
    if args.dry_run:
        print(f"kbd_sync: would set keyboard to #{colour}")
        return 0
    if not SAVE_FILE.is_file():
        print("kbd_sync: no saved RGB config; open rgb-panel once first")
        return 0
    if not (RGB_PANEL.is_file() and os.access(RGB_PANEL, os.X_OK)):
        print(f"kbd_sync: {RGB_PANEL} not found", file=sys.stderr)
        return 1

    # one writer / one OpenRGB call at a time (theme changes can arrive in quick succession)
    CACHE.mkdir(parents=True, exist_ok=True)
    with open(CACHE / "kbd-sync.lock", "w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)

        text = SAVE_FILE.read_text(encoding="utf-8")
        mode_m = MODE_LINE.search(text)
        mode = mode_m.group(1) if mode_m else "Static"
        if mode not in SINGLE_COLOUR_MODES:
            print(f'kbd_sync: mode "{mode}" has no single colour, leaving the keyboard alone')
            return 0
        if not COLOR_LINE.search(text):
            print("kbd_sync: saved config has no COLOR line, not touching it", file=sys.stderr)
            return 1

        if not BACKUP.exists():
            shutil.copy2(SAVE_FILE, BACKUP)
        new = COLOR_LINE.sub(f'COLOR="{colour}"', text, count=1)
        if new != text:
            write_atomic(SAVE_FILE, new)

        try:
            res = subprocess.run([str(RGB_PANEL), "--restore"], timeout=30,
                                 stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
        except subprocess.TimeoutExpired:
            print("kbd_sync: rgb-panel --restore timed out", file=sys.stderr)
            return 1
        if res.returncode != 0:
            print(f"kbd_sync: rgb-panel exited {res.returncode}: {res.stderr.decode(errors='replace')[:200]}",
                  file=sys.stderr)
            return 1
    print(f"kbd_sync: keyboard -> #{colour} (mode {mode})")
    return 0


if __name__ == "__main__":
    sys.exit(main())
