"""Hermetic tests for bluetooth_menu.py: no real adapter, rofi or sysfs access."""

from __future__ import annotations

import sys
import tempfile
import time
import unittest
from dataclasses import dataclass
from pathlib import Path
from unittest import mock

SCRIPTS = Path(__file__).resolve().parent.parent / ".config/hypr/scripts"
sys.path.insert(0, str(SCRIPTS))

import bluetooth_menu as bm
import rofi_menu as ui

PAD = "A0:00:00:00:00:01"
HEADSET = "14:00:00:00:00:02"
MOUSE = "22:00:00:00:00:03"
UNNAMED = "33:00:00:00:00:04"


@dataclass
class Fake:
    name: str
    icon: str
    paired: bool = True
    trusted: bool = True
    connected: bool = False
    reachable: bool = True
    pairable: bool = True


class FakeSystem:
    """Stateful stand-in for bluetoothctl, rofi, rfkill, notify-send and pkill."""

    def __init__(self) -> None:
        self.powered: bool | None = True
        self.can_power_on = True
        self.devices = {
            PAD: Fake("Wireless Controller", "input-gaming", connected=True),
            HEADSET: Fake("WH-CH520", "audio-headset"),
        }
        self.nearby: dict[str, Fake] = {
            MOUSE: Fake("MX <Mouse>", "input-mouse", paired=False, trusted=False),
            UNNAMED: Fake(UNNAMED.replace(":", "-"), "", paired=False),
        }
        self.calls: list[list[str]] = []
        self.screens: list[tuple[list[str], str]] = []
        self.answers: list[str | None] = []
        self.notes: list[str] = []
        self.menu_open = False
        self.scanner: mock.Mock | None = None

    def run(
        self, args: list[str], stdin: str | None = None, timeout: float | None = 45
    ) -> ui.Result:
        self.calls.append(args)
        program = Path(args[0]).name
        if program == "bluetoothctl":
            return self.bluetoothctl(args[1:])
        if program == "rofi_dropdown.sh":
            return self.rofi(args, stdin or "")
        if program == "notify-send":
            self.notes.append(f"{args[-2]} | {args[-1]}")
        elif program == "pkill":
            return ui.Result(0 if self.menu_open else 1, "")
        return ui.Result(0, "")

    def background(self, args: list[str]) -> mock.Mock:
        self.calls.append(args)
        self.devices.update(self.nearby)
        self.scanner = mock.Mock()
        return self.scanner

    def rofi(self, args: list[str], stdin: str) -> ui.Result:
        rows = stdin.split("\n")
        mesg = args[args.index("-mesg") + 1] if "-mesg" in args else ""
        self.screens.append((rows, mesg))
        answer = self.answers.pop(0) if self.answers else None
        if answer is None:
            return ui.Result(1, "")
        for index, row in enumerate(rows):
            if answer in row:
                return ui.Result(0, f"{index}\n")
        raise AssertionError(f"no row containing {answer!r} in {rows}")

    def bluetoothctl(self, a: list[str]) -> ui.Result:
        if a == ["show"]:
            if self.powered is None:
                return ui.Result(1, "No default controller available\n")
            state = "yes" if self.powered else "no"
            return ui.Result(0, f"Controller X (public)\n\tPowered: {state}\n")
        if a[0] == "devices":
            lines = [
                f"Device {mac} {d.name}"
                for mac, d in self.devices.items()
                if a[1:] != ["Paired"] or d.paired
            ]
            return ui.Result(0, "\n".join(["[CHG] noise", *lines]))
        if a[0] == "power":
            if a[1] == "off" or self.can_power_on:
                self.powered = a[1] == "on"
            return ui.Result(0, "")
        if a[:2] == ["--agent", "NoInputNoOutput"]:
            device = self.devices[a[3]]
            device.paired = device.pairable
            return ui.Result(0 if device.pairable else 1, "")
        command, mac = a[0], a[1]
        device = self.devices[mac]
        if command == "info":
            flags = {
                "Paired": device.paired,
                "Trusted": device.trusted,
                "Connected": device.connected,
            }
            lines = [f"\t{k}: {'yes' if v else 'no'}" for k, v in flags.items()]
            lines += [f"\tAlias: {device.name}", f"\tIcon: {device.icon}"]
            if mac == HEADSET and device.connected:
                lines.append("\tBattery Percentage: 0x50 (80)")
            return ui.Result(0, "\n".join([f"Device {mac} (public)", *lines]))
        if command == "connect":
            device.connected = device.reachable
        elif command == "disconnect":
            device.connected = False
        elif command in ("trust", "untrust"):
            device.trusted = command == "trust"
        elif command == "remove":
            del self.devices[mac]
        else:
            raise AssertionError(f"unexpected bluetoothctl {a}")
        return ui.Result(0, "")


class Base(unittest.TestCase):
    def setUp(self) -> None:
        self.fake = FakeSystem()
        self.spawned: list[list[str]] = []
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.sysfs = Path(folder.name)
        for target, name, replacement in (
            (ui, "run", self.fake.run),
            (ui, "spawn", self.spawned.append),
            (ui, "background", self.fake.background),
            (bm, "POWER_SUPPLY", self.sysfs),
            (time, "sleep", lambda _seconds: None),
        ):
            patcher = mock.patch.object(target, name, replacement)
            patcher.start()
            self.addCleanup(patcher.stop)

    def open(self, *answers: str | None) -> None:
        self.fake.answers = list(answers)
        self.assertEqual(bm.main(["bluetooth_menu"]), 0)
        self.assertEqual(self.fake.answers, [], "not every scripted answer was used")

    def commands(self) -> list[str]:
        return [" ".join(a[1:]) for a in self.fake.calls if a[0] == "bluetoothctl"]


class MainMenu(Base):
    def test_layout_connected_first_with_kernel_battery(self) -> None:
        supply = self.sysfs / f"ps-controller-battery-{PAD.lower()}"
        supply.mkdir()
        (supply / "capacity").write_text("35\n")
        self.open(None)
        rows, mesg = self.fake.screens[0]
        self.assertIn("Wireless Controller", rows[0])
        self.assertIn("35%", rows[0])
        self.assertIn("Ulangan", rows[0])
        self.assertIn("WH-CH520", rows[1])
        self.assertNotIn("Ulangan", rows[1])
        self.assertIn("Ulangan: Wireless Controller", mesg)

    def test_off_then_on_shows_devices(self) -> None:
        self.fake.powered = False
        self.open("yoqish", None)
        self.assertEqual(len(self.fake.screens[0][0]), 2)
        self.assertIn("WH-CH520", "".join(self.fake.screens[1][0]))

    def test_power_on_failure_is_reported(self) -> None:
        self.fake.powered, self.fake.can_power_on = False, False
        self.open("yoqish")
        self.assertTrue(any("yoqib bo'lmadi" in n for n in self.fake.notes))

    def test_no_adapter(self) -> None:
        self.fake.powered = None
        self.open(None)
        self.assertIn("topilmadi", self.fake.screens[0][1])

    def test_second_click_only_closes(self) -> None:
        self.fake.menu_open = True
        self.open()
        self.assertEqual(self.fake.screens, [])

    def test_power_off_asks_when_something_is_connected(self) -> None:
        self.open("o'chirish", "Yo'q", None)
        self.assertTrue(self.fake.powered)
        self.open("o'chirish", "Ha,")
        self.assertFalse(self.fake.powered)

    def test_power_off_is_direct_when_nothing_is_connected(self) -> None:
        self.fake.devices[PAD].connected = False
        self.open("o'chirish")
        self.assertFalse(self.fake.powered)


class Actions(Base):
    def test_one_click_connect(self) -> None:
        self.open("WH-CH520")
        self.assertTrue(self.fake.devices[HEADSET].connected)
        self.assertEqual(len(self.fake.screens), 1)

    def test_connect_failure_gives_hint_and_retry(self) -> None:
        self.fake.devices[HEADSET].reachable = False
        self.open("WH-CH520", "Qayta urinish", None)
        self.assertIn("Quloqchin", self.fake.screens[1][1])
        self.assertEqual(self.commands().count(f"connect {HEADSET}"), 2)

    def test_disconnect(self) -> None:
        self.open("Wireless Controller", "Uzish")
        self.assertFalse(self.fake.devices[PAD].connected)

    def test_toggle_auto_connect_stays_in_device_menu(self) -> None:
        self.open("Wireless Controller", "Avtomatik ulanish", None)
        self.assertFalse(self.fake.devices[PAD].trusted)
        self.assertTrue(any("o'chirilgan" in r for r in self.fake.screens[2][0]))

    def test_sound_settings_only_for_audio(self) -> None:
        self.open("Wireless Controller", None)
        self.assertFalse(any("Ovoz" in r for r in self.fake.screens[1][0]))
        self.fake.devices[HEADSET].connected = True
        self.open("WH-CH520", "Ovoz")
        self.assertIn(["pavucontrol"], self.spawned)

    def test_forget_needs_confirmation(self) -> None:
        self.open("unutish", "WH-CH520", "Yo'q", None)
        self.assertIn(HEADSET, self.fake.devices)
        self.open("unutish", "WH-CH520", "Ha,", None)
        self.assertNotIn(HEADSET, self.fake.devices)
        self.assertIn(PAD, self.fake.devices)


class Pairing(Base):
    def test_scan_pair_trust_connect(self) -> None:
        self.open("Yangi qurilma", "MX")
        mouse = self.fake.devices[MOUSE]
        self.assertEqual((mouse.paired, mouse.trusted, mouse.connected), (True, True, True))
        self.assertIsNotNone(self.fake.scanner)
        assert self.fake.scanner is not None
        self.fake.scanner.terminate.assert_called_once()

    def test_unnamed_and_paired_devices_are_not_offered(self) -> None:
        self.open("Yangi qurilma", None)
        rows = self.fake.screens[1][0]
        self.assertEqual(len(rows), 3)  # mouse, rescan, back
        self.assertIn("MX <Mouse>", rows[0])

    def test_pair_failure_offers_blueman(self) -> None:
        self.fake.nearby[MOUSE].pairable = False
        self.open("Yangi qurilma", "MX", "Blueman")
        self.assertIn(["blueman-manager"], self.spawned)
        self.assertNotIn(f"trust {MOUSE}", self.commands())
        self.assertIn("&lt;Mouse&gt;", self.fake.screens[2][1])

    def test_nothing_found(self) -> None:
        self.fake.nearby = {}
        self.open("Yangi qurilma", "Orqaga", None)
        self.assertIn("topilmadi", self.fake.screens[1][1])


if __name__ == "__main__":
    unittest.main()
