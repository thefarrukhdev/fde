"""Shared plumbing for the rofi dropdown menus (wifi_menu.py, bluetooth_menu.py).

Callers use it as `import rofi_menu as ui` and go through `ui.run`, so tests can
replace every external command in one place.
"""

from __future__ import annotations

import html
import os
import subprocess
from collections.abc import Callable, Sequence
from dataclasses import dataclass
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parent
ROFI = SCRIPTS / "rofi_dropdown.sh"
THEME = Path.home() / ".config/rofi/config-nmdmenu.rasi"
ENV = {**os.environ, "LC_ALL": "C.UTF-8"}


# ── Processes ────────────────────────────────────────────────────────────────


@dataclass(frozen=True)
class Result:
    code: int
    out: str
    err: str = ""

    @property
    def ok(self) -> bool:
        return self.code == 0


def run(args: list[str], stdin: str | None = None, timeout: float | None = 45) -> Result:
    try:
        done = subprocess.run(
            args,
            input=stdin,
            capture_output=True,
            text=True,
            errors="replace",
            env=ENV,
            timeout=timeout,
            check=False,
        )
    except subprocess.TimeoutExpired:
        return Result(124, "", "timeout")
    except OSError as exc:
        return Result(127, "", str(exc))
    return Result(done.returncode, done.stdout, done.stderr)


def background(args: list[str]) -> subprocess.Popen[bytes] | None:
    """Start a detached process; None when it cannot be started."""
    try:
        return subprocess.Popen(
            args,
            stdin=subprocess.DEVNULL,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            start_new_session=True,
            env=ENV,
        )
    except OSError:
        return None


def spawn(args: list[str]) -> None:
    """Fire and forget (GUI tools, background scans)."""
    if background(args) is None:
        notify("menu", "Ishga tushmadi", args[0])


def clipboard(text: str, *, sensitive: bool) -> bool:
    # wl-copy stays in the background to serve the paste, so its output must not be piped.
    args = ["wl-copy", "--sensitive"] if sensitive else ["wl-copy"]
    try:
        done = subprocess.run(
            args,
            input=text,
            text=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=5,
            check=False,
        )
    except (subprocess.TimeoutExpired, OSError):
        return False
    return done.returncode == 0


def notify(app: str, title: str, body: str = "", *, ms: int = 3500) -> None:
    """Notification that replaces the previous one of the same app."""
    run(
        [
            "notify-send",
            "-a",
            app,
            "-u",
            "low",
            "-t",
            str(ms),
            "-h",
            f"string:x-canonical-private-synchronous:hypr-{app}",
            "--",
            title,
            html.escape(body, quote=False),
        ],
        timeout=5,
    )


# ── Text ─────────────────────────────────────────────────────────────────────


def clean(text: str) -> str:
    """Make an untrusted name safe for a one-line rofi row."""
    return "".join(c if c.isprintable() else "?" for c in text)


def fit(text: str, width: int) -> str:
    text = clean(text)
    return text if len(text) <= width else text[: width - 1] + "…"


def markup(text: str) -> str:
    return html.escape(clean(text), quote=False)


def header(title: str, *details: str) -> str:
    lines = [f"<b>{markup(title)}</b>"]
    lines += [f"<span alpha='65%'>{markup(d)}</span>" for d in details if d]
    return "\n".join(lines)


# ── Rofi ─────────────────────────────────────────────────────────────────────


def theme_string(text: str) -> str:
    return text.replace("\\", "\\\\").replace('"', '\\"')


def rofi_args(placeholder: str, mesg: str, icon: str) -> list[str]:
    args = [str(ROFI), "-dmenu", "-no-config", "-p", "", "-theme", str(THEME)]
    args += ["-theme-str", f'textbox-wifi {{ str: "{theme_string(icon)}"; }}']
    args += ["-theme-str", f'entry {{ placeholder: "{theme_string(placeholder)}"; }}']
    if mesg:
        args += ["-mesg", mesg]
    return args


def pick(
    rows: list[str],
    *,
    icon: str,
    placeholder: str = "Tanlang",
    mesg: str = "",
    active: Sequence[int] = (),
) -> int | None:
    """Show rows; return the chosen index, or None when the menu is dismissed."""
    args = rofi_args(placeholder, mesg, icon)
    args += ["-i", "-no-custom", "-format", "i", "-selected-row", "0"]
    if active:
        args += ["-a", ",".join(map(str, active))]
    result = run(args, stdin="\n".join(rows), timeout=None)
    choice = result.out.strip()
    if not result.ok or not choice.isdigit() or int(choice) >= len(rows):
        return None
    return int(choice)


@dataclass(frozen=True)
class Item:
    """A menu row; the action returns True to show the main menu again."""

    label: str
    action: Callable[[], bool]


def choose(items: list[Item], mesg: str, *, icon: str, placeholder: str = "Tanlang") -> bool:
    labels = [i.label for i in items]
    index = pick(labels, icon=icon, placeholder=placeholder, mesg=mesg)
    return False if index is None else items[index].action()


def back() -> bool:
    return True


def close_open_menu() -> bool:
    """A second click on the bar icon closes the menu that is open."""
    return run(["pkill", "-x", "rofi"]).ok
