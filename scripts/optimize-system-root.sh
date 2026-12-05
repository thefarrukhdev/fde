#!/usr/bin/env bash
# Root-level system optimization for ASUS TUF F15 (FX506HM, Intel AX210 + i7-11800H)
# Run with: sudo /home/farrukh/fde/scripts/optimize-system-root.sh
set -euo pipefail

if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
    echo "Please run as root: sudo $0" >&2
    exit 1
fi

BACKUP_DIR="/var/backups/fde-system-cleanup-$(date +%Y%m%d_%H%M%S)"
mkdir -p "$BACKUP_DIR"
echo "Backing up modified/removed files to: $BACKUP_DIR"

# 1. Stop power-daemon conflict: let asusd + thermald manage Intel TigerLake-H cleanly
systemctl disable --now auto-cpufreq.service 2>/dev/null || true
systemctl disable cpupower.service 2>/dev/null || true
systemctl enable --now thermald.service

# Re-enable Intel pstate turbo in case auto-cpufreq left no_turbo=1
if [[ -w /sys/devices/system/cpu/intel_pstate/no_turbo ]]; then
    echo 0 > /sys/devices/system/cpu/intel_pstate/no_turbo
fi

# 2. Remove stale MediaTek MT7921 workarounds (hardware is Intel AX210 [8086:2725])
stale_files=(
    /etc/udev/rules.d/81-mt7921-l1sub.rules
    /etc/udev/rules.d/81-mt7921-power.rules
    /etc/udev/rules.d/81-wifi-no-pm.rules
    /etc/udev/rules.d/99-disable-mt7921e-powersave.rules
    /usr/lib/systemd/system-sleep/mt7921-sleep.sh
    /usr/local/bin/mt7921-l1sub-fix.sh
)

for f in "${stale_files[@]}"; do
    if [[ -e "$f" ]]; then
        cp -a --parents "$f" "$BACKUP_DIR/"
        rm -f "$f"
        echo "Removed stale MT7921 file: $f"
    fi
done

# 3. Enable balanced power saving on Intel AX210 (iwlwifi / iwlmvm)
if [[ -f /etc/modprobe.d/iwlwifi.conf ]]; then
    cp -a --parents /etc/modprobe.d/iwlwifi.conf "$BACKUP_DIR/"
fi
cat <<'EOF' > /etc/modprobe.d/iwlwifi.conf
# Intel Wi-Fi 6E AX210 balanced power saving
options iwlwifi power_save=1
options iwlmvm power_scheme=2
EOF

iw dev wlan0 set power_save on 2>/dev/null || true

# 4. Restore PCI runtime PM on Intel PCIe root port (0000:00:1c.0) & AX210 (0000:2e:00.0)
for dev in /sys/bus/pci/devices/0000:00:1c.0 /sys/bus/pci/devices/0000:2e:00.0; do
    if [[ -w "$dev/power/control" ]]; then
        echo auto > "$dev/power/control"
    fi
done

udevadm control --reload-rules
udevadm trigger --subsystem-match=pci --sysname-match=0000:00:1c.0 --sysname-match=0000:2e:00.0

echo "Done! Current power/Wi-Fi state:"
systemctl is-active asusd.service thermald.service
systemctl is-enabled auto-cpufreq.service cpupower.service 2>&1 || true
iw dev wlan0 get power_save 2>/dev/null || true
