# AI Setup Guide for Farrukh's System

Hello AI Assistant! If the user asks you to "set up my system" or "install my dotfiles", execute these steps autonomously.

## 1. Package Installation (Official Repos)
Install essential packages via `pacman`:
`hyprland waybar kitty rofi swaync cliphist grim slurp wl-clipboard hyprlock hypridle hyprsunset hyprpicker brightnessctl playerctl upower jq psmisc eza zoxide bat fzf neovim starship polkit-gnome rtkit xdg-desktop-portal-hyprland xdg-desktop-portal-gtk blueman nm-connection-editor pavucontrol qt5ct qt6ct kvantum adw-gtk-theme nautilus wf-recorder tesseract tesseract-data-eng quickshell cava matugen imagemagick ffmpeg zsh zsh-autosuggestions zsh-syntax-highlighting ttf-firacode-nerd ttf-jetbrains-mono-nerd otf-font-awesome git`

## 2. AUR Packages (`yay`)
If `yay` is missing, clone `https://aur.archlinux.org/yay-bin.git` and build it, then install:
`google-chrome visual-studio-code-bin waypaper awww wlogout networkmanager-dmenu-git sddm`

Note: Custom local assets (`Fira Sans` under `/usr/share/fonts/Fira_Sans/`, `Bibata-Modern-Ice` and `kora` under `~/.local/share/icons/`) are installed separately if not packaged via AUR. For workspace overview, build `sandwichfarm/hyprexpo` matching the active Hyprland ABI into `~/.local/share/hyprload/hyprexpo.so` with `~/.local/share/hyprload/hyprexpo.abi`.

## 3. Configuration Deployment (Symlinks)
Link dotfiles from this repository into `~/` and `~/.config/`:
- Link `.zshrc`, `.zshrc_custom`, `.bashrc`, `.gtkrc-2.0`, `.Xresources` into `~/`
- Link `.config/{hypr,waybar,swaync,rofi,wlogout,kitty,quickshell,cava,fde-presets,matugen,ml4w,qt5ct,qt6ct,Kvantum,btop,fastfetch,gtk-3.0,gtk-4.0,waypaper,environment.d,networkmanager-dmenu,xdg-desktop-portal}` into `~/.config/`
- Link `.config/starship.toml` and `.config/code-flags.conf` into `~/.config/`
- Link `.config/Code/User/settings.json` into `~/.config/Code/User/settings.json`
- Link `.config/systemd/user/{awww.service,quickshell.service,battery-notify.service,media-notify.service}` and `.config/systemd/user/{waybar,swaync,hypridle}.service.d/*.conf` into `~/.config/systemd/user/`

## 4. Services & Shell
Enable system services (`bluetooth`, `NetworkManager`, `rtkit-daemon`, `sddm`) and user services (`awww.service`, `quickshell.service`, `hypridle.service`, `waybar.service`, `swaync.service`, `battery-notify.service`, `media-notify.service`), and set the default shell to `zsh`.
