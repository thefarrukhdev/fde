#!/usr/bin/env python3
"""Rofi dropdown for Bluetooth (BlueZ), same look and behaviour as the Wi-Fi menu.

(no args)  open the menu; running it again closes it (Waybar toggle)
--list     print the header and rows, then exit (no UI, no changes)
"""

from __future__ import annotations

import re
import sys
import time
from collections.abc import Callable
from dataclasses import dataclass
from pathlib import Path

import rofi_menu as ui
from rofi_menu import Item, back, header

ICON = "󰂯"
NAME_WIDTH = 24
CONNECT_TIMEOUT = 25
PAIR_TIMEOUT = 40
SCAN_SECONDS = 8
# Discovery keeps running while the user picks: BlueZ drops unpaired devices without it.
SCAN_KEEPALIVE = 90
MAX_FOUND = 20
POWER_SUPPLY = Path("/sys/class/power_supply")

DEVICE_LINE = re.compile(r"^Device ((?:[0-9A-F]{2}:){5}[0-9A-F]{2}) (.*)$", re.IGNORECASE)
AUDIO_ICONS = ("audio-headset", "audio-headphones", "audio-card", "audio-speakers")


def notify(title: str, body: str = "", *, ms: int = 3500) -> None:
    ui.notify("bluetooth", title, body, ms=ms)


# ── BlueZ ────────────────────────────────────────────────────────────────────


@dataclass(frozen=True)
class Device:
    mac: str
    name: str
    icon: str = ""
    paired: bool = False
    trusted: bool = False
    connected: bool = False
    battery: int | None = None


def bluetoothctl(*args: str, timeout: float = 10) -> ui.Result:
    return ui.run(["bluetoothctl", *args], timeout=timeout)


def adapter_state() -> bool | None:
    """True/False for powered on/off, None when there is no adapter."""
    match = re.search(r"^\s*Powered: (yes|no)$", bluetoothctl("show").out, re.MULTILINE)
    return None if match is None else match.group(1) == "yes"


def parse_devices(output: str) -> list[tuple[str, str]]:
    """(mac, name) pairs; event lines and debug noise are ignored."""
    matches = (DEVICE_LINE.match(line) for line in output.splitlines())
    return [(m.group(1), m.group(2)) for m in matches if m]


def sysfs_battery(mac: str) -> int | None:
    """Game controllers report their charge to the kernel rather than to BlueZ."""
    keys = (mac.lower(), mac.lower().replace(":", "_"))
    try:
        for supply in POWER_SUPPLY.iterdir():
            if any(key in supply.name.lower() for key in keys):
                return int((supply / "capacity").read_text().strip())
    except (OSError, ValueError):
        return None
    return None


def parse_info(mac: str, name: str, output: str) -> Device:
    fields: dict[str, str] = {}
    for line in output.splitlines():
        key, separator, value = line.strip().partition(": ")
        if separator:
            fields.setdefault(key, value)
    battery: int | None = None
    match = re.search(r"\((\d+)\)", fields.get("Battery Percentage", ""))
    if match:
        battery = int(match.group(1))
    connected = fields.get("Connected") == "yes"
    if battery is None and connected:
        battery = sysfs_battery(mac)
    return Device(
        mac=mac,
        name=fields.get("Alias") or name,
        icon=fields.get("Icon", ""),
        paired=fields.get("Paired") == "yes",
        trusted=fields.get("Trusted") == "yes",
        connected=connected,
        battery=battery,
    )


def device_info(mac: str, name: str = "") -> Device:
    return parse_info(mac, name, bluetoothctl("info", mac).out)


def paired_devices() -> list[Device]:
    listed = parse_devices(bluetoothctl("devices", "Paired").out)
    devices = [device_info(mac, name) for mac, name in listed]
    return sorted(devices, key=lambda d: (not d.connected, d.name.lower()))


def unpaired_devices() -> list[Device]:
    """Named devices seen by the current scan."""
    paired = {mac for mac, _ in parse_devices(bluetoothctl("devices", "Paired").out)}
    found = [
        (mac, name)
        for mac, name in parse_devices(bluetoothctl("devices").out)
        if mac not in paired and name.replace("-", ":").upper() != mac.upper()
    ]
    return [device_info(mac, name) for mac, name in found[:MAX_FOUND]]


# ── Presentation ─────────────────────────────────────────────────────────────


def device_icon(icon: str) -> str:
    return {
        "audio-headset": "󰋋",
        "audio-headphones": "󰋋",
        "audio-card": "󰓃",
        "audio-speakers": "󰓃",
        "input-keyboard": "󰌌",
        "input-mouse": "󰍽",
        "input-gaming": "󰊖",
        "phone": "󰏲",
        "computer": "󰌢",
    }.get(icon, "󰂯")


def battery_text(level: int | None) -> str:
    return "" if level is None else f"󰁹 {level}%"


def device_row(device: Device) -> str:
    mark = "󰄬" if device.connected else " "
    name = ui.fit(device.name, NAME_WIDTH)
    state = "Ulangan" if device.connected else ""
    row = f"{mark} {device_icon(device.icon)}  {name:<{NAME_WIDTH}}  "
    return f"{row}{battery_text(device.battery):<6}  {state}".rstrip()


def connect_hint(icon: str) -> str:
    if icon == "input-gaming":
        return "Geympaddagi markaziy tugmani (PS / Xbox) bosing"
    if icon in AUDIO_ICONS:
        return "Quloqchin yoqilgan va yaqinda ekanini tekshiring"
    return "Qurilma yoqilgan va yaqinda ekanini tekshiring"


def choose(items: list[Item], mesg: str, placeholder: str = "Tanlang") -> bool:
    return ui.choose(items, mesg, icon=ICON, placeholder=placeholder)


def confirm(title: str, question: str, yes: str, action: Callable[[], bool]) -> bool:
    items = [Item("󰁍  Yo'q, orqaga", back), Item(yes, action)]
    return choose(items, header(title, question))


# ── Actions (return True to show the main menu again) ────────────────────────


def open_manager() -> bool:
    ui.spawn(["blueman-manager"])
    return False


def open_sound_settings() -> bool:
    ui.spawn(["pavucontrol"])
    return False


def power_on() -> bool:
    ui.run(["rfkill", "unblock", "bluetooth"])
    for attempt in range(2):  # the adapter needs a moment after rfkill unblock
        bluetoothctl("power", "on")
        if adapter_state():
            notify("Bluetooth yoqildi")
            return True
        if attempt == 0:
            time.sleep(1)
    notify("Bluetooth'ni yoqib bo'lmadi", ms=5000)
    return False


def power_off(connected: list[Device]) -> bool:
    def switch_off() -> bool:
        ok = bluetoothctl("power", "off").ok
        notify("Bluetooth o'chirildi" if ok else "O'chirib bo'lmadi")
        return False

    if not connected:
        return switch_off()
    names = ", ".join(d.name for d in connected)
    question = f"{names} uziladi. O'chirilsinmi?"
    return confirm("Bluetooth", question, "󰂲  Ha, o'chirilsin", switch_off)


def connect(device: Device) -> bool:
    notify("Ulanmoqda...", device.name, ms=CONNECT_TIMEOUT * 1000)
    bluetoothctl("connect", device.mac, timeout=CONNECT_TIMEOUT)
    if device_info(device.mac).connected:
        notify("Ulandi", device.name)
        return False
    notify("Ulanib bo'lmadi", device.name, ms=5000)
    items = [
        Item("󰑐  Qayta urinish", lambda: connect(device)),
        Item("󰁍  Orqaga", back),
    ]
    return choose(items, header(device.name, "Ulanib bo'lmadi", connect_hint(device.icon)))


def disconnect(device: Device) -> bool:
    bluetoothctl("disconnect", device.mac)
    failed = device_info(device.mac).connected
    notify("Uzib bo'lmadi" if failed else "Uzildi", device.name)
    return False


def set_trust(device: Device, trusted: bool) -> bool:
    if not bluetoothctl("trust" if trusted else "untrust", device.mac).ok:
        notify("O'zgartirib bo'lmadi", device.name)
    return device_menu(device_info(device.mac, device.name))


def forget(device: Device) -> bool:
    def remove() -> bool:
        ok = bluetoothctl("remove", device.mac).ok
        notify("Qurilma unutildi" if ok else "O'chirib bo'lmadi", device.name)
        return True

    question = "Juftlik o'chiriladi, keyin qaytadan juftlash kerak. Unutilsinmi?"
    return confirm(device.name, question, "󰆴  Ha, unutilsin", remove)


def device_menu(device: Device) -> bool:
    items = [Item("󰅖  Uzish", lambda: disconnect(device))]
    if device.icon in AUDIO_ICONS:
        items.append(Item("󰕾  Ovoz sozlamalari", open_sound_settings))
    auto = "yoqilgan" if device.trusted else "o'chirilgan"
    items += [
        Item(f"󰁪  Avtomatik ulanish: {auto}", lambda: set_trust(device, not device.trusted)),
        Item("󰆴  Qurilmani unutish", lambda: forget(device)),
        Item("󰁍  Orqaga", back),
    ]
    charge = "" if device.battery is None else f"Batareya {device.battery}%"
    return choose(items, header(device.name, "Ulangan", charge))


def forget_list(devices: list[Device]) -> bool:
    def forget_one(device: Device) -> Callable[[], bool]:
        return lambda: forget(device)

    items = [Item("󰁍  Orqaga", back)]
    items += [Item(f"{device_icon(d.icon)}  {ui.clean(d.name)}", forget_one(d)) for d in devices]
    return choose(items, header("Qurilmani unutish", "Qurilmani tanlang"))


def pair(device: Device) -> bool:
    notify("Juftlanmoqda...", device.name, ms=PAIR_TIMEOUT * 1000)
    # "Just works" pairing: enough for headsets, mice and controllers.
    ui.run(
        ["bluetoothctl", "--agent", "NoInputNoOutput", "pair", device.mac],
        timeout=PAIR_TIMEOUT,
    )
    paired = device_info(device.mac, device.name)
    if paired.paired:
        bluetoothctl("trust", device.mac)
        return connect(paired)
    notify("Juftlab bo'lmadi", device.name, ms=5000)
    items = [
        Item("󰒓  Blueman orqali juftlash (PIN kerak bo'lsa)", open_manager),
        Item("󰁍  Orqaga", back),
    ]
    mesg = header(device.name, "Juftlab bo'lmadi", "Qurilma juftlash rejimidami?")
    return choose(items, mesg)


def scan_and_pair() -> bool:
    notify("Qurilmalar qidirilmoqda...", "Qurilmani juftlash rejimiga o'tkazing", ms=SCAN_SECONDS * 1000)
    scanner = ui.background(["bluetoothctl", "--timeout", str(SCAN_KEEPALIVE), "scan", "on"])
    if scanner is None:
        notify("Qidirib bo'lmadi", ms=5000)
        return False
    try:
        time.sleep(SCAN_SECONDS)
        found = unpaired_devices()

        def pair_one(device: Device) -> Callable[[], bool]:
            return lambda: pair(device)

        def pick_device(device: Device) -> str:
            return f"{device_icon(device.icon)}  {ui.fit(device.name, NAME_WIDTH)}"

        items = [Item(pick_device(d), pair_one(d)) for d in found]
        items += [
            Item("󰑐  Qayta qidirish", scan_and_pair),
            Item("󰁍  Orqaga", back),
        ]
        hint = "Ulash uchun tanlang" if found else "Yangi qurilma topilmadi"
        return choose(items, header("Yangi qurilmalar", hint), "Qurilma qidirish")
    finally:
        scanner.terminate()


# ── Main menu ────────────────────────────────────────────────────────────────


@dataclass(frozen=True)
class Menu:
    items: list[Item]
    mesg: str
    active: tuple[int, ...] = ()


def build_menu() -> Menu:
    settings = Item("󰒓  Qo'shimcha sozlamalar", open_manager)
    powered = adapter_state()
    if powered is None:
        return Menu([settings], header("Bluetooth adapteri topilmadi"))
    if not powered:
        turn_on = Item("󰂯  Bluetooth'ni yoqish", power_on)
        return Menu([turn_on, settings], header("Bluetooth o'chirilgan"))

    devices = paired_devices()
    connected = [d for d in devices if d.connected]

    def open_device(device: Device) -> Callable[[], bool]:
        if device.connected:
            return lambda: device_menu(device)
        return lambda: connect(device)

    items = [Item(device_row(d), open_device(d)) for d in devices]
    items.append(Item("󰍉  Yangi qurilma qidirish", scan_and_pair))
    if devices:
        items.append(Item("󰆴  Qurilmani unutish", lambda: forget_list(devices)))
    items += [Item("󰂲  Bluetooth'ni o'chirish", lambda: power_off(connected)), settings]

    if connected:
        status = "Ulangan: " + ", ".join(d.name for d in connected)
    else:
        status = "Ulangan qurilma yo'q"
    active = tuple(range(len(connected)))
    return Menu(items, header("Bluetooth yoqilgan", status), active)


def main_loop() -> None:
    while True:
        menu = build_menu()
        index = ui.pick(
            [i.label for i in menu.items],
            icon=ICON,
            placeholder="Qurilma qidirish",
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
        print("Usage: bluetooth_menu.py [--list]", file=sys.stderr)
        return 2
    if not ui.close_open_menu():
        main_loop()
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
