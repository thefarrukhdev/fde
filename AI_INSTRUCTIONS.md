# AI Setup Guide for Farrukh's System

Hello AI Assistant! If the user asks you to "set up my system" or "install my dotfiles", execute these steps autonomously.

## 1. Packages
The lists in `packages/` are the source of truth, one name per line:
- `sudo pacman -S --needed - < packages/desktop.txt`
- If `yay` is missing, clone `https://aur.archlinux.org/yay-bin.git` and build it, then `yay -S --needed - < packages/aur.txt`.
- Only on an ASUS TUF FX506HM: `yay -S --needed - < packages/laptop-fx506hm.txt`.
- VS Code extensions: `xargs -L1 code --install-extension < packages/vscode-extensions.txt`.

## 2. Extras
For the optional workspace overview (`plugins.lua`), build `sandwichfarm/hyprexpo` matching the active Hyprland ABI into `~/.local/share/hyprload/hyprexpo.so` and load it at runtime (`hyprctl plugin load ~/.local/share/hyprload/hyprexpo.so`) after session start rather than synchronously during compositor startup.

## 3. Configuration Deployment (Symlinks)
Run `scripts/install.sh` to preview and `scripts/install.sh --apply` to place the files listed below; existing files are moved to a backup, nothing is deleted. It does not enable services, edit home paths or run `kwriteconfig6`: do those notes by hand. What it places:
- Link `.zshrc`, `.zshrc_custom`, `.bashrc`, `.gtkrc-2.0`, `.Xresources` into `~/`
- Link `.config/{hypr,waybar,swaync,rofi,wlogout,kitty,quickshell,cava,fde-presets,matugen,mpv,qt5ct,qt6ct,Kvantum,btop,fastfetch,gtk-3.0,gtk-4.0,waypaper,environment.d,networkmanager-dmenu,xdg-desktop-portal,wofi,nvim}` into `~/.config/`
- Note: Update absolute home paths in `qt5ct/qt5ct.conf` and `qt6ct/qt6ct.conf` if deploying for a username other than `farrukh`, and update `waypaper/config.ini` `wallpaper =` on first run if using a different image path.
- Link `.config/fontconfig/fonts.conf`, `.local/share/applications/org.kde.dolphin.desktop` and `.config/electron-flags.conf` into the same places under `~`
- Link `.config/starship.toml`, `.config/code-flags.conf` and `.config/chrome-flags.conf` into `~/.config/` (the google-chrome launcher reads the last one)
- Link `.config/Code/User/settings.json` into `~/.config/Code/User/settings.json`
- Link `.local/bin/rgb-panel` into `~/.local/bin/` (keyboard backlight controller, used by `hypr/scripts/rgb_restore.sh` and `kbd_sync.py`; uses the `openrgb` package, or an extracted AppImage at `~/.local/share/OpenRGB/squashfs-root/`).
- Link `.local/bin/fde-set-wallpaper` into `~/.local/bin/` and `.local/share/kio/servicemenus/fde-wallpaper.desktop` into `~/.local/share/kio/servicemenus/` (Dolphin right-click > Set as Wallpaper > Desktop / Lock screen / Both). Hide Plasma's own, non-working entry: `kwriteconfig6 --file kservicemenurc --group Show --key wallpaperfileitemaction false`, then restart Dolphin.
- Link `.local/share/applications/kitty.desktop` and `.local/share/icons/hicolor/scalable/apps/fde-terminal.svg` into the same places under `~/.local/share/` (terminal icon for kitty in Waybar and Rofi).
- **Copy, do not symlink** (KDE apps rewrite these files): `.config/{kdeglobals,dolphinrc,mimeapps.list}` into `~/.config/` and `.local/share/color-schemes/MidnightSlate.colors` into `~/.local/share/color-schemes/`. Dolphin is the file manager (`SUPER+E`, started with `QT_QPA_PLATFORMTHEME=kde`); Qt apps are styled by Kvantum (`widgetStyle=kvantum`, theme `MidnightSlate`).
- Link `.config/systemd/user/{awww.service,quickshell.service,battery-notify.service,media-notify.service,touchpad-edges.service}` and `.config/systemd/user/{waybar,swaync,hypridle}.service.d/*.conf` into `~/.config/systemd/user/`

## 4. Services & Shell
After linking, run `scripts/desktop-settings.sh --apply` (GTK theme, icons, cursor and fonts live in dconf) and `scripts/folder-color.py --apply` (folder colour in Dolphin) and `scripts/menu-cascade.sh --apply` (menu animation; builds a small Qt plugin, needs `base-devel`). Ask the user before `sudo scripts/install-system.sh --apply` (login screen, boot splash, sysctl and NetworkManager files from `system/common`; `--laptop` only on an FX506HM, where `asusd`, `supergfxd` and `thermald` are also enabled).

Enable system services (`bluetooth`, `NetworkManager`, `rtkit-daemon`, `sddm`) and user services (`awww.service`, `quickshell.service`, `hypridle.service`, `waybar.service`, `swaync.service`, `battery-notify.service`, `media-notify.service`), and set the default shell to `zsh`.

Optional, ask the user first: `touchpad-edges.service` needs `sudo usermod -aG input "$USER"`, which also lets any program of that user read the keyboard and mouse.

## 5. First run
- Waybar weather, automatic mode (`SUPER+ALT+A`): open the clock popup once so that a location is cached.
- Wallpapers are not stored in git (170 MB): run `scripts/fetch-wallpapers.sh` to re-download the Wallhaven picks into `~/Pictures/Wallpapers/`; put any other images there too. The picker (`SUPER+W`) builds its own thumbnails (`hyprquickpaper/cache.sh`, needs `magick`, `gm`, `vipsthumbnail` or `ffmpeg`).
- Theme: `~/.config/hypr/scripts/theme.sh preset midnight-slate` (static default; the tracked colour files are already this preset). `SUPER+ALT+T` toggles to wallpaper-driven Matugen colours; `theme.sh` then also recolours Kvantum (`kvantum_sync.py`) and the keyboard backlight (`kbd_sync.py`). Both read pristine bases from `fde-presets/`; never edit `~/.config/Kvantum/MidnightSlate/` by hand, edit `fde-presets/kvantum-base/` instead.
- Bar: `SUPER+ALT+M` toggles Waybar between the top bar and the Caelestia-style left rail (`waybar/modes/{top,left}`). The rounded screen frame for the left rail is `quickshell/ScreenFrame.qml` (loaded from `shell.qml`; keep its constants in sync with `gaps_out`, `rounding`, `rounding_power` and the Waybar `width`).
- Lock screen (`hypr/hyprlock.conf`, `SUPER+L`): background is `~/.cache/fde/lock-bg.jpg`, built from the current wallpaper by `scripts/lock_bg.sh` (sharp photo + left/bottom scrim, needs `python-pillow` and `vipsthumbnail`/`magick`/`gm`; refreshed by `theme.sh` on every wallpaper change, created by `lock.sh` if missing; use `lock_bg.sh --set <img>` / the Dolphin menu, or drop an image into `~/Pictures/LockScreen/`, to use another image instead of the wallpaper; `lock_bg.sh --follow` goes back). Date, greeting, battery, Wi-Fi and now-playing text come from `scripts/lock_info.sh`. Sizes/positions are tuned for 1920x1080; the `$margin`/font knobs are at the top of the file. Fonts: Fira Sans + JetBrainsMono Nerd Font.
- Keyboard: run `rgb-panel --restore` once to create `~/.config/rgb_last_config`; `kbd_sync.py` only changes the colour of an existing config. Needs the `openrgb` udev rules (shipped by the package).
- Monitors: `hypr/monitors.lua` is machine-specific (written by `nwg-displays`) and is intentionally not tracked; `hypr/conf/monitors.lua` is the portable default.
- Shortcuts: every `hl.bind` in `hypr/conf/keybinds.lua` needs `{ description = "Category: text" }` in its single options table; the help panel (`SUPER+/`) lists those and `tests/test_shortcuts.py` fails without one.
- Not tracked on purpose: generated palette files while Matugen mode is active (`colors.*`, `theme.json`, rofi/swaync/kitty/btop colours), `waypaper/config.ini` wallpaper path, screenshots PNG originals (README uses the `.webp` copies).
