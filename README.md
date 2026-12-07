# FDE (Farrukh's Desktop Environment) 🚀

![Arch Linux](https://img.shields.io/badge/OS-Arch%20Linux-1793D1?logo=arch-linux&logoColor=white&style=for-the-badge)
![Hyprland](https://img.shields.io/badge/WM-Hyprland-00A58B?logo=wayland&logoColor=white&style=for-the-badge)
![Kitty](https://img.shields.io/badge/Terminal-Kitty-black?logo=gnome-terminal&style=for-the-badge)

Welcome to **FDE** — this is not just a collection of dotfiles. It is a fully configured, uncompromising, and blazing fast **Desktop Environment** built on top of Arch Linux and Hyprland. 

Designed for power users, **FDE** strips away the bloat (like old ML4W dependencies) and provides a pure, keyboard-driven, and highly optimized Linux experience.

## ✨ Features
- **Zero-Grace Lockscreen:** Bulletproof `hyprlock` configuration with frosted-glass blur, battery indicator, MPRIS now-playing metadata, and zero grace period.
- **Midnight Slate ↔ Matugen Engine:** Toggleable dual theme system (`Super+Alt+T` or middle-click Waybar `∞`) via [`theme.sh`](.config/hypr/scripts/theme.sh) driving Hyprland, Waybar, SwayNC, Rofi, Kitty, Quickshell, GTK3/4, Qt5/6, and Btop.
- **Resident Quickshell Widgets:** Frosted glass Volume/Brightness OSD with PipeWire Cava visualizer, centered Power Menu (`Super+Escape`), and Calendar/Weather popup driven by shared [`Jelly.qml`](.config/quickshell/Jelly.qml) spring physics, plus a 3D perspective wallpaper picker (`Super+W`) with `OutBack` tactile feedback.
- **Liquid Motion & Audio Visualizer:** Spatial overshoot curves (`spatial_spring`, `fluid_pop`) in Hyprland, overshoot GTK3 transitions (`Waybar`, `SwayNC`, `Wlogout`), live Waybar Cava bars, and safe runtime `hyprexpo` config support.
- **Blazing Fast Terminal:** ZSH startup optimized with Starship ANSI-synced prompt, `btop` frosted transparency, and Kitty cursor trails.
- **AI-Driven Setup:** Fully documented provisioning guide (`AI_INSTRUCTIONS.md`) so AI agents can recreate this exact environment cleanly.

## 📁 Repository Structure
- `.config/hypr/` - Modular Lua Hyprland configuration (`plugins.lua`, `theme.sh`, `cava_waybar.sh`).
- `.config/quickshell/` - Quickshell Midnight Slate desktop shell (`VolumeOsd`, `PowerMenu`, `CalendarWeather`, `hyprquickpaper`).
- `.config/fde-presets/midnight-slate/` & `.config/matugen/` - Preset snapshots and Matugen 4.2.0 templates.
- `.config/waybar/`, `.config/swaync/`, `.config/rofi/`, `.config/cava/` - Frosted glass panel, notifications, launchers, and audio visualizer.
- `.config/gtk-3.0/`, `.config/gtk-4.0/`, `.config/qt5ct/`, `.config/qt6ct/`, `.config/Kvantum/`, `.config/Code/User/` - Unified `adw-gtk3-dark`, `MidnightSlate`, `Fira Sans`, and Midnight Slate VS Code (`Super+Shift+E`) styling.
- `.config/fastfetch/` - `Midnight Slate` card layout system info (`ff` / `sys`).
- `AI_INSTRUCTIONS.md` - AI provisioning manifesto.

## 🛠️ Philosophy
FDE is built on the philosophy of **"Less is More, but Fast is Everything."** 
Every component is hand-picked, explicitly configured, and stripped of unnecessary dependencies to ensure maximum performance and a professional aesthetic.
