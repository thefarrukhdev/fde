---@module 'hl'

hl.on("hyprland.start", function()
    -- 1. Core agents, cursor, and session-local daemons
    -- (waybar, swaync, hypridle, awww, portals, and notify daemons are systemd-managed)
    hl.exec_cmd("/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1")
    hl.exec_cmd("hyprctl setcursor Bibata-Modern-Ice 24")
    hl.exec_cmd("blueman-applet")
    hl.exec_cmd("nm-applet --indicator")
    hl.exec_cmd("hyprsunset")

    -- 2. RGB restore (backgrounded to prevent blocking)
    hl.exec_cmd("~/.config/hypr/scripts/rgb_restore.sh &")

    -- 3. Cliphist (-max-items must precede subcommand `store`)
    hl.exec_cmd("wl-paste --type text --watch cliphist -max-items 50 store")
    hl.exec_cmd("wl-paste --type image --watch cliphist -max-items 50 store")

    -- 4. Startup Apps
    hl.exec_cmd("kitty")
end)
