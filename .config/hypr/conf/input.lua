---@module 'hl'

-- ==============================================================================
-- Keyboard layouts, mouse/touchpad settings, and precision gestures
-- ==============================================================================

hl.config({
    input = {
        kb_layout = "us,ru,uz",
        kb_options = "grp:alt_shift_toggle",
        numlock_by_default = true,
        follow_mouse = 1,
        sensitivity = 0,
        touchpad = {
            natural_scroll = true,
            tap_to_click = true,
            drag_lock = true,
            clickfinger_behavior = true,
            scroll_factor = 0.8,
        },
    },
})

-- ==============================================================================
-- WINDOWS-STYLE PRECISION TOUCHPAD GESTURES
-- ==============================================================================

-- 1. Horizontal Swipe (3 & 4 fingers) -> Switch Workspaces (Virtual Desktops)
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.gesture({ fingers = 4, direction = "horizontal", action = "workspace" })

-- 2. Swipe UP (3 fingers) -> Task View / Special Workspace (Overview)
hl.gesture({ fingers = 3, direction = "up", action = "special" })

-- 3. Swipe DOWN (3 fingers) -> Show Desktop (Minimize/Toggle All Windows)
hl.gesture({
    fingers = 3,
    direction = "down",
    action = {
        finish = function()
            hl.dispatch(hl.dsp.exec_cmd("~/.config/hypr/scripts/show_desktop.sh"))
        end,
    },
})

-- 4. Swipe UP (4 fingers) -> App Launcher / Rofi
hl.gesture({
    fingers = 4,
    direction = "up",
    action = {
        finish = function()
            hl.dispatch(hl.dsp.exec_cmd("pkill -x rofi || rofi -show drun"))
        end,
    },
})

-- 5. Swipe DOWN (4 fingers) -> Notification Center (SwayNC)
hl.gesture({
    fingers = 4,
    direction = "down",
    action = {
        finish = function()
            hl.dispatch(hl.dsp.exec_cmd("swaync-client -t -sw"))
        end,
    },
})


