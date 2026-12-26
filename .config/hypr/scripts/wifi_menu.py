#!/usr/bin/env python3
"""Rofi dropdown for Wi-Fi (NetworkManager), same look as the Bluetooth menu.

(no args)  open the menu; running it again closes it (Waybar toggle)
--list     print the header and rows, then exit (no UI, no changes)

Passwords never appear in process arguments: they reach nmcli and qrencode on stdin.
"""

from __future__ import annotations

import os
import re
import sys
import tempfile
from collections.abc import Callable
from dataclasses import dataclass
from enum import Enum, auto
from pathlib import Path

import rofi_menu as ui
from rofi_menu import Item, back, header

WIFI_TOGGLE = ui.SCRIPTS / "wifi_toggle.sh"
ICON = "󰤨"

NAME_WIDTH = 24
CONNECT_WAIT = 30
PASSWORD_ATTEMPTS = 3


def notify(title: str, body: str = "", *, ms: int = 3500) -> None:
    ui.notify("wifi", title, body, ms=ms)


# ── NetworkManager ───────────────────────────────────────────────────────────


class Security(Enum):
    OPEN = auto()
    OWE = auto()
    PSK = auto()  # WPA / WPA2 personal
    SAE = auto()  # WPA3 personal only
    UNSUPPORTED = auto()  # WEP, 802.1X: left to the connection editor


@dataclass(frozen=True)
class Network:
    ssid: str
    security: Security
    signal: int
    freq: int  # MHz
    in_use: bool


@dataclass(frozen=True)
class Profile:
    uuid: str
    ssid: str
    last_used: int


@dataclass(frozen=True)
class LinkInfo:
    address: str = ""
    gateway: str = ""
    dns: str = ""


def split_terse(line: str) -> list[str]:
    """Split one `nmcli -t` line; ':' and '\\' inside values are backslash-escaped."""
    fields: list[str] = [""]
    escaped = False
    for char in line:
        if escaped:
            fields[-1] += char
            escaped = False
        elif char == "\\":
            escaped = True
        elif char == ":":
            fields.append("")
        else:
            fields[-1] += char
    return fields


def classify(security: str) -> Security:
    words = security.split()
    if not words or words == ["--"]:
        return Security.OPEN
    if "802.1X" in words or "WEP" in words:
        return Security.UNSUPPORTED
    if "WPA1" in words or "WPA2" in words:
        return Security.PSK
    if "WPA3" in words:
        return Security.SAE
    if any(word.startswith("OWE") for word in words):
        return Security.OWE
    return Security.UNSUPPORTED


def parse_networks(output: str) -> list[Network]:
    """One entry per SSID (the access point in use, else the strongest)."""
    best: dict[str, Network] = {}
    for line in output.splitlines():
        fields = split_terse(line)
        if len(fields) != 5 or not fields[1]:  # hidden networks have no SSID
            continue
        in_use, ssid, security, signal, freq = fields
        mhz = freq.split()[0] if freq else ""
        net = Network(
            ssid=ssid,
            security=classify(security),
            signal=int(signal) if signal.isdigit() else 0,
            freq=int(mhz) if mhz.isdigit() else 0,
            in_use=in_use == "*",
        )
        old = best.get(ssid)
        if old is None or (net.in_use, net.signal) > (old.in_use, old.signal):
            best[ssid] = net
    return sorted(best.values(), key=lambda n: (not n.in_use, -n.signal, n.ssid))


def radio_enabled() -> bool:
    return ui.run(["nmcli", "-t", "-f", "WIFI", "radio"]).out.strip() == "enabled"


def devices() -> list[list[str]]:
    out = ui.run(["nmcli", "-t", "-f", "DEVICE,TYPE,STATE", "device"]).out
    return [f for f in map(split_terse, out.splitlines()) if len(f) == 3]


def wifi_device() -> str | None:
    return next((name for name, kind, _ in devices() if kind == "wifi"), None)


def wired_connected() -> bool:
    return any(
        kind == "ethernet" and state == "connected" for _, kind, state in devices()
    )


def scan(rescan: str) -> list[Network]:
    result = ui.run(
        ["nmcli", "-t", "-f", "IN-USE,SSID,SECURITY,SIGNAL,FREQ"]
        + ["device", "wifi", "list", "--rescan", rescan]
    )
    return parse_networks(result.out)


def saved_profiles() -> list[Profile]:
    listing = ui.run(["nmcli", "-t", "-f", "UUID,TYPE,TIMESTAMP", "connection", "show"])
    stamps: dict[str, int] = {}
    for fields in map(split_terse, listing.out.splitlines()):
        if len(fields) == 3 and fields[1] == "802-11-wireless":
            stamps[fields[0]] = int(fields[2]) if fields[2].isdigit() else 0
    if not stamps:
        return []

    args = ["nmcli", "-t", "-f", "connection.uuid,802-11-wireless.ssid"]
    args += ["connection", "show"]
    for uuid in stamps:
        args += ["uuid", uuid]
    profiles: list[Profile] = []
    uuid = ""
    for fields in map(split_terse, ui.run(args).out.splitlines()):
        if len(fields) != 2:
            continue
        key, value = fields
        if key == "connection.uuid":
            uuid = value
        elif key == "802-11-wireless.ssid" and uuid in stamps:
            profiles.append(Profile(uuid, value, stamps[uuid]))
    return sorted(profiles, key=lambda p: -p.last_used)


def link_info(device: str) -> LinkInfo:
    out = ui.run(["nmcli", "-t", "-f", "IP4", "device", "show", device]).out
    values: dict[str, str] = {}
    for fields in map(split_terse, out.splitlines()):
        if len(fields) >= 2:
            values.setdefault(fields[0].split("[")[0], ":".join(fields[1:]))
    return LinkInfo(
        address=values.get("IP4.ADDRESS", "").split("/")[0],
        gateway=values.get("IP4.GATEWAY", ""),
        dns=values.get("IP4.DNS", ""),
    )


def stored_password(uuid: str) -> str:
    result = ui.run(
        ["nmcli", "-s", "-g", "802-11-wireless-security.psk"]
        + ["connection", "show", "uuid", uuid]
    )
    # `-g` escapes ':' and '\' the same way terse mode does.
    return ":".join(split_terse(result.out.rstrip("\n"))) if result.ok else ""


def activate(uuid: str, password: str | None = None) -> bool:
    args = ["nmcli", "--wait", str(CONNECT_WAIT), "connection", "up", "uuid", uuid]
    stdin = None
    if password is not None:
        args += ["passwd-file", "/dev/stdin"]
        stdin = f"802-11-wireless-security.psk:{password}\n"
    return ui.run(args, stdin=stdin, timeout=CONNECT_WAIT + 15).ok


def delete_profile(uuid: str) -> bool:
    return ui.run(["nmcli", "connection", "delete", "uuid", uuid]).ok


def create_profile(net: Network) -> str | None:
    """Add a profile that does not autoconnect until it has worked once."""
    args = ["nmcli", "connection", "add", "type", "wifi"]
    args += ["con-name", net.ssid, "ssid", net.ssid, "autoconnect", "no"]
    key_mgmt = {Security.PSK: "wpa-psk", Security.SAE: "sae", Security.OWE: "owe"}
    if net.security in key_mgmt:
        args += ["wifi-sec.key-mgmt", key_mgmt[net.security]]
    result = ui.run(args)
    match = re.search(r"\(([0-9a-f-]{36})\)", result.out)
    return match.group(1) if result.ok and match else None


def valid_password(security: Security, password: str) -> bool:
    if security is Security.SAE:
        return bool(password)
    if len(password) == 64:
        return all(c in "0123456789abcdefABCDEF" for c in password)
    return 8 <= len(password) <= 63


# ── Presentation ─────────────────────────────────────────────────────────────


def signal_icon(signal: int, locked: bool) -> str:
    level = 4 if signal >= 75 else 3 if signal >= 50 else 2 if signal >= 30 else 1
    if signal < 15:
        level = 0
    plain = ("󰤯", "󰤟", "󰤢", "󰤥", "󰤨")
    with_lock = ("󰤬", "󰤡", "󰤤", "󰤧", "󰤪")
    return (with_lock if locked else plain)[level]


def signal_word(signal: int) -> str:
    if signal >= 75:
        return "a'lo"
    if signal >= 50:
        return "yaxshi"
    if signal >= 30:
        return "o'rtacha"
    return "kuchsiz"


def band(freq: int) -> str:
    if not freq:
        return ""
    return "2.4 GHz" if freq < 3000 else "5 GHz" if freq < 5925 else "6 GHz"


def network_row(net: Network, saved: bool) -> str:
    mark = "󰄬" if net.in_use else " "
    icon = signal_icon(net.signal, net.security is not Security.OPEN)
    state = "Ulangan" if net.in_use else "Saqlangan" if saved else ""
    if net.security is Security.OPEN and not state:
        state = "Ochiq"
    name = ui.fit(net.ssid, NAME_WIDTH)
    return f"{mark} {icon}  {name:<{NAME_WIDTH}}  {band(net.freq):>7}  {state}".rstrip()


def ask_password(ssid: str, error: str = "") -> str | None:
    mesg = header(ssid, "Parolni kiriting va Enter bosing (Esc: bekor qilish)")
    if error:
        mesg += f"\n<span foreground='#ffb4ab'>{ui.markup(error)}</span>"
    args = ui.rofi_args("Wi-Fi paroli", mesg, "󰌆") + ["-password"]
    args += ["-theme-str", "listview { enabled: false; }"]
    result = ui.run(args, stdin="", timeout=None)
    return result.out.rstrip("\n") if result.ok else None


# ── Actions (return True to show the main menu again) ────────────────────────


def choose(items: list[Item], mesg: str, placeholder: str = "Tanlang") -> bool:
    return ui.choose(items, mesg, icon=ICON, placeholder=placeholder)


def open_editor() -> bool:
    ui.spawn(["nm-connection-editor"])
    return False


def connected_uuid() -> str | None:
    device = wifi_device()
    if not device:
        return None
    result = ui.run(["nmcli", "-g", "GENERAL.CON-UUID", "device", "show", device])
    return result.out.strip() or None


def report(ok: bool, ssid: str) -> None:
    if ok:
        notify("Wi-Fi ulandi", ssid)
    else:
        notify("Ulanib bo'lmadi", ssid, ms=5000)


def connect_new(net: Network) -> bool:
    if net.security is Security.UNSUPPORTED:
        notify("Qo'shimcha sozlash kerak", f"{net.ssid}: korporativ yoki WEP tarmoq")
        return open_editor()

    previous = connected_uuid()
    needs_password = net.security in (Security.PSK, Security.SAE)
    error = ""
    for _ in range(PASSWORD_ATTEMPTS):
        password: str | None = None
        if needs_password:
            password = ask_password(net.ssid, error)
            if password is None:
                break
            if not valid_password(net.security, password):
                error = "Parol 8 tadan 63 tagacha belgidan iborat bo'lishi kerak"
                continue

        notify("Ulanmoqda...", net.ssid, ms=CONNECT_WAIT * 1000)
        uuid = create_profile(net)
        if uuid is None:
            notify("Profil yaratib bo'lmadi", net.ssid, ms=5000)
            break
        connected = False
        try:
            connected = activate(uuid, password)
        finally:
            if not connected:
                delete_profile(uuid)  # only the profile created just above
        if connected:
            ui.run(["nmcli", "connection", "modify", "uuid", uuid]
                + ["connection.autoconnect", "yes"])
            report(True, net.ssid)
            return False
        report(False, net.ssid)
        if not needs_password:
            break
        error = "Ulanib bo'lmadi. Parolni tekshiring"

    if previous and connected_uuid() != previous:
        activate(previous)
    return False


def connect_saved(net: Network, profiles: list[Profile]) -> bool:
    notify("Ulanmoqda...", net.ssid, ms=CONNECT_WAIT * 1000)
    if activate(profiles[0].uuid):
        report(True, net.ssid)
        return False
    report(False, net.ssid)

    def retry() -> bool:
        return connect_saved(net, profiles)

    def replace() -> bool:
        for profile in profiles:
            delete_profile(profile.uuid)
        return connect_new(net)

    items = [Item("󰑐  Qayta urinish", retry)]
    if net.security in (Security.PSK, Security.SAE):
        items.append(Item("󰌆  Parolni qayta kiritish (eski profil o'chadi)", replace))
    items.append(Item("󰁍  Orqaga", back))
    return choose(items, header(net.ssid, "Ulanib bo'lmadi"))


def disconnect(ssid: str) -> bool:
    device = wifi_device()
    if device and ui.run(["nmcli", "device", "disconnect", device]).ok:
        notify("Wi-Fi uzildi", ssid)
    else:
        notify("Uzib bo'lmadi", ssid)
    return False


def forget(ssid: str, profiles: list[Profile]) -> bool:
    def confirmed() -> bool:
        results = [delete_profile(p.uuid) for p in profiles]
        notify("Tarmoq unutildi" if all(results) else "O'chirib bo'lmadi", ssid)
        return True

    items = [
        Item("󰁍  Yo'q, orqaga", back),
        Item("󰆴  Ha, unutilsin", confirmed),
    ]
    return choose(items, header(ssid, "Saqlangan parol o'chiriladi. Unutilsinmi?"))


def saved_list() -> bool:
    by_ssid: dict[str, list[Profile]] = {}
    for profile in saved_profiles():
        by_ssid.setdefault(profile.ssid, []).append(profile)

    def forget_one(ssid: str) -> Callable[[], bool]:
        return lambda: forget(ssid, by_ssid[ssid])

    items = [Item("󰁍  Orqaga", back)]
    items += [Item(f"󰆓  {ui.clean(s)}", forget_one(s)) for s in by_ssid]
    mesg = header("Saqlangan tarmoqlar", "Unutish uchun tarmoqni tanlang")
    return choose(items, mesg, "Saqlanganlardan qidirish")


def wifi_qr_payload(ssid: str, password: str) -> str:
    def esc(value: str) -> str:
        return re.sub(r'([\\;,:"])', r"\\\1", value)

    if not password:
        return f"WIFI:T:nopass;S:{esc(ssid)};;"
    return f"WIFI:T:WPA;S:{esc(ssid)};P:{esc(password)};;"


def show_qr(ssid: str, password: str) -> bool:
    runtime = os.environ.get("XDG_RUNTIME_DIR")
    with tempfile.TemporaryDirectory(prefix="wifi-qr-", dir=runtime) as folder:
        image = Path(folder) / "qr.png"
        made = ui.run(
            ["qrencode", "-t", "PNG", "-s", "10", "-m", "3", "-o", str(image)],
            stdin=wifi_qr_payload(ssid, password),
        )
        if not made.ok:
            notify("QR kod yaratilmadi", "qrencode o'rnatilganini tekshiring")
            return True
        args = ui.rofi_args("", header(ssid, "Telefon kamerasi bilan skanerlang"), ICON)
        args += ["-show-icons", "-format", "i"]
        args += ["-theme-str", 'mainbox { children: [ "message", "listview" ]; }']
        args += ["-theme-str", "listview { lines: 1; }"]
        args += ["-theme-str", "element { orientation: vertical; }"]
        args += ["-theme-str", "element selected.normal { background-color: transparent; }"]
        args += ["-theme-str", "element-icon { size: 18em; horizontal-align: 0.5; }"]
        args += ["-theme-str", "element-text { horizontal-align: 0.5; }"]
        ui.run(args, stdin=f"Yopish\0icon\x1f{image}", timeout=None)
    return False


def connected_menu(net: Network, profiles: list[Profile]) -> bool:
    device = wifi_device()
    info = link_info(device) if device else LinkInfo()
    uuid = connected_uuid()
    open_network = net.security is Security.OPEN
    password = stored_password(uuid) if uuid and not open_network else ""

    def copy(text: str, what: str, *, sensitive: bool = False) -> Callable[[], bool]:
        def action() -> bool:
            done = ui.clipboard(text, sensitive=sensitive)
            notify(f"{what} nusxalandi" if done else "Nusxalab bo'lmadi")
            return False

        return action

    items = [Item("󰅖  Uzish", lambda: disconnect(net.ssid))]
    if password or open_network:
        items.append(Item("󰐲  QR kod (telefonni ulash)", lambda: show_qr(net.ssid, password)))
    if password:
        items.append(Item("󰌆  Parolni nusxalash", copy(password, "Parol", sensitive=True)))
    if info.address:
        items.append(Item("󰆏  IP manzilni nusxalash", copy(info.address, "IP manzil")))
    if profiles:
        items.append(Item("󰆴  Tarmoqni unutish", lambda: forget(net.ssid, profiles)))
    items.append(Item("󰁍  Orqaga", back))

    mesg = header(
        net.ssid,
        f"Signal {signal_word(net.signal)} ({net.signal}%) · {band(net.freq)}",
        f"IP {info.address} · Router {info.gateway}" if info.address else "",
        f"DNS {info.dns}" if info.dns else "",
    )
    return choose(items, mesg)


def toggle_radio() -> bool:
    if not ui.run([str(WIFI_TOGGLE)]).ok:
        notify("Wi-Fi holatini o'zgartirib bo'lmadi")
    return False


# ── Main menu ────────────────────────────────────────────────────────────────


@dataclass(frozen=True)
class Menu:
    items: list[Item]
    mesg: str
    active: tuple[int, ...] = ()


def build_menu(rescan: str = "no") -> Menu:
    settings = Item("󰒓  Qo'shimcha sozlamalar", open_editor)
    wired = "Kabel orqali internet ulangan" if wired_connected() else ""
    if wifi_device() is None:
        return Menu([settings], header("Wi-Fi qurilmasi topilmadi", wired))
    if not radio_enabled():
        turn_on = Item("󰤨  Wi-Fi'ni yoqish", toggle_radio)
        return Menu([turn_on, settings], header("Wi-Fi o'chirilgan", wired))

    networks = scan(rescan)
    if rescan == "no" and len(networks) <= 1:  # empty or stale cache
        networks = scan("yes")

    profiles: dict[str, list[Profile]] = {}
    for profile in saved_profiles():
        profiles.setdefault(profile.ssid, []).append(profile)
    networks.sort(key=lambda n: (not n.in_use, n.ssid not in profiles))  # stable

    def open_network(net: Network) -> Callable[[], bool]:
        known = profiles.get(net.ssid, [])
        if net.in_use:
            return lambda: connected_menu(net, known)
        if known:
            return lambda: connect_saved(net, known)
        return lambda: connect_new(net)

    items = [Item(network_row(n, n.ssid in profiles), open_network(n)) for n in networks]
    items += [
        Item("󰑐  Qayta qidirish", rescan_menu),
        Item("󰆓  Saqlangan tarmoqlar", saved_list),
        Item("󰖪  Wi-Fi'ni o'chirish", toggle_radio),
        settings,
    ]

    current = next((n for n in networks if n.in_use), None)
    if current:
        device = wifi_device()
        address = link_info(device).address if device else ""
        parts = ["Ulangan", f"signal {signal_word(current.signal)}"]
        parts += [band(current.freq), address]
        mesg = header(current.ssid, " · ".join(p for p in parts if p), wired)
        return Menu(items, mesg, active=(0,))
    found = "Tarmoqni tanlang" if networks else "Atrofda tarmoq topilmadi"
    return Menu(items, header("Wi-Fi ulanmagan", found, wired))


_rescan_requested = False


def rescan_menu() -> bool:
    global _rescan_requested
    _rescan_requested = True
    notify("Tarmoqlar qidirilmoqda...")
    return True


def main_loop() -> None:
    global _rescan_requested
    while True:
        rescan, _rescan_requested = ("yes" if _rescan_requested else "no"), False
        menu = build_menu(rescan)
        index = ui.pick(
            [i.label for i in menu.items],
            icon=ICON,
            placeholder="Tarmoq qidirish",
            mesg=menu.mesg,
            active=menu.active,
        )
        if index is None or not menu.items[index].action():
            return


def main(argv: list[str]) -> int:
    if argv[1:] == ["--list"]:
        menu = build_menu()
        print(menu.mesg)
        print("\n".join(i.label for i in menu.items))
        return 0
    if argv[1:]:
        print("Usage: wifi_menu.py [--list]", file=sys.stderr)
        return 2
    if ui.close_open_menu():
        return 0
    if radio_enabled():
        ui.spawn(["nmcli", "device", "wifi", "rescan"])  # keeps the next open fresh
    main_loop()
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
