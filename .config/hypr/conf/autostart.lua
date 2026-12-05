---@module 'hl'

hl.on("hyprland.start", function()
    -- 1. Core agents, cursor, and session-local daemons
    -- (waybar, swaync, hypridle, awww, portals, and notify daemons are systemd-managed)
    -- nm-applet is omitted because Waybar's network module + networkmanager_dmenu + SwayNC handle Wi-Fi
    -- without spawning duplicate SNI tray items.
    hl.exec_cmd("pgrep -xu \"$USER\" polkit-gnome-authentication-agent-1 >/dev/null || /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1")
    hl.exec_cmd("hyprctl setcursor Bibata-Modern-Ice 24")
    hl.exec_cmd("pgrep -xu \"$USER\" blueman-applet >/dev/null || blueman-applet")
    hl.exec_cmd("pgrep -xu \"$USER\" hyprsunset >/dev/null || hyprsunset")

    -- 2. RGB restore (backgrounded to prevent blocking)
    hl.exec_cmd("~/.config/hypr/scripts/rgb_restore.sh &")

    -- 3. Cliphist (-max-items must precede subcommand `store`)
    hl.exec_cmd("pgrep -fxu \"$USER\" 'wl-paste --type text --watch cliphist -max-items 50 store' >/dev/null || wl-paste --type text --watch cliphist -max-items 50 store")
    hl.exec_cmd("pgrep -fxu \"$USER\" 'wl-paste --type image --watch cliphist -max-items 50 store' >/dev/null || wl-paste --type image --watch cliphist -max-items 50 store")

    -- 4. Startup Apps
    hl.exec_cmd("kitty")
end)
