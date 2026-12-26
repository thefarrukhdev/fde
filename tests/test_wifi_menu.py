"""Hermetic tests for wifi_menu.py: no real nmcli, rofi or network access.

Run: python3 -m unittest discover -s tests -v
"""

from __future__ import annotations

import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

SCRIPTS = Path(__file__).resolve().parent.parent / ".config/hypr/scripts"
sys.path.insert(0, str(SCRIPTS))

import rofi_menu as ui
import wifi_menu as wm

HOME_NET = "Home_5G"
SECRET = "correct horse:battery\\staple"


def esc(value: str) -> str:
    return value.replace("\\", "\\\\").replace(":", "\\:")


class FakeSystem:
    """Stateful stand-in for nmcli, rofi, notify-send, qrencode and pkill."""

    def __init__(self) -> None:
        self.radio = True
        self.wifi = True
        self.wired = False
        # ssid -> (security, signal, freq)
        self.air: dict[str, tuple[str, int, int]] = {
            HOME_NET: ("WPA2", 80, 5260),
            "Neighbor": ("WPA2", 40, 2417),
            "Cafe": ("", 55, 2437),
            "Office": ("WPA2 802.1X", 60, 5180),
        }
        self.passwords = {HOME_NET: SECRET, "Neighbor": "neighbor-pass", "Cafe": ""}
        # uuid -> {ssid, stamp, psk, autoconnect}
        self.profiles: dict[str, dict[str, str]] = {}
        self.current: str | None = None
        self.calls: list[tuple[list[str], str | None]] = []
        self.screens: list[tuple[list[str], str]] = []
        self.answers: list[str | None] = []
        self.notes: list[str] = []
        self.counter = 0
        self.rofi_running = False
        self.fail_add = False
        self.current = self.add_profile(HOME_NET, SECRET, stamp=100)

    def add_profile(self, ssid: str, psk: str = "", stamp: int = 1) -> str:
        self.counter += 1
        uuid = f"00000000-0000-0000-0000-{self.counter:012d}"
        self.profiles[uuid] = {"ssid": ssid, "psk": psk, "stamp": str(stamp)}
        return uuid

    def ssids(self) -> list[str]:
        return [p["ssid"] for p in self.profiles.values()]

    def current_ssid(self) -> str | None:
        return self.profiles[self.current]["ssid"] if self.current else None

    # ── dispatch ──

    def run(
        self, args: list[str], stdin: str | None = None, timeout: float | None = 45
    ) -> ui.Result:
        self.calls.append((args, stdin))
        program = Path(args[0]).name
        if program == "nmcli":
            return self.nmcli(args[1:], stdin)
        if program == "rofi_dropdown.sh":
            return self.rofi(args, stdin or "")
        if program == "notify-send":
            self.notes.append(f"{args[-2]} | {args[-1]}")
        elif program == "qrencode":
            Path(args[args.index("-o") + 1]).write_bytes(b"png")
        elif program == "pkill":
            return ui.Result(0 if self.rofi_running else 1, "")
        elif program == "wifi_toggle.sh":
            self.radio = not self.radio
        return ui.Result(0, "")

    def rofi(self, args: list[str], stdin: str) -> ui.Result:
        rows = stdin.split("\n") if stdin else []
        mesg = args[args.index("-mesg") + 1] if "-mesg" in args else ""
        self.screens.append((rows, mesg))
        if not self.answers:
            return ui.Result(1, "")
        answer = self.answers.pop(0)
        if answer is None:
            return ui.Result(1, "")
        if "-password" in args:
            return ui.Result(0, answer + "\n")
        if "-show-icons" in args:
            return ui.Result(0, "0\n")
        for index, row in enumerate(rows):
            if answer in row:
                return ui.Result(0, f"{index}\n")
        raise AssertionError(f"no row containing {answer!r} in {rows}")

    def nmcli(self, a: list[str], stdin: str | None) -> ui.Result:
        ok = ui.Result(0, "")
        if a == ["-t", "-f", "WIFI", "radio"]:
            return ui.Result(0, "enabled\n" if self.radio else "disabled\n")
        if a == ["-t", "-f", "DEVICE,TYPE,STATE", "device"]:
            out = "wlan0:wifi:connected\n" if self.wifi else ""
            out += f"eth0:ethernet:{'connected' if self.wired else 'unavailable'}\n"
            return ui.Result(0, out)
        if "list" in a and "wifi" in a:
            lines = [
                f"{'*' if s == self.current_ssid() else ' '}:{esc(s)}:{sec}:{sig}:{f} MHz"
                for s, (sec, sig, f) in self.air.items()
            ]
            return ui.Result(0, "\n".join(lines))
        if a == ["-t", "-f", "UUID,TYPE,TIMESTAMP", "connection", "show"]:
            lines = [
                f"{u}:802-11-wireless:{p['stamp']}" for u, p in self.profiles.items()
            ]
            return ui.Result(0, "\n".join(lines + ["x:bridge:5"]))
        if a[:3] == ["-t", "-f", "connection.uuid,802-11-wireless.ssid"]:
            blocks = [
                f"connection.uuid:{u}\n802-11-wireless.ssid:{esc(self.profiles[u]['ssid'])}\n"
                for u in a[6::2]
            ]
            return ui.Result(0, "\n".join(blocks))
        if a[:3] == ["-t", "-f", "IP4"]:
            out = "IP4.ADDRESS[1]:192.168.1.7/24\nIP4.GATEWAY:192.168.1.1\n"
            return ui.Result(0, out + "IP4.DNS[1]:192.168.1.1\n")
        if a[:2] == ["-g", "GENERAL.CON-UUID"]:
            return ui.Result(0, (self.current or "") + "\n")
        if a[:3] == ["-s", "-g", "802-11-wireless-security.psk"]:
            return ui.Result(0, esc(self.profiles[a[-1]]["psk"]) + "\n")
        if a[:2] == ["connection", "add"]:
            if self.fail_add:
                return ui.Result(2, "", "Error")
            uuid = self.add_profile(a[a.index("ssid") + 1], stamp=0)
            return ui.Result(0, f"Connection 'x' ({uuid}) successfully added.\n")
        if a[:2] == ["--wait", "30"]:
            uuid = a[a.index("uuid") + 1]
            profile = self.profiles[uuid]
            if stdin:
                key, _, value = stdin.rstrip("\n").partition(":")
                assert key == "802-11-wireless-security.psk"
                profile["psk"] = value
            if self.passwords.get(profile["ssid"]) == profile["psk"]:
                self.current = uuid
                return ok
            self.current = None
            return ui.Result(4, "", "Secrets were required, but not provided")
        if a[:2] == ["connection", "modify"]:
            self.profiles[a[3]]["autoconnect"] = a[-1]
            return ok
        if a[:2] == ["connection", "delete"]:
            del self.profiles[a[3]]
            if self.current == a[3]:
                self.current = None
            return ok
        if a[:2] == ["device", "disconnect"]:
            self.current = None
            return ok
        raise AssertionError(f"unexpected nmcli {a}")


class Base(unittest.TestCase):
    def setUp(self) -> None:
        self.fake = FakeSystem()
        self.copied: list[tuple[str, bool]] = []
        self.spawned: list[list[str]] = []

        def clipboard(text: str, *, sensitive: bool) -> bool:
            self.copied.append((text, sensitive))
            return True

        for name, replacement in (
            ("run", self.fake.run),
            ("spawn", self.spawned.append),
            ("clipboard", clipboard),
        ):
            patcher = mock.patch.object(ui, name, replacement)
            patcher.start()
            self.addCleanup(patcher.stop)
        wm._rescan_requested = False

    def open(self, *answers: str | None) -> None:
        self.fake.answers = list(answers)
        self.assertEqual(wm.main(["wifi_menu"]), 0)
        self.assertEqual(self.fake.answers, [], "not every scripted answer was used")

    def argv_text(self) -> str:
        return "\n".join(" ".join(args) for args, _ in self.fake.calls)


class Parsing(unittest.TestCase):
    def test_split_terse_unescapes(self) -> None:
        self.assertEqual(wm.split_terse(r"a\:b:c\\d::e"), ["a:b", "c\\d", "", "e"])

    def test_networks_dedupe_hidden_and_order(self) -> None:
        lines = [
            " :Mesh:WPA2:90:5180 MHz",
            "*:Mesh:WPA2:50:2417 MHz",
            " :Strong:WPA2:95:5180 MHz",
            " ::WPA2:99:5180 MHz",
            " :a\\:b:WPA3:10:5955 MHz",
            "garbage",
        ]
        nets = wm.parse_networks("\n".join(lines))
        self.assertEqual([n.ssid for n in nets], ["Mesh", "Strong", "a:b"])
        self.assertEqual((nets[0].signal, nets[0].in_use), (50, True))

    def test_classify(self) -> None:
        cases = {
            "": wm.Security.OPEN,
            "--": wm.Security.OPEN,
            "WPA2": wm.Security.PSK,
            "WPA1 WPA2": wm.Security.PSK,
            "WPA2 WPA3": wm.Security.PSK,
            "WPA3": wm.Security.SAE,
            "OWE": wm.Security.OWE,
            "WPA2 802.1X": wm.Security.UNSUPPORTED,
            "WEP": wm.Security.UNSUPPORTED,
        }
        for text, expected in cases.items():
            self.assertIs(wm.classify(text), expected, text)

    def test_password_rules(self) -> None:
        for good in ("12345678", "x" * 63, "a" * 64):
            self.assertTrue(wm.valid_password(wm.Security.PSK, good), good)
        for bad in ("", "1234567", "z" * 64, "x" * 65):
            self.assertFalse(wm.valid_password(wm.Security.PSK, bad), bad)
        self.assertTrue(wm.valid_password(wm.Security.SAE, "abc"))
        self.assertFalse(wm.valid_password(wm.Security.SAE, ""))

    def test_rendering_is_safe(self) -> None:
        net = wm.Network("a\tvery long network name <b>&", wm.Security.PSK, 70, 2417, False)
        row = wm.network_row(net, saved=False)
        self.assertNotIn("\t", row)
        self.assertIn("…", row)
        self.assertIn("&lt;x&gt; &amp;", ui.header("<x> &"))

    def test_icons_and_bands(self) -> None:
        self.assertEqual(len({wm.signal_icon(s, False) for s in (5, 20, 40, 60, 90)}), 5)
        self.assertNotEqual(wm.signal_icon(90, True), wm.signal_icon(90, False))
        self.assertEqual(
            [wm.band(f) for f in (0, 2417, 5260, 5955)], ["", "2.4 GHz", "5 GHz", "6 GHz"]
        )

    def test_qr_payload_escapes(self) -> None:
        self.assertEqual(wm.wifi_qr_payload("a;b", 'p:"\\'), r'WIFI:T:WPA;S:a\;b;P:p\:\"\\;;')
        self.assertEqual(wm.wifi_qr_payload("cafe", ""), "WIFI:T:nopass;S:cafe;;")


class MainMenu(Base):
    def test_connected_layout(self) -> None:
        self.open(None)
        rows, mesg = self.fake.screens[0]
        self.assertIn(HOME_NET, rows[0])
        self.assertIn("Ulangan", rows[0])
        self.assertIn("192.168.1.7", mesg)
        self.assertTrue(any("Ochiq" in r for r in rows))
        self.assertFalse(any("Disable" in r or "Wired" in r for r in rows))

    def test_saved_networks_sorted_before_stronger_unknown(self) -> None:
        self.fake.add_profile("Neighbor", "neighbor-pass")
        self.open(None)
        rows, _ = self.fake.screens[0]
        self.assertIn("Neighbor", rows[1])
        self.assertIn("Saqlangan", rows[1])

    def test_radio_off_then_enable(self) -> None:
        self.fake.radio = False
        self.open("yoqish")
        rows, mesg = self.fake.screens[0]
        self.assertEqual(len(rows), 2)
        self.assertIn("o'chirilgan", mesg)
        self.assertTrue(self.fake.radio)

    def test_no_wifi_device_with_cable(self) -> None:
        self.fake.wifi, self.fake.wired = False, True
        self.open(None)
        _, mesg = self.fake.screens[0]
        self.assertIn("topilmadi", mesg)
        self.assertIn("Kabel", mesg)

    def test_nothing_around(self) -> None:
        self.fake.air, self.fake.current = {}, None
        self.open(None)
        self.assertIn("topilmadi", self.fake.screens[0][1])
        self.assertIn("--rescan yes", self.argv_text())

    def test_rescan_reopens_with_fresh_scan(self) -> None:
        self.open("Qayta qidirish", None)
        self.assertEqual(len(self.fake.screens), 2)
        self.assertIn("--rescan yes", self.argv_text())

    def test_second_click_only_closes(self) -> None:
        self.fake.rofi_running = True
        self.open()
        self.assertEqual(self.fake.screens, [])

    def test_turn_off_and_settings(self) -> None:
        self.open("o'chirish")
        self.assertFalse(self.fake.radio)
        self.fake.radio = True
        self.open("Qo'shimcha")
        self.assertIn(["nm-connection-editor"], self.spawned)


class Connecting(Base):
    def test_new_network_success(self) -> None:
        self.open("Neighbor", "neighbor-pass")
        self.assertEqual(self.fake.current_ssid(), "Neighbor")
        self.assertEqual(self.fake.profiles[self.fake.current or ""]["autoconnect"], "yes")
        self.assertNotIn("neighbor-pass", self.argv_text())

    def test_wrong_password_leaves_no_junk_and_restores(self) -> None:
        before = self.fake.current
        self.open("Neighbor", "wrong-pass-1", "wrong-pass-2", "wrong-pass-3")
        self.assertEqual(self.fake.current, before)
        self.assertEqual(self.fake.ssids(), [HOME_NET])
        self.assertIn("Parolni tekshiring", self.fake.screens[-1][1])

    def test_retry_after_wrong_password(self) -> None:
        self.open("Neighbor", "wrong-pass-1", "neighbor-pass")
        self.assertEqual(self.fake.current_ssid(), "Neighbor")
        self.assertEqual(sorted(self.fake.ssids()), [HOME_NET, "Neighbor"])

    def test_short_password_creates_nothing(self) -> None:
        self.open("Neighbor", "123", None)
        self.assertNotIn("connection add", self.argv_text())
        self.assertIn("8 tadan", self.fake.screens[-1][1])

    def test_cancel_password_keeps_connection(self) -> None:
        before = self.fake.current
        self.open("Neighbor", None)
        self.assertEqual(self.fake.current, before)
        self.assertNotIn("connection add", self.argv_text())

    def test_open_network_needs_no_password(self) -> None:
        self.open("Cafe")
        self.assertEqual(self.fake.current_ssid(), "Cafe")
        self.assertEqual(len(self.fake.screens), 1)

    def test_enterprise_goes_to_editor(self) -> None:
        self.open("Office")
        self.assertIn(["nm-connection-editor"], self.spawned)
        self.assertNotIn("connection add", self.argv_text())

    def test_profile_creation_failure(self) -> None:
        self.fake.fail_add = True
        self.open("Neighbor", "neighbor-pass")
        self.assertEqual(self.fake.current_ssid(), HOME_NET)
        self.assertTrue(any("yaratib" in n for n in self.fake.notes))

    def test_interrupted_connection_removes_new_profile(self) -> None:
        interrupted = mock.patch.object(wm, "activate", side_effect=KeyboardInterrupt)
        with interrupted, self.assertRaises(KeyboardInterrupt):
            self.open("Neighbor", "neighbor-pass")
        self.assertEqual(self.fake.ssids(), [HOME_NET])

    def test_saved_network_one_click(self) -> None:
        self.fake.add_profile("Neighbor", "neighbor-pass")
        self.open("Neighbor")
        self.assertEqual(self.fake.current_ssid(), "Neighbor")
        self.assertEqual(len(self.fake.screens), 1)

    def test_saved_failure_keeps_profile_unless_replaced(self) -> None:
        self.fake.add_profile("Neighbor", "old-password")
        self.open("Neighbor", None)
        self.assertIn("Neighbor", self.fake.ssids())
        self.open("Neighbor", "Parolni qayta", "neighbor-pass")
        self.assertEqual(self.fake.current_ssid(), "Neighbor")
        self.assertEqual(self.fake.ssids().count("Neighbor"), 1)


class ConnectedActions(Base):
    def test_disconnect(self) -> None:
        self.open(HOME_NET, "Uzish")
        self.assertIsNone(self.fake.current)

    def test_copy_password_is_marked_sensitive(self) -> None:
        self.open(HOME_NET, "Parolni nusxalash")
        self.assertEqual(self.copied, [(SECRET, True)])
        self.assertNotIn(SECRET, self.argv_text())

    def test_copy_ip(self) -> None:
        self.open(HOME_NET, "IP manzilni")
        self.assertEqual(self.copied, [("192.168.1.7", False)])

    def test_qr_password_only_on_stdin(self) -> None:
        self.open(HOME_NET, "QR kod", "Yopish")
        self.assertNotIn(SECRET, self.argv_text())
        stdin = [s for a, s in self.fake.calls if a[0] == "qrencode"]
        self.assertEqual(stdin, [wm.wifi_qr_payload(HOME_NET, SECRET)])
        image = next(a for a, _ in self.fake.calls if a[0] == "qrencode")
        self.assertFalse(Path(image[image.index("-o") + 1]).exists())

    def test_back_returns_to_main(self) -> None:
        self.open(HOME_NET, "Orqaga", None)
        self.assertEqual(len(self.fake.screens), 3)

    def test_forget_needs_confirmation(self) -> None:
        self.open(HOME_NET, "unutish", "Yo'q", None)
        self.assertEqual(self.fake.ssids(), [HOME_NET])
        self.open(HOME_NET, "unutish", "Ha,", None)
        self.assertEqual(self.fake.ssids(), [])

    def test_saved_list_forgets_every_duplicate_only(self) -> None:
        self.fake.add_profile("Gone", "p")
        self.fake.add_profile("Gone", "p")
        self.open("Saqlangan tarmoqlar", "Gone", "Ha,", None)
        self.assertEqual(self.fake.ssids(), [HOME_NET])


class EndToEnd(unittest.TestCase):
    """Real process, fake binaries on PATH."""

    def script(self, *args: str, nmcli: str) -> subprocess.CompletedProcess[str]:
        with tempfile.TemporaryDirectory() as folder:
            fake = Path(folder) / "nmcli"
            fake.write_text(f"#!/bin/sh\n{nmcli}\n")
            fake.chmod(0o755)
            return subprocess.run(
                [sys.executable, str(SCRIPTS / "wifi_menu.py"), *args],
                env={**os.environ, "PATH": f"{folder}:/usr/bin"},
                capture_output=True,
                text=True,
                timeout=20,
                check=False,
            )

    def test_list_with_broken_nmcli_does_not_crash(self) -> None:
        done = self.script("--list", nmcli="exit 8")
        self.assertEqual((done.returncode, done.stderr), (0, ""))
        self.assertIn("topilmadi", done.stdout)

    def test_usage(self) -> None:
        self.assertEqual(self.script("--bogus", nmcli="exit 0").returncode, 2)

    def test_run_reports_missing_binary_and_timeout(self) -> None:
        self.assertEqual(ui.run(["/nonexistent"]).code, 127)
        self.assertEqual(ui.run(["sleep", "5"], timeout=0.1).code, 124)


if __name__ == "__main__":
    unittest.main()
