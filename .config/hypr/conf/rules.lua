---@module 'hl'

-- ==============================================
-- LAYER RULES (Selective Blur + Matte Slate Surfaces)
-- Keep blur only on lightweight, short-lived or cached surfaces (Kitty, Rofi, Hyprlock).
-- Disable compositor blur on persistent/animated/fullscreen layers to sustain 144Hz on i915.
-- ==============================================

-- 1. Zero-blur Matte Layers (Persistent Bar, Popups, OSD, Control Center, Fullscreen Overlays)
local matte_layers = {
    { name = "waybar",                     ns = "waybar" },
    { name = "logout_dialog",              ns = "logout_dialog",              animation = "fade" },
    { name = "wlogout",                    ns = "wlogout",                    animation = "fade" },
    { name = "swaync_control_center",      ns = "swaync-control-center",      animation = "slide right" },
    { name = "swaync_notification_window", ns = "swaync-notification-window" },
    { name = "notifications",              ns = "notifications" },
    { name = "wallpaper_picker",           ns = "wallpaper-picker",           animation = "fade" },
    { name = "qs_mediaosd",                ns = "mediaosd",                   animation = "fade" },
    { name = "qs_mediaosd_settings",       ns = "mediaosd-settings",          animation = "fade" },
    { name = "qs_powermenu",               ns = "powermenu",                  animation = "fade" },
    { name = "qs_powermenu_settings",      ns = "powermenu-settings",         animation = "fade" },
    { name = "qs_calendar",                ns = "calendar",                   animation = "fade" },
    { name = "qs_clipboard",               ns = "clipboard",                  animation = "fade" },
}
for _, layer in ipairs(matte_layers) do
    local rule = {
        name = layer.name,
        match = { namespace = layer.ns },
        blur = false,
    }
    if layer.animation then
        rule.animation = layer.animation
    end
    hl.layer_rule(rule)
end

-- 2. Lightweight Blurred Launcher Overlay
hl.layer_rule({
    name = "rofi",
    match = { namespace = "rofi" },
    blur = true,
    ignore_alpha = 0.2,
    animation = "popin 88%",
})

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

-- 5. Dolphin: soft glass (matches kitty/rofi). Remove this block to go back to solid.
hl.window_rule({
    name = "dolphin-glass",
    match = { class = "^(org\\.kde\\.dolphin)$" },
    opacity = "0.88 0.84",
})
