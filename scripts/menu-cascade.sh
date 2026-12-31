#!/usr/bin/env bash
# Menu items in Dolphin and other KDE applications rise in one after another.
# Builds the small Qt style in styles/cascade (it draws with Kvantum underneath)
# and selects it. Needs g++, pkg-config and the Qt 6 headers (base-devel, qt6-base).
#
#   scripts/menu-cascade.sh                    show what would happen
#   scripts/menu-cascade.sh --apply            build, install and select it
#   scripts/menu-cascade.sh --remove --apply   go back to plain Kvantum
set -euo pipefail

usage() { sed -n '2,8p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; }

apply=0
remove=0
for arg in "$@"; do
    case $arg in
        --apply) apply=1 ;;
        --remove) remove=1 ;;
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
source_dir="$repo/styles/cascade"
# env.lua puts this directory on QT_PLUGIN_PATH.
target="$HOME/.local/lib/qt6/plugins/styles/libfdecascade.so"

select_style() { kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle "$1"; }

if (( apply )) && ! command -v kwriteconfig6 >/dev/null; then
    echo "menu-cascade: kwriteconfig6 is missing (package: kconfig)" >&2
    exit 1
fi

if (( remove )); then
    if (( apply )); then
        select_style kvantum
        rm -f -- "$target"
        echo "Removed. KDE applications use Kvantum again; reopen them."
    else
        echo "Would select kvantum and delete $target"
    fi
    exit 0
fi

if (( !apply )); then
    echo "Would build $source_dir -> $target and select the style fde-cascade"
    echo "Dry run: nothing was changed. Re-run with --apply."
    exit 0
fi

for tool in g++ pkg-config; do
    command -v "$tool" >/dev/null || { echo "menu-cascade: $tool is missing (package: base-devel)" >&2; exit 1; }
done
pkg-config --exists Qt6Widgets || { echo "menu-cascade: Qt 6 development files not found (package: qt6-base)" >&2; exit 1; }
moc="$(pkg-config --variable=libexecdir Qt6Core)/moc"

build=$(mktemp -d)
trap 'rm -rf -- "$build"' EXIT
read -r -a includes <<<"$(pkg-config --cflags-only-I Qt6Widgets)"
# moc needs the include paths to expand the plugin interface macro.
"$moc" "${includes[@]}" "$source_dir/fdecascade.cpp" -o "$build/fdecascade.moc"
read -r -a flags <<<"$(pkg-config --cflags --libs Qt6Widgets)"
g++ -std=c++17 -O2 -fPIC -shared -Wall -Wextra -DQT_PLUGIN -DQT_NO_DEBUG -I"$build" -I"$source_dir" \
    "$source_dir/fdecascade.cpp" -o "$build/libfdecascade.so" "${flags[@]}"

# Selected only after a successful build, so a broken toolchain cannot leave KDE without a style.
install -Dm755 -- "$build/libfdecascade.so" "$target"
select_style fde-cascade
echo "Installed. Reopen Dolphin to see it. Log out once if it does not load."
