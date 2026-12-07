---@module 'hl'

-- ==============================================
-- LAYER RULES (Frosted Glass & Animations)
-- ==============================================

-- 1. Status Bar & Panels
hl.layer_rule({
    name = "waybar",
    match = { namespace = "waybar" },
    blur = true,
    ignore_alpha = 0.1,
})

-- 2. Power & Session Menus
hl.layer_rule({
    name = "logout_dialog",
    match = { namespace = "logout_dialog" },
    blur = true,
    ignore_alpha = 0.1,
    animation = "fade",
})
hl.layer_rule({
    name = "wlogout",
    match = { namespace = "wlogout" },
    blur = true,
    ignore_alpha = 0.1,
    animation = "fade",
})

-- 3. Notification Center & Popups (SwayNC)
hl.layer_rule({
    name = "swaync_control_center",
    match = { namespace = "swaync-control-center" },
    blur = true,
    ignore_alpha = 0.2,
    animation = "slide right",
})
hl.layer_rule({
    name = "swaync_notification_window",
    match = { namespace = "swaync-notification-window" },
    blur = true,
    ignore_alpha = 0.2,
})
hl.layer_rule({
    name = "notifications",
    match = { namespace = "notifications" },
    blur = true,
    ignore_alpha = 0.2,
})

-- 4. App Launchers & Pickers (Rofi)
hl.layer_rule({
    name = "rofi",
    match = { namespace = "rofi" },
    blur = true,
    ignore_alpha = 0.2,
    animation = "popin 88%",
})
hl.layer_rule({
    name = "wallpaper_picker",
    match = { namespace = "wallpaper-picker" },
    blur = true,
    ignore_alpha = 0.2,
    animation = "fade",
})

-- 5. Quickshell OSD, Power Menu & Calendar Popups (keep native QML translucent Theme.bg
--    without fullscreen compositor blur so 144Hz Jelly springs never stall i915)
local qs_layers = {
    { name = "qs_mediaosd",           ns = "mediaosd" },
    { name = "qs_mediaosd_settings",  ns = "mediaosd-settings" },
    { name = "qs_powermenu",          ns = "powermenu" },
    { name = "qs_powermenu_settings", ns = "powermenu-settings" },
    { name = "qs_calendar",           ns = "calendar" },
}
for _, layer in ipairs(qs_layers) do
    hl.layer_rule({
        name = layer.name,
        match = { namespace = layer.ns },
        animation = "fade",
    })
end

-- ==============================================
-- WINDOW RULES (UI/UX Workflows)
-- ==============================================

-- 0. Hyprland 0.57.0 Stability Baselines
hl.window_rule({
    name = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})
hl.window_rule({
    name = "fix-xwayland-drags",
    match = {
        class = "^$",
        title = "^$",
        xwayland = true,
        float = true,
        fullscreen = false,
        pin = false,
    },
    no_focus = true,
})

-- 1. Modals & File Pickers (GTK / Portal / Nautilus)
hl.window_rule({
    name = "file-dialogs-title",
    match = { title = "^(Open|Open File|Open Files|Open Folder|Save|Save As|Save File|Select File|Select Folder|File Upload|Choose Files|Enter name of file).*$" },
    float = true,
    center = true,
    size = "960 640",
})
hl.window_rule({
    name = "portal-filechooser",
    match = { class = "^(xdg-desktop-portal-gtk)$" },
    float = true,
    center = true,
    size = "960 640",
})

-- 2. System Utilities
local utils = {
    "^(pavucontrol|org\\.pulseaudio\\.pavucontrol)$",
    "blueman-manager",
    "nm-connection-editor",
    "nwg-look",
    "nwg-displays",
    "polkit-gnome-authentication-agent-1",
    "hyprsysteminfo",
    "^(gnome-system-monitor|org\\.gnome\\.SystemMonitor)$",
    "^(gnome-calendar|org\\.gnome\\.Calendar)$",
}
for _, cls in ipairs(utils) do
    hl.window_rule({
        match = { class = cls },
        float = true,
        center = true,
        size = "820 620",
    })
end

hl.window_rule({
    name = "floating-btop",
    match = { class = "^(floating-btop)$" },
    float = true,
    center = true,
    size = "1120 720",
})

-- 3. Picture-in-Picture (PiP)
hl.window_rule({
    name = "picture-in-picture",
    match = { title = "^([Pp]icture[-\\s]?[Ii]n[-\\s]?[Pp]icture)(.*)$" },
    float = true,
    pin = true,
    keep_aspect_ratio = true,
    no_initial_focus = true,
    size = "480 270",
    move = "monitor_w-496 monitor_h-286",
})

-- 4. Waypaper
hl.window_rule({
    match = { class = "waypaper" },
    float = true,
    center = true,
})
