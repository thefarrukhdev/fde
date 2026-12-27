#!/usr/bin/env bash
# Copy the system-wide configuration under system/ to /.
#
#   scripts/install-system.sh                   preview the portable files
#   sudo scripts/install-system.sh --apply      install them
#   add --laptop for the files tied to the ASUS TUF FX506HM hardware
#
# Replaced files are saved in /var/backups/fde-<time>/. DESTDIR targets another root.
set -euo pipefail

usage() { sed -n '2,8p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; }

apply=0
sets=(common)
for arg in "$@"; do
    case $arg in
        --apply) apply=1 ;;
        --laptop) sets+=(laptop-fx506hm) ;;
        -h | --help)
            usage
            exit 0
            ;;
        *)
            usage >&2
            exit 2
            ;;
    esac
done

repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
dest=${DESTDIR:-}
if (( apply && EUID != 0 )) && [[ -z $dest ]]; then
    echo "install-system.sh: --apply writes to /, run it with sudo" >&2
    exit 1
fi
backup="$dest/var/backups/fde-$(date +%Y%m%d-%H%M%S)-$$"
stock=${FDE_STOCK_THEME:-/usr/share/plymouth/themes/script}
theme=usr/share/plymouth/themes/arch-kali-white
changes=0

# $1 = source file, $2 = path below the root
place() {
    local target="$dest/$2"
    if cmp -s -- "$1" "$target"; then
        echo "ok      /$2"
        return
    fi
    changes=$((changes + 1))
    if [[ -e $target ]]; then
        echo "backup  /$2"
        if (( apply )); then install -Dm644 -- "$target" "$backup/$2"; fi
    fi
    echo "write   /$2"
    if (( apply )); then install -Dm644 -- "$1" "$target"; fi
}

for set_name in "${sets[@]}"; do
    root="$repo/system/$set_name"
    while IFS= read -r -d '' file; do
        place "$file" "${file#"$root"/}"
    done < <(find "$root" -type f -print0 | sort -z)
done

# These two password-prompt pictures are Plymouth's own, so they come from its package.
for name in box lock; do
    if [[ -f $stock/$name.png ]]; then
        place "$stock/$name.png" "$theme/$name.png"
    else
        echo "skip    /$theme/$name.png (install plymouth first)"
    fi
done

echo
if (( changes == 0 )); then
    echo "Everything is already in place."
elif (( apply )); then
    echo "Done: $changes file(s) written."
    echo "Boot splash: add the plymouth hook to mkinitcpio and 'quiet splash' to the kernel line,"
    echo "then run: sudo plymouth-set-default-theme -R arch-kali-white"
    echo "Login screen: install the SDDM theme 'winter' from https://github.com/Darkkal44/qylock"
else
    echo "Dry run: $changes file(s) differ, nothing was touched. Re-run with sudo and --apply."
fi
