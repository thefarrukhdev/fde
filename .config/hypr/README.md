# Hyprland Modular Lua Configuration

Modular, component-driven [Hyprland](https://hyprland.org/) 0.57+ Lua configuration (`hyprland.lua`) integrated with the desktop stack.

## Architecture

- `hyprland.lua` — Entrypoint; loads dynamic palette colors safely from `colors.lua` (sandboxed `loadfile`, with `~/.cache/wal/colors.json` and hex fallbacks) and loads all `conf/*.lua` modules.
- `conf/monitors.lua` — Primary `eDP-1` (`1920x1080@144Hz`) definition and dynamic external display fallback.
- `conf/env.lua` — Wayland/Qt (`qt6ct`)/Electron env vars, Bibata cursor settings, `PATH` propagation, and Intel iGPU (`AQ_DRM_DEVICES`) selection.
- `conf/input.lua` — Keyboard layouts (`us,ru,uz`), touchpad config, and 3/4-finger gestures.
- `conf/settings.lua` — Borders, gaps, blur/shadows, bezier animation curves, hardware cursor (`no_hardware_cursors = false`), and compositor behavior.
- `conf/rules.lua` — Layer rules (Waybar, wlogout, SwayNC, Rofi) and floating/PiP window rules.
- `conf/keybinds.lua` — App launchers, window/workspace management, screenshots, media/brightness OSD, and mouse binds.
- `conf/autostart.lua` — Session-local startup hooks (`polkit-gnome`, tray applets, `hyprsunset`, `cliphist`, `kitty`) complementing systemd user units.

## Companion Configs & Stack

- `hypridle.conf` — Screen dimming, lock warning, session lock, and DPMS idle timers.
- `hyprlock.conf` — Lock screen layout and blur styling.
- `hyprsunset.conf` — Scheduled blue-light / color temperature profiles.
- `scripts/` — Helper scripts (`show_desktop.sh`, `clipboard_manager.sh`, `screenshot.sh`, `nightlight.sh`, `lock.sh`, `power.sh`, `rgb_restore.sh`, and `notify/` OSD scripts).
- Integrated desktop components: `kitty`, `awww`, `waybar`, `swaync`, `rofi`, and `wlogout`.
