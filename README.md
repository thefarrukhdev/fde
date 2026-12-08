<div align="center">

# FDE — Farrukh's Desktop Environment

**A modular, high-refresh Hyprland 0.57+ (Lua) & Quickshell workstation built on Arch Linux.**

[![OS: Arch Linux](https://img.shields.io/badge/OS-Arch%20Linux-1793D1?logo=arch-linux&logoColor=white&style=for-the-badge)](https://archlinux.org/)
[![WM: Hyprland 0.57+](https://img.shields.io/badge/WM-Hyprland%200.57%2B-00A58B?logo=wayland&logoColor=white&style=for-the-badge)](https://hyprland.org/)
[![Shell: Quickshell + Waybar](https://img.shields.io/badge/Shell-Quickshell%20%2B%20Waybar-6C7CE0?style=for-the-badge)](https://quickshell.outfoxxed.me/)
[![Theme: Midnight Slate / Matugen](https://img.shields.io/badge/Theme-Midnight%20Slate%20%E2%86%94%20Matugen-1E2433?style=for-the-badge)](.config/hypr/scripts/theme.sh)

[UI Showcase](#-ui-showcase) · [Architecture](#-architecture--highlights) · [Themes](#-midnight-slate--matugen-engine) · [Keybindings](#-keybindings--gestures) · [Setup](#-setup--deployment) · [Structure](#-repository-structure)

<br />

<img src="assets/screenshots/desktop-overview.webp" alt="FDE Desktop Overview — Hyprland, Waybar, Kitty, Fastfetch, and Btop" width="100%" />

<sub><i>Clean workspace running Hyprland (1920x1080 @ 144Hz), Kitty + Fastfetch, Btop, and the top Waybar pill layout with live Cava audio bars.</i></sub>

</div>

---

## What is FDE?

**FDE** is not an uncurated dump of scattered dotfiles — it is a cohesive desktop environment designed around **visual consistency, tactile spring motion, and 144Hz responsiveness**:

- **Zero fragmentation across UI layers:** Hyprland, Waybar, Quickshell, SwayNC, Rofi, Kitty, Btop, GTK3/4, Qt5/6, and VS Code share synchronized palettes, typography (`Fira Sans`), and border radii.
- **Resident Quickshell Desktop Core:** Instead of spawning ad-hoc scripts for every overlay, a persistent Quickshell daemon serves the Volume/Brightness/Media OSD, live OSD settings modal, Calendar & Weather popup, Power Menu, and 3D perspective wallpaper picker.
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

## 🧩 Architecture & Highlights

| Layer | Config Path | Role |
| :--- | :--- | :--- |
| **Compositor** | [`.config/hypr/hyprland.lua`](.config/hypr/hyprland.lua) | Modular Lua entrypoint loading `monitors.lua`, `env.lua`, `input.lua`, `settings.lua`, `rules.lua`, `keybinds.lua`, `autostart.lua`, and `plugins.lua` with sandboxed `colors.lua` loading. |
| **Desktop Shell** | [`.config/quickshell/shell.qml`](.config/quickshell/shell.qml) | Resident QML widgets (`VolumeOsd`, `PowerMenu`, `CalendarWeather`, `CustomizationSettings`, `hyprquickpaper`) built on shared [`Theme.qml`](.config/quickshell/Theme.qml) tokens and [`Jelly.qml`](.config/quickshell/Jelly.qml) spring curves. |
| **Status Bar** | [`.config/waybar/`](.config/waybar/config) | Three-island pill bar: **Left** (`custom/os`, workspaces, live Cava visualizer, MPRIS, `∞` multi-tool button), **Center** (`clock`), **Right** (system telemetry + `custom/power`). |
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
| **Matugen** (Dynamic) | Wallpaper-derived Material palette generated from `.config/matugen/` templates | `Super + Alt + T` or **Middle-Click** Waybar `∞` |

Switching modes updates Hyprland borders/colors, Waybar, SwayNC, Rofi, Kitty, Quickshell, GTK3/4, Qt5/6, and Btop consistently in one pass.

---

## ⌨️ Keybindings & Gestures

> Primary modifier: **`SUPER`** (defined in [`keybinds.lua`](.config/hypr/conf/keybinds.lua)) · Touchpad gestures defined in [`input.lua`](.config/hypr/conf/input.lua).

### Launchers, Apps & Overlays

| Shortcut | Action |
| :--- | :--- |
| `Super + Return` | Open Kitty terminal |
| `Super + B` | Launch Google Chrome |
| `Super + E` / `Super + Shift + E` | Nautilus file manager / VS Code |
| `Super + Space` | Rofi app launcher (`drun`) |
| `Super + Shift + Tab` | Rofi window switcher |
| `Super + V` / `Super + C` | Clipboard manager (`cliphist`) / Color picker (`hyprpicker -a`) |
| `Super + W` | 3D Wallpaper Picker (`hyprquickpaper`) |
| `Super + Shift + W` / `Super + Alt + W` | Random wallpaper (`waypaper --random`) / Waypaper GUI |
| `Super + N` / `Super + Shift + N` | SwayNC Control Center / Night Light (`hyprsunset`) toggle |
| `Super + Alt + T` | Toggle Midnight Slate ↔ Matugen theme |
| `Super + Escape` / `Super + Alt + Escape` | Quickshell Power Menu / `wlogout` fallback |
| `Super + L` / `Super + Shift + L` | Lock screen (`lock.sh` / `--wipe`) |

### Windows, Workspaces & Utilities

| Shortcut | Action |
| :--- | :--- |
| `Super + Q` / `Super + Shift + Q` | Close window / Force kill client |
| `Super + F` / `M` / `T` / `P` | Fullscreen / Maximize / Toggle float / Pin |
| `Super + J` / `K` / `Shift + C` | Toggle split / Swap split / Center floating window |
| `Super + D` | Show Desktop ([`show_desktop.sh`](.config/hypr/scripts/show_desktop.sh)) |
| `Super + 0..9` | Switch to workspace `1..10` |
| `Super + S` / `Super + Shift + M` | Toggle scratchpad / Move window to scratchpad |
| `Print` / `Super + Print` / `Super + Shift + S` / `Super + Alt + S` | Screenshot workflows (region & fullscreen) |
| `Super + Shift + O` / `Super + Shift + R` | Screen OCR / Screen recording |
| `Super + Shift + B` / `Alt + B` | Restart Waybar / Toggle Waybar (`SIGUSR1`) |
| `Super + Ctrl + R` | Reload Hyprland configuration |
| `Super + F7` / `F8` & `XF86*` | Display brightness, PipeWire volume, keyboard backlight (`asusctl`), power profile, media controls |

### Waybar `∞` Infinity Pill Mouse Actions
- **Left-Click:** Clipboard Manager
- **Middle-Click:** Toggle Midnight Slate ↔ Matugen theme
- **Right-Click:** Rofi Window Switcher

### Touchpad Gestures (Wayland)

| Gesture | Action |
| :--- | :--- |
| **3-Finger Left / Right** | Switch workspace |
| **3-Finger Down** | Show Desktop (`show_desktop.sh`) |
| **3-Finger Up** | Toggle Special Workspace (or `hyprexpo`) |
| **4-Finger Left / Right** | Cycle active window |
| **4-Finger Up** | Open Rofi launcher |
| **4-Finger Down** | Toggle SwayNC Control Center |

---

## 🚀 Setup & Deployment

A complete, agent-friendly provisioning manifesto is maintained in **[`AI_INSTRUCTIONS.md`](AI_INSTRUCTIONS.md)** covering exact `pacman` and `yay` AUR packages, theme assets (`Fira Sans`, `Bibata-Modern-Ice`, `kora`), optional `hyprexpo.so`, systemd services, and symlink deployment.

Quick manual overview:

1. **Clone the repository:**
   ```bash
   git clone git@github.com:thefarrukhdev/fde.git ~/fde
   ```
2. **Install packages & assets:** Follow the official `pacman`, AUR (`yay`), font/icon, and `zsh` setup steps in [`AI_INSTRUCTIONS.md`](AI_INSTRUCTIONS.md).
3. **Symlink configs cleanly:** Map `~/fde/.config/*` into `~/.config/` and top-level shell/X11 files (`.zshrc`, `.zshrc_custom`, `.bashrc`, `.gtkrc-2.0`, `.Xresources`) into `~/`.
4. **Enable systemd services:** Enable `bluetooth`, `NetworkManager`, `rtkit-daemon`, `sddm` (system) and `awww`, `quickshell`, `hypridle`, `waybar`, `swaync`, `battery-notify`, `media-notify` (user).
5. **Optional ASUS TUF F15 (FX506HM) Tuning:** Review and run [`scripts/optimize-system-root.sh`](scripts/optimize-system-root.sh) with `sudo` if targeting similar Intel i7-11800H + AX210 hardware (`thermald` setup, `iwlwifi` PM & PCI runtime PM).

---

## 📁 Repository Structure

```text
fde/
├── README.md
├── AI_INSTRUCTIONS.md                 # Full Arch Linux package, symlink, and service manifesto
├── scripts/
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
│   ├── fastfetch/                     # System telemetry layout
│   ├── btop/                          # Frosted system monitor config
│   ├── waypaper/                      # Waypaper companion config
│   ├── gtk-3.0/, gtk-4.0/             # GTK styling and Midnight Slate overrides
│   ├── qt5ct/, qt6ct/, Kvantum/       # Qt5/Qt6 & Kvantum Midnight Slate styling
│   ├── Code/, code-flags.conf         # VS Code & Electron Wayland flags
│   ├── environment.d/, systemd/       # Session environment & user service units
│   ├── xdg-desktop-portal/            # Portal preferences
│   ├── networkmanager-dmenu/          # Network menu config
│   ├── ml4w/                          # Legacy reference directory
│   └── starship.toml                  # Starship prompt config
└── .zshrc, .zshrc_custom, .bashrc, .gtkrc-2.0, .Xresources
```

---

## 🛠️ Philosophy

> **"Less is More, but Fast is Everything."**

Every service, shader, curve, and script in FDE exists for a specific reason — stripped of redundant daemons, consistently themed from compositor to terminal, and verified live on hardware.
