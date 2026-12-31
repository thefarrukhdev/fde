<div align="center">

# FDE — Farrukh's Desktop Environment

**A modular, high-refresh Hyprland 0.57+ (Lua) & Quickshell workstation built on Arch Linux.**

[![check](https://github.com/thefarrukhdev/fde/actions/workflows/check.yml/badge.svg)](https://github.com/thefarrukhdev/fde/actions/workflows/check.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT%20%2B%20third--party-blue?style=for-the-badge)](#-license)
[![OS: Arch Linux](https://img.shields.io/badge/OS-Arch%20Linux-1793D1?logo=arch-linux&logoColor=white&style=for-the-badge)](https://archlinux.org/)
[![WM: Hyprland 0.57+](https://img.shields.io/badge/WM-Hyprland%200.57%2B-00A58B?logo=wayland&logoColor=white&style=for-the-badge)](https://hyprland.org/)
[![Shell: Quickshell + Waybar](https://img.shields.io/badge/Shell-Quickshell%20%2B%20Waybar-6C7CE0?style=for-the-badge)](https://quickshell.outfoxxed.me/)
[![Theme: Midnight Slate / Matugen](https://img.shields.io/badge/Theme-Midnight%20Slate%20%E2%86%94%20Matugen-1E2433?style=for-the-badge)](.config/hypr/scripts/theme.sh)

[UI Showcase](#-ui-showcase) · [Bar, touchpad & power](#-on-the-bar-the-touchpad-and-on-battery) · [Architecture](#-architecture--highlights) · [Themes](#-midnight-slate--matugen-engine) · [Keybindings](#-keybindings--gestures) · [Setup](#-setup--deployment) · [Structure](#-repository-structure) · [License](#-license)

<br />

<img src="assets/screenshots/desktop-overview.webp" alt="FDE Desktop Overview — Hyprland, Waybar, Kitty, Fastfetch, and Btop" width="100%" />

<sub><i>Clean workspace running Hyprland (1920x1080 @ 144Hz), Kitty + Fastfetch, Btop, and the top Waybar pill layout.</i></sub>

</div>

---

## What is FDE?

**FDE** is not an uncurated dump of scattered dotfiles — it is a cohesive desktop environment designed around **visual consistency, tactile spring motion, and 144Hz responsiveness**:

- **Zero fragmentation across UI layers:** Hyprland, Waybar, Quickshell, SwayNC, Rofi, Kitty, Btop, GTK3/4, Qt5/6, and VS Code share synchronized palettes, typography (`Fira Sans`), and border radii.
- **Resident Quickshell Desktop Core:** Instead of spawning ad-hoc scripts for every overlay, a persistent Quickshell daemon serves the Volume/Brightness/Media OSD, live OSD settings modal, Calendar & Weather popup, Power Menu, Waybar weather effects and the touchpad map. The 3D wallpaper picker is a Quickshell app too.
- **Modular Lua Configuration:** Hyprland configuration lives in readable, single-purpose Lua modules ([`.config/hypr/`](.config/hypr/README.md)) rather than a monolithic `.conf` file.
- **Instant Dual-Theme Switching:** Flip between the hand-tuned **Midnight Slate** look and wallpaper-reactive **Matugen** themes in one keystroke (`Super + Alt + T`).

---

## 🖼️ UI Showcase

<table>
  <tr>
    <td width="50%" align="center">
      <img src="assets/screenshots/quickshell-calendar.webp" alt="Quickshell Calendar and Weather Popup" width="100%" />
      <br />
      <strong>Quickshell Calendar & Weather</strong><br />
      <sub>Triggered from the center Waybar clock pill with frosted glass tabs and compact date navigation.</sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/screenshots/quickshell-powermenu.webp" alt="Quickshell Power Menu" width="100%" />
      <br />
      <strong>Quickshell Power Menu (<code>Super + Escape</code>)</strong><br />
      <sub>Centered circular session actions (Shutdown, Reboot, Suspend, Lock, Log out, Hibernate) with keyboard mnemonics.</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="assets/screenshots/quickshell-osd.webp" alt="Quickshell OSD Stack and Live Customization Modal" width="100%" />
      <br />
      <strong>OSD Stack & Live Settings</strong><br />
      <sub>PipeWire audio, backlight, and MPRIS media OSD paired with an in-place customization drawer.</sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/screenshots/swaync-control-center.webp" alt="SwayNC Control Center" width="100%" />
      <br />
      <strong>SwayNC Control Center (<code>Super + N</code>)</strong><br />
      <sub>Right-edge notification drawer with Do Not Disturb, Wi-Fi/Bluetooth/Mute/Night-Light/Lock toggles, and sliders.</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="assets/screenshots/rofi-launcher.webp" alt="Rofi Glass App Launcher" width="100%" />
      <br />
      <strong>Rofi Launcher (<code>Super + Space</code>)</strong><br />
      <sub>Frosted Midnight Slate application launcher with tab modes for apps, files, windows, and commands.</sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/screenshots/wallpaper-picker.webp" alt="Hyprquickpaper 3D Wallpaper Carousel" width="100%" />
      <br />
      <strong>3D Wallpaper Picker (<code>Super + W</code>)</strong><br />
      <sub>Perspective wallpaper carousel (<code>hyprquickpaper</code>) backed by the <code>awww</code> Wayland wallpaper daemon.</sub>
    </td>
  </tr>
</table>

---

## 🔋 On the bar, the touchpad and on battery

### Waybar weather

Drawn by a fragment shader inside the bar strip only; clicks pass through to Waybar.

| Shortcut | Effect |
| :--- | :--- |
| `Super + Alt + N` | Snow |
| `Super + Alt + R` | Rain with occasional lightning |
| `Super + Alt + Y` | Starry night with shooting stars |
| `Super + Alt + U` | Aurora |
| `Super + Alt + A` | Automatic: follows the weather outside |
| — | New Year: one minute of fireworks at midnight on 1 January (`qs ipc call weather fireworks` to see it) |

Press the same shortcut again to turn it off; the choice survives reboots. Effects stop on battery and after 3 idle minutes. Measured on an i7-11800H: 2–4 % of one core while running.

Automatic mode asks [Open-Meteo](https://open-meteo.com/) every 15 minutes, using the location the clock popup has cached (rounded to about 1 km). Open the popup once so there is a location.

A green wave sweeps the bar when the charger is plugged in, and a yellow one at 30 %.

### Touchpad edges

Hold `Super` to see a map of the zones: slide the left edge for volume, the right edge for brightness, the bottom edge to seek media, and tap the top strip for a button ([`touchpad-buttons.json`](.config/hypr/touchpad-buttons.json)).

### Clipboard history (`Super + V`)

A panel with a preview pane, thumbnails for images, swatches for colors and filters for text, links, images, colors and pinned entries.

| Key | Action |
| :--- | :--- |
| `Enter` / click | Paste into the window you came from |
| `Shift + Enter` / right click | Copy only |
| `Ctrl + P` | Pin: keep a copy that history rotation and wiping do not touch |
| `Del` | Delete the entry (or unpin) |
| `Ctrl + Shift + Del` twice | Wipe the history; pins stay |
| `Tab` / `Ctrl + 1..6` | Change filter |
| `Ctrl + O` / `Ctrl + R` | Open a link / reveal a hidden entry |

History is stored by [`cliphist`](https://github.com/sentriz/cliphist) (50 entries). Entries that look like passwords or tokens are masked on screen; this is a guess, not protection, and they are still in the history. Content that a password manager marks as sensitive is not stored at all.

### Wi-Fi and Bluetooth menus

Rofi dropdowns opened from the bar, for NetworkManager (with QR sharing) and BlueZ. Wi-Fi passwords reach `nmcli` and `qrencode` on stdin, never as process arguments.

### Battery

On battery the screen dims after 2 minutes and turns off after 5. At 30 % a notification with a chime asks for the charger, followed by further warnings at 20, 10 and 5 %.

---

## 🧩 Architecture & Highlights

| Layer | Config Path | Role |
| :--- | :--- | :--- |
| **Compositor** | [`.config/hypr/hyprland.lua`](.config/hypr/hyprland.lua) | Modular Lua entrypoint loading `monitors.lua`, `env.lua`, `input.lua`, `settings.lua`, `rules.lua`, `keybinds.lua`, `autostart.lua`, and `plugins.lua` with sandboxed `colors.lua` loading. |
| **Desktop Shell** | [`.config/quickshell/shell.qml`](.config/quickshell/shell.qml) | Resident QML widgets (`VolumeOsd`, `PowerMenu`, `CalendarWeather`, `CustomizationSettings`, `ScreenFrame`, `WaybarWeather`, `TouchpadMap`, `ClipboardPanel`, `ShortcutsPanel`) built on shared [`Theme.qml`](.config/quickshell/Theme.qml) tokens and [`Jelly.qml`](.config/quickshell/Jelly.qml) spring curves. |
| **Status Bar** | [`.config/waybar/`](.config/waybar/config) | Three-island pill bar: **Left** (Arch logo, workspaces, running apps, MPRIS), **Center** (clock), **Right** (tray, a drawer with system readings, Bluetooth, network, audio, battery, power). `Super + Alt + M` switches to a vertical left rail. |
| **Notifications & Launchers** | [`.config/swaync/`](.config/swaync/), [`.config/rofi/`](.config/rofi/), [`.config/wlogout/`](.config/wlogout/) | Frosted-glass Control Center, application/window/clipboard menus, and fallback logout screen with overshoot CSS motion. |
| **Terminal & Telemetry** | [`.config/kitty/`](.config/kitty/), [`.config/fastfetch/`](.config/fastfetch/config.jsonc), [`.config/btop/`](.config/btop/), [`.config/cava/`](.config/cava/) | Kitty terminal with Zsh + Starship ANSI prompt, Midnight Slate `fastfetch`, frosted `btop`, and PipeWire `cava`. |
| **Toolkit Parity** | `.config/gtk-3.0/`, `.config/gtk-4.0/`, `.config/qt5ct/`, `.config/qt6ct/`, `.config/Kvantum/`, `.config/Code/User/` | Unified `adw-gtk3-dark`, `MidnightSlate`, `Fira Sans`, cursor (`Bibata-Modern-Ice`), and VS Code theming. |

### Motion & 144Hz Tuning
- **Compositor physics ([`settings.lua`](.config/hypr/conf/settings.lua)):** Uses custom bezier overshoot curves (`spatial_spring`, `fluid_pop`, `menu_accel`) tuned for smooth 144Hz rendering without excessive window overdraw.
- **Hardware cursor & iGPU priority:** Explicitly sets `no_hardware_cursors = false` and Intel iGPU priority via `AQ_DRM_DEVICES` in `env.lua` for responsive frame pacing on hybrid laptop GPUs.
- **Lockscreen & Idle:** `hyprlock` with zero grace period (`lock.sh` / `--wipe`) paired with `hypridle` screen dim, lock, and DPMS timers plus `hyprsunset` blue-light scheduling.

---

## 🎨 Midnight Slate ↔ Matugen Engine

Theme orchestration is centralized in [`.config/hypr/scripts/theme.sh`](.config/hypr/scripts/theme.sh):

| Mode | Source | Trigger |
| :--- | :--- | :--- |
| **Midnight Slate** (Default) | Curated dark slate snapshots in `.config/fde-presets/midnight-slate/` | `Super + Alt + T` |
| **Matugen** (Dynamic) | Wallpaper-derived Material palette generated from `.config/matugen/` templates | `Super + Alt + T` |

Switching modes updates Hyprland borders/colors, Waybar, SwayNC, Rofi, Kitty, Quickshell, GTK3/4, Qt5/6, and Btop consistently in one pass.

---

## ⌨️ Keybindings & Gestures

> Primary modifier: **`SUPER`** (defined in [`keybinds.lua`](.config/hypr/conf/keybinds.lua)) · Touchpad gestures defined in [`input.lua`](.config/hypr/conf/input.lua).

### Launchers, Apps & Overlays

| Shortcut | Action |
| :--- | :--- |
| `Super + /` | Help panel: every shortcut, searchable, click to run |
| `Super + Return` | Open Kitty terminal |
| `Super + B` | Launch Google Chrome |
| `Super + E` / `Super + Shift + E` | Dolphin file manager / VS Code |
| `Super + Space` | Rofi app launcher (`drun`) |
| `Super + Shift + Tab` | Rofi window switcher |
| `Super + V` / `Super + C` | [Clipboard panel](#clipboard-history-super--v) / Color picker (`hyprpicker -a`) |
| `Super + W` | 3D Wallpaper Picker (`hyprquickpaper`) |
| `Super + Shift + W` / `Super + Alt + W` | Random wallpaper (`waypaper --random`) / Waypaper GUI |
| `Super + N` / `Super + Shift + N` | SwayNC Control Center / Night Light (`hyprsunset`) toggle |
| `Super + Alt + T` | Toggle Midnight Slate ↔ Matugen theme |
| `Super + Escape` / `Super + Alt + Escape` | Quickshell Power Menu / `wlogout` fallback |
| `Super + Alt + M` | Top bar ↔ left rail |
| `Super` (hold) | Touchpad map |
| `Super + L` / `Super + Shift + L` | Lock screen (`lock.sh` / `--wipe`) |

### Windows, Workspaces & Utilities

| Shortcut | Action |
| :--- | :--- |
| `Super + Q` / `Super + Shift + Q` | Close window / Force kill client |
| `Super + F` / `M` / `T` / `P` | Fullscreen / Maximize / Toggle float / Pin |
| `Super + J` / `K` / `Shift + C` | Toggle split / Swap split / Center floating window |
| `Super + D` | Show Desktop ([`show_desktop.sh`](.config/hypr/scripts/show_desktop.sh)) |
| `Super + 0..9` / `Super + Shift + 0..9` | Switch to / move window to workspace `1..10` |
| `Super + Tab` / `Alt + Tab` | Previous workspace / cycle windows |
| `Super + Arrows` | Focus; with `Shift` move, `Alt` swap, `Ctrl` resize |
| `` Super + ` `` | Workspace overview (needs the optional `hyprexpo` plugin) |
| `Super + S` / `Super + Shift + M` | Toggle scratchpad / Move window to scratchpad |
| `Print` / `Super + Print` / `Super + Shift + S` / `Super + Alt + S` | Screenshot workflows (region & fullscreen) |
| `Super + Shift + O` / `Super + Shift + R` | Screen OCR / Screen recording |
| `Super + Shift + B` / `Super + Alt + B` | Restart Waybar / Toggle Waybar (`SIGUSR1`) |
| `Super + Ctrl + R` | Reload Hyprland configuration |
| `Super + F7` / `F8` & `XF86*` | Display brightness, PipeWire volume, keyboard backlight (`asusctl`), power profile, media controls |

### Touchpad Gestures (Wayland)

| Gesture | Action |
| :--- | :--- |
| **3-Finger Left / Right** | Switch workspace |
| **3-Finger Down** | Show Desktop (`show_desktop.sh`) |
| **3-Finger Up** | Toggle Special Workspace (or `hyprexpo`) |
| **3-Finger Pinch Out / In** | Toggle fullscreen / floating |
| **4-Finger Left / Right** | Cycle active window |
| **4-Finger Up** | Open Rofi launcher |
| **4-Finger Down** | Toggle SwayNC Control Center |

---

## 🚀 Setup & Deployment

On a fresh Arch Linux install with [`yay`](https://aur.archlinux.org/yay-bin.git):

```bash
git clone https://github.com/thefarrukhdev/fde.git ~/fde
cd ~/fde
sudo pacman -S --needed - < packages/desktop.txt
yay -S --needed - < packages/aur.txt
scripts/install.sh --apply              # user configs; leave out --apply to preview
scripts/desktop-settings.sh --apply     # GTK theme, icons, cursor, fonts (dconf)
scripts/folder-color.py --apply         # indigo folders in Dolphin and Ark, no root needed
scripts/menu-cascade.sh --apply         # menu items in Dolphin rise in one after another
sudo scripts/install-system.sh --apply  # optional: login screen, boot splash, tuning
xargs -L1 code --install-extension < packages/vscode-extensions.txt
```

Then enable the services and log in again:

```bash
sudo systemctl enable NetworkManager bluetooth rtkit-daemon sddm
systemctl --user enable awww quickshell hypridle waybar swaync battery-notify media-notify
chsh -s /bin/zsh
```

The first start uses a saved blue palette. Run `scripts/fetch-wallpapers.sh` to download the Wallhaven wallpapers, then press `Super + Alt + T` to take the colours from the wallpaper, which is how this laptop runs.

Touchpad edges are optional, because the service reads `/dev/input` and your user must be in the `input` group. That also lets any program you run read your keyboard and mouse, so skip it if that matters to you:

```bash
sudo usermod -aG input "$USER"      # log in again afterwards
systemctl --user enable touchpad-edges
```

**On the same laptop** (ASUS TUF F15 FX506HM) also install `packages/laptop-fx506hm.txt` with `yay`, run `sudo scripts/install-system.sh --apply --laptop` and enable `asusd`, `supergfxd` and `thermald`. [`scripts/optimize-system-root.sh`](scripts/optimize-system-root.sh) is further root tuning for that hardware: read it first. **On other hardware** leave those out; `hypr/conf/monitors.lua` is a portable monitor default. 

**If your user is not `farrukh`**, some configs need your home path (the Wi-Fi menu and Qt colours would break without it). Run this once in `~/fde`:

```bash
git grep -lz /home/farrukh -- .config .local .gtkrc-2.0 | xargs -0 sed -i "s|/home/farrukh|$HOME|g"
```

### Not in this repository

- Passwords, tokens, SSH keys, browser profiles, the git identity and `~/.zshrc_secrets`: copy them yourself or sign in again.
- The SDDM theme `winter`: it comes from [qylock](https://github.com/Darkkal44/qylock), which has no license to redistribute it.
- The boot chime, wallpapers you added yourself, and suspend workarounds that are still being debugged.
- Everyday applications unrelated to the desktop (games, office, messengers, databases).

---

## 📁 Repository Structure

```text
fde/
├── README.md, LICENSE, THIRD_PARTY.md
├── AI_INSTRUCTIONS.md                 # Full Arch Linux package, symlink, and service manifesto
├── .github/workflows/check.yml        # CI: tests, shellcheck, Lua and Python syntax
├── styles/cascade/                    # Qt style plugin behind the menu cascade
├── packages/                          # pacman, AUR, laptop and VS Code extension lists
├── system/                            # /etc and boot splash files: common and laptop-only
├── tests/                             # Menus, clipboard, installer, configs, weather codes
├── .local/                            # rgb-panel, wallpaper helper, Dolphin menu, color scheme, icons
├── scripts/
│   ├── install.sh                     # Link the configs into $HOME, with backups
│   ├── install-system.sh              # Copy system/ to /, with backups
│   ├── desktop-settings.sh            # GTK settings kept in dconf
│   ├── folder-color.py                # Folder colour for Dolphin, without root
│   ├── menu-cascade.sh                # Builds and selects the menu animation style
│   ├── fetch-wallpapers.sh            # Re-download the wallpapers
│   └── optimize-system-root.sh        # Optional root hardware tuning (thermald, AX210, runtime PM)
├── assets/
│   └── screenshots/                   # Showcase WebP captures for README
├── .config/
│   ├── hypr/                          # Modular Lua Hyprland config, plugins, scripts, lock/idle/sunset
│   ├── quickshell/                    # Resident QML shell (OSD, PowerMenu, CalendarWeather, hyprquickpaper)
│   ├── waybar/                        # Top pill bar config and CSS styling
│   ├── swaync/                        # Notification Control Center config and styles
│   ├── rofi/                          # Midnight Slate app, window, and clipboard launchers
│   ├── wlogout/                       # Fallback logout menu styling
│   ├── wofi/                          # Wofi config
│   ├── fde-presets/midnight-slate/    # Locked Midnight Slate preset snapshots
│   ├── matugen/                       # Matugen templates for dynamic theming
│   ├── kitty/                         # Terminal emulator configuration
│   ├── cava/                          # Waybar & OSD audio visualizer config
│   ├── mpv/                           # Video player
│   ├── nvim/                          # Neovim (LazyVim)
│   ├── fastfetch/                     # System telemetry layout
│   ├── btop/                          # Frosted system monitor config
│   ├── waypaper/                      # Waypaper companion config
│   ├── gtk-3.0/, gtk-4.0/             # GTK styling and Midnight Slate overrides
│   ├── qt5ct/, qt6ct/, Kvantum/       # Qt5/Qt6 & Kvantum Midnight Slate styling
│   ├── Code/, code-flags.conf         # VS Code & Electron Wayland flags
│   ├── environment.d/, systemd/       # Session environment & user service units
│   ├── xdg-desktop-portal/            # Portal preferences
│   ├── networkmanager-dmenu/          # Network menu config
│   └── starship.toml                  # Starship prompt config
└── .zshrc, .zshrc_custom, .bashrc, .gtkrc-2.0, .Xresources
```

---

## 📄 License

Original work in this repository is [MIT](LICENSE). The Kvantum theme is based on KvMojave (GPL-3.0); the [cava](https://github.com/karlstav/cava) shaders and the [wlogout](https://github.com/ArtsyMacaw/wlogout) layout come from those projects (MIT). They keep their own licenses, listed in [`THIRD_PARTY.md`](THIRD_PARTY.md).

---

## 🛠️ Philosophy

> **"Less is More, but Fast is Everything."**

Every service, shader, curve, and script in FDE exists for a specific reason — stripped of redundant daemons, consistently themed from compositor to terminal, and verified live on hardware.
