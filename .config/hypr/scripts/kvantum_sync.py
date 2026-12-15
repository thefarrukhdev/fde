#!/usr/bin/env python3
"""Recolour the Kvantum "MidnightSlate" theme to the active palette (Midnight Slate or matugen).

Kvantum themes are static (SVG + kvconfig), so they can't follow the wallpaper on their own.
Instead we keep a pristine Midnight Slate copy in  ~/.config/fde-presets/kvantum-base/  and derive
the live theme in  ~/.config/Kvantum/MidnightSlate/  from it by rotating hues:

  * dark / light tinted neutrals (surfaces, text)   -> hue of the palette's `surface`
  * saturated blues (selection, accents, hover)    -> hue of the palette's `primary`
  * pure greys, white, black, other hues (the purple shadow markers) stay untouched.

Lightness is never changed, so contrast is identical to the hand-tuned Midnight Slate look.
With the Midnight Slate palette the output is byte-identical to the base files.

Usage: kvantum_sync.py [--colors PATH]     (default: ~/.config/waybar/colors.css)
Called by theme.sh after every palette change. Needs only the Python standard library.
"""
from __future__ import annotations

import argparse
import colorsys
import os
import re
import sys
import tempfile
from pathlib import Path

HOME = Path(os.environ.get("HOME", "~")).expanduser()
CFG = Path(os.environ.get("XDG_CONFIG_HOME", HOME / ".config"))
BASE_DIR = CFG / "fde-presets" / "kvantum-base"
OUT_DIR = CFG / "Kvantum" / "MidnightSlate"
FILES = ("MidnightSlate.svg", "MidnightSlate.kvconfig")

# Reference palette the base files were drawn with (Midnight Slate).
REF_SURFACE = "#111318"
REF_PRIMARY = "#adc6ff"

HEX = re.compile(r"#([0-9a-fA-F]{6})([0-9a-fA-F]{2})?(?![0-9a-fA-F])")
DEFINE = re.compile(r"@define-color\s+(\w+)\s+(#[0-9a-fA-F]{6})\b")


def to_hls(hex6: str) -> tuple[float, float, float]:
    r, g, b = (int(hex6[i:i + 2], 16) / 255 for i in (0, 2, 4))
    return colorsys.rgb_to_hls(r, g, b)  # (h, l, s), each 0..1


def from_hls(h: float, l: float, s: float) -> str:
    r, g, b = colorsys.hls_to_rgb(h % 1.0, min(max(l, 0.0), 1.0), min(max(s, 0.0), 1.0))
    return "{:02x}{:02x}{:02x}".format(round(r * 255), round(g * 255), round(b * 255))


def hue_delta(new: float, ref: float) -> float:
    """Shortest signed hue difference in 0..1 turns."""
    d = (new - ref) % 1.0
    return d - 1.0 if d > 0.5 else d


class Recolour:
    def __init__(self, surface: str, primary: str) -> None:
        rs, ps = to_hls(REF_SURFACE[1:]), to_hls(REF_PRIMARY[1:])
        ns, np_ = to_hls(surface[1:]), to_hls(primary[1:])
        self.d_surface = hue_delta(ns[0], rs[0])
        self.d_primary = hue_delta(np_[0], ps[0])
        # saturation of the tinted neutrals follows the palette's surface tint
        self.s_ratio = (ns[2] / rs[2]) if rs[2] > 0.01 else 1.0
        # chroma of the blues follows the palette's primary (matugen greens are calmer than blues)
        self.p_ratio = min(max(np_[2] / ps[2], 0.35), 1.2) if ps[2] > 0.01 else 1.0
        self.identity = (abs(self.d_surface) < 1e-4 and abs(self.d_primary) < 1e-4
                         and abs(self.s_ratio - 1) < 1e-3 and abs(self.p_ratio - 1) < 1e-3)

    def colour(self, hex6: str) -> str:
        h, l, s = to_hls(hex6)
        if s < 0.08:                       # greys, white, black
            return hex6.lower()
        if s < 0.25:                       # tinted neutrals: surfaces and text
            return from_hls(h + self.d_surface, l, s * self.s_ratio)
        if 195 / 360 <= h <= 260 / 360:    # saturated blues: primary family
            return from_hls(h + self.d_primary, l, s * self.p_ratio)
        return hex6.lower()                # any other hue stays as drawn

    def text(self, src: str) -> str:
        cache: dict[str, str] = {}

        def sub(m: re.Match[str]) -> str:
            base = m.group(1).lower()
            if base not in cache:
                cache[base] = self.colour(base)
            return "#" + cache[base] + (m.group(2) or "")

        return HEX.sub(sub, src)


def read_palette(path: Path) -> tuple[str, str]:
    colours = {m.group(1): m.group(2) for m in DEFINE.finditer(path.read_text(encoding="utf-8"))}
    try:
        return colours["surface"], colours["primary"]
    except KeyError as exc:  # pragma: no cover - malformed colours file
        raise SystemExit(f"kvantum_sync: {path} has no @define-color {exc.args[0]}") from exc


def write_atomic(dest: Path, data: str) -> None:
    dest.parent.mkdir(parents=True, exist_ok=True)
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
    ap.add_argument("--colors", type=Path, default=CFG / "waybar" / "colors.css")
    ap.add_argument("--out", type=Path, default=OUT_DIR, help="output dir (default: live Kvantum theme)")
    args = ap.parse_args()

    missing = [f for f in FILES if not (BASE_DIR / f).is_file()]
    if missing:
        print(f"kvantum_sync: base files missing in {BASE_DIR}: {', '.join(missing)}", file=sys.stderr)
        return 1
    if not args.colors.is_file():
        print(f"kvantum_sync: no palette at {args.colors}", file=sys.stderr)
        return 1

    surface, primary = read_palette(args.colors)
    rc = Recolour(surface, primary)
    for name in FILES:
        src = (BASE_DIR / name).read_text(encoding="utf-8")
        write_atomic(args.out / name, src if rc.identity else rc.text(src))
    print(f"kvantum_sync: surface {surface} primary {primary} -> {args.out}"
          f" ({'identity' if rc.identity else 'recoloured'})")
    return 0


if __name__ == "__main__":
    sys.exit(main())
