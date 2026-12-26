#!/usr/bin/env python3
"""Touchpad edge controls.

With Super held: left edge slide is volume, right edge slide is brightness, bottom
edge slide seeks media, and tapping the top strip runs a button.

Reads the touchpad passively (no grab). Keyboards are never listened to: the
state of Super alone is queried when a finger lands on one of the zones.
"""
from __future__ import annotations

import json
import os
import subprocess
import sys
import threading
import time
from collections.abc import Callable
from dataclasses import dataclass
from pathlib import Path

import evdev
from evdev import ecodes as e

# ---- Settings (millimetres unless noted) -------------------------------------
EDGES_NEED_SUPER = True  # False: volume and brightness also work without Super
EDGE_MM = 8.0         # width of the active strip on each side
START_MM = 6.0        # travel needed before a slide starts
START_WITHIN_S = 0.6  # ...within this time, so a resting palm is ignored
STEP_MM = 3.5         # travel per 5% step
DRIFT_MM = 5.0        # how far the finger may wander out of the strip
STRIP_MM = 10.0       # height of the top and bottom strips (Super held)
SEEK_STEP_MM = 6.0    # travel per seek step
SEEK_SECONDS = 5      # length of one seek step
TAP_WITHIN_S = 0.3    # longest touch that counts as a tap
TAP_MOVE_MM = 3.0     # most movement a tap may have
MAX_PENDING = 4       # steps queued at most while a script is running

NOTIFY = Path.home() / ".config/hypr/scripts/notify"
# side: (command for up/forward, command for down/back)
SLIDES: dict[str, tuple[list[str], list[str]]] = {
    "left": ([str(NOTIFY / "volume.sh"), "up"], [str(NOTIFY / "volume.sh"), "down"]),
    "right": ([str(NOTIFY / "brightness.sh"), "up"], [str(NOTIFY / "brightness.sh"), "down"]),
    "bottom": (["playerctl", "position", f"{SEEK_SECONDS}+"], ["playerctl", "position", f"{SEEK_SECONDS}-"]),
}
# Top strip buttons, left to right, equal widths. Shared with the on-screen panel
# (~/.config/quickshell/TouchpadMap.qml) and read again on every tap.
BUTTONS_FILE = Path.home() / ".config/hypr/touchpad-buttons.json"
MT_TOOL_PALM = 2


@dataclass
class Slot:
    # Position survives finger-up: the kernel only reports values that change.
    x: float | None = None
    y: float | None = None
    down: bool = False
    palm: bool = False


@dataclass
class Slide:
    side: str
    slot: int
    x0: float
    y0: float
    t0: float
    active: bool = False
    moved: float = 0.0  # furthest distance from the start, for taps


class EdgeTracker:
    """Turns multitouch events into (side, steps) or ("tap", percent of the width).

    Positive steps mean up, or forward on the bottom strip.
    """

    def __init__(
        self, width_mm: float, height_mm: float, xres: float, yres: float,
        slot: int = 0, super_held: Callable[[], bool] = lambda: False,
    ) -> None:
        self.width, self.height, self.xres, self.yres = width_mm, height_mm, xres, yres
        self.super_held = super_held
        self.slots: dict[int, Slot] = {}
        self.cur = slot
        self.slide: Slide | None = None
        self.blocked = False  # ignore everything until all fingers lift

    def feed(self, etype: int, code: int, value: int, now: float) -> tuple[str, int] | None:
        if etype == e.EV_SYN:
            if code == e.SYN_DROPPED:
                self.slots.clear()
                self.slide, self.blocked = None, True
                return None
            return self._frame(now) if code == e.SYN_REPORT else None
        if etype != e.EV_ABS:
            return None
        if code == e.ABS_MT_SLOT:
            self.cur = value
            return None
        slot = self.slots.setdefault(self.cur, Slot())
        if code == e.ABS_MT_TRACKING_ID:
            slot.down = value >= 0
            slot.palm = False
        elif code == e.ABS_MT_POSITION_X:
            slot.x = value / self.xres
        elif code == e.ABS_MT_POSITION_Y:
            slot.y = value / self.yres
        elif code == e.ABS_MT_TOOL_TYPE:
            slot.palm = value == MT_TOOL_PALM
        return None

    def _block(self) -> None:
        self.slide, self.blocked = None, True

    def _frame(self, now: float) -> tuple[str, int] | None:
        down = [(i, s) for i, s in self.slots.items() if s.down]
        if not down:
            sl, self.slide, self.blocked = self.slide, None, False
            if sl and sl.side == "top" and now - sl.t0 <= TAP_WITHIN_S and sl.moved <= TAP_MOVE_MM:
                return "tap", max(0, min(99, int(sl.x0 / self.width * 100)))
            return None
        if self.blocked:
            return None
        idx, s = down[0]
        if len(down) > 1 or s.palm or s.x is None or s.y is None:
            self._block()
            return None

        if self.slide is None or self.slide.slot != idx:
            strip = "top" if s.y <= STRIP_MM else "bottom" if s.y >= self.height - STRIP_MM else None
            edge = "left" if s.x <= EDGE_MM else "right" if s.x >= self.width - EDGE_MM else None
            held = bool(strip or edge) and self.super_held()
            if strip and held:
                side = strip
            elif edge and (held or not EDGES_NEED_SUPER):
                side = edge
            else:
                self._block()
                return None
            self.slide = Slide(side, idx, s.x, s.y, now)
            return None

        sl = self.slide
        if sl.side == "top":
            sl.moved = max(sl.moved, abs(s.x - sl.x0), abs(s.y - sl.y0))
            return None
        if sl.side == "bottom":
            outside = self.height - s.y > STRIP_MM + DRIFT_MM
            along, across, step = s.x - sl.x0, s.y - sl.y0, SEEK_STEP_MM
        else:
            inset = s.x if sl.side == "left" else self.width - s.x
            outside = inset > EDGE_MM + DRIFT_MM
            along, across, step = sl.y0 - s.y, s.x - sl.x0, STEP_MM
        if outside:
            self._block()
            return None
        if not sl.active:
            if abs(along) >= START_MM and abs(along) > 2 * abs(across):
                sl.active, sl.x0, sl.y0 = True, s.x, s.y
                return sl.side, 1 if along > 0 else -1
            if now - sl.t0 > START_WITHIN_S:
                self._block()
            return None
        steps = int(along / step)
        if steps:
            if sl.side == "bottom":
                sl.x0 += steps * step
            else:
                sl.y0 -= steps * step
            return sl.side, steps
        return None


def run(cmd: list[str]) -> None:
    try:
        res = subprocess.run(
            cmd, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True, timeout=3, check=False,
        )
        if res.returncode:
            print(f"{cmd}: exit {res.returncode}: {res.stderr.strip()}", file=sys.stderr)
    except (OSError, subprocess.TimeoutExpired) as err:
        print(f"{cmd}: {err}", file=sys.stderr)


def press(percent: int) -> None:
    try:
        buttons = json.loads(BUTTONS_FILE.read_text())
        index = percent * len(buttons) // 100
        button = buttons[index]
        cmd = [os.path.expanduser(arg) for arg in button["command"]]
        when_locked = bool(button.get("whenLocked"))
    except (OSError, ValueError, LookupError, TypeError, AttributeError) as err:
        print(f"{BUTTONS_FILE}: {err!r}", file=sys.stderr)
        return
    if not when_locked and subprocess.run(["pgrep", "-x", "hyprlock"], stdout=subprocess.DEVNULL).returncode == 0:
        return
    # Its own unit, so the program outlives a restart of this service.
    run(["systemd-run", "--user", "--quiet", "--collect", "--", *cmd])
    run(["qs", "ipc", "call", "touchpad", "flash", str(index)])


class SuperKey:
    """Asks the keyboards whether Super is down; keystrokes are never read."""

    def __init__(self) -> None:
        self.nodes: set[str] = set()
        self.keyboards: list[evdev.InputDevice] = []

    def _refresh(self) -> None:
        nodes = {n for n in os.listdir("/dev/input") if n.startswith("event")}
        if nodes == self.nodes:
            return
        for kb in self.keyboards:
            kb.close()
        self.nodes, self.keyboards = nodes, []
        for path in evdev.list_devices():
            try:
                dev = evdev.InputDevice(path)
            except OSError:
                continue
            if e.KEY_LEFTMETA in dev.capabilities().get(e.EV_KEY, []):
                self.keyboards.append(dev)
            else:
                dev.close()

    def held(self) -> bool:
        try:
            self._refresh()
            return any({e.KEY_LEFTMETA, e.KEY_RIGHTMETA} & set(kb.active_keys()) for kb in self.keyboards)
        except OSError:
            self.nodes = set()  # a keyboard went away: look again next time
            return False


class Runner(threading.Thread):
    """Runs the scripts one at a time, merging steps that arrive meanwhile."""

    def __init__(self) -> None:
        super().__init__(daemon=True)
        self.cond = threading.Condition()
        self.pending = {side: 0 for side in SLIDES}

    def add(self, side: str, steps: int) -> None:
        with self.cond:
            total = self.pending[side] + steps
            self.pending[side] = max(-MAX_PENDING, min(MAX_PENDING, total))
            self.cond.notify()

    def run(self) -> None:
        while True:
            with self.cond:
                self.cond.wait_for(lambda: any(self.pending.values()))
                side = next(k for k, v in self.pending.items() if v)
                forward = self.pending[side] > 0
                self.pending[side] -= 1 if forward else -1
            run(SLIDES[side][0 if forward else 1])


def find_touchpad() -> evdev.InputDevice | None:
    for path in evdev.list_devices():
        try:
            dev = evdev.InputDevice(path)
        except OSError:
            continue
        axes = {code for code, _ in dev.capabilities().get(e.EV_ABS, [])}
        if "touchpad" in dev.name.lower() and e.ABS_MT_POSITION_X in axes:
            return dev
        dev.close()
    return None


def main() -> None:
    runner = Runner()
    runner.start()
    super_key = SuperKey()
    while True:
        dev = find_touchpad()
        if dev is None:
            time.sleep(3)
            continue
        try:
            ax, ay = dev.absinfo(e.ABS_MT_POSITION_X), dev.absinfo(e.ABS_MT_POSITION_Y)
            if not ax.resolution or not ay.resolution:
                sys.exit("touchpad does not report its size")
            tracker = EdgeTracker(
                ax.max / ax.resolution, ay.max / ay.resolution, ax.resolution, ay.resolution,
                dev.absinfo(e.ABS_MT_SLOT).value, super_key.held,
            )
            print(f"listening on {dev.path} ({dev.name})", flush=True)
            for ev in dev.read_loop():
                hit = tracker.feed(ev.type, ev.code, ev.value, time.monotonic())
                if hit and hit[0] == "tap":
                    threading.Thread(target=press, args=(hit[1],), daemon=True).start()
                elif hit:
                    runner.add(*hit)
        except OSError as err:  # device went away, e.g. after suspend
            print(f"touchpad lost: {err}; retrying", file=sys.stderr)
            time.sleep(1)
        finally:
            dev.close()


if __name__ == "__main__":
    main()
