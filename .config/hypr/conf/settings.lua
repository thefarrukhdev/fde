---@module 'hl'

-- ==============================================================================
-- PRO ARCHITECTURE: General & Aesthetics
-- Highly optimized settings and animation curves.
-- ==============================================================================

hl.config({
    general = {
        gaps_in = 5,
        gaps_out = 9,
        border_size = 2,
        resize_on_border = true,
        allow_tearing = false,
        layout = "dwindle",
        snap = {
            enabled = true,
        },
        col = {
            active_border = { colors = { primary, on_primary }, angle = 45 },
            inactive_border = outline_variant,
        },
    },
})

hl.config({
    decoration = {
        rounding = 14,
        rounding_power = 3.5,
        active_opacity = 1.0,
        inactive_opacity = 1.0,
        fullscreen_opacity = 1.0,
        dim_inactive = true,
        dim_strength = 0.12,
        shadow = {
            enabled = true,
            range = 22,
            render_power = 3,
            color = "rgba(00000066)",
        },
        blur = {
            enabled = true,
            size = 5,
            passes = 2,
            new_optimizations = true,
            ignore_opacity = true,
            xray = false,
            popups = true,
            popups_ignorealpha = 0.2,
            noise = 0.015,
            contrast = 0.92,
            brightness = 0.85,
            vibrancy = 0.18,
            vibrancy_darkness = 0.15,
        },
    },
})

-- ==============================================================================
-- ANIMATIONS (Pruned and Optimized)
-- ==============================================================================

hl.config({
    animations = {
        enabled = true,
    },
})

-- Entrances and movement follow Google Stitch (Material 3 Expressive motion): position and
-- size overshoot slightly, opacity never does. `speed` is in units of 100 ms.
-- (`border` uses Hyprland's built-in `default` curve)
hl.curve("linear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
hl.curve("m3_spatial", { type = "bezier", points = { { 0.38, 1.21 }, { 0.22, 1.0 } } })
hl.curve("m3_effects", { type = "bezier", points = { { 0.34, 0.8 }, { 0.34, 1.0 } } })
-- Exits stay ease-out so layers fade and shrink at once instead of stalling and then snapping
hl.curve("menu_accel", { type = "bezier", points = { { 0.22, 1 }, { 0.36, 1 } } })

hl.animation({ leaf = "windows", enabled = true, speed = 5.0, bezier = "m3_spatial", style = "popin 88%" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 5.0, bezier = "m3_spatial", style = "popin 85%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2.0, bezier = "menu_accel", style = "popin 88%" })
hl.animation({ leaf = "border", enabled = true, speed = 10, bezier = "default" })
hl.animation({ leaf = "borderangle", enabled = false, speed = 100, bezier = "linear" })
hl.animation({ leaf = "fade", enabled = true, speed = 2.0, bezier = "m3_effects" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 3.5, bezier = "m3_spatial", style = "slide" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 1.8, bezier = "menu_accel" })
hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 2.0, bezier = "m3_effects" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.6, bezier = "menu_accel" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 5.0, bezier = "m3_spatial", style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 4.5, bezier = "m3_spatial", style = "slidevert" })

-- ==============================================================================
-- MISC & BEHAVIOR
-- ==============================================================================

hl.config({
    dwindle = {
        preserve_split = true,
    },
    binds = {
        workspace_back_and_forth = false,
        allow_workspace_cycles = true,
        hide_special_on_workspace_change = true,
        pass_mouse_when_bound = false,
    },
    misc = {
        disable_hyprland_logo = true,
        force_default_wallpaper = 0,
        disable_splash_rendering = true,
        initial_workspace_tracking = 1,
        on_focus_under_fullscreen = 1,
        allow_session_lock_restore = true,
        mouse_move_enables_dpms = true,
        key_press_enables_dpms = true,
        vrr = 2,
    },
    render = {
        direct_scanout = 2,
    },
    cursor = {
        -- Hardware cursors work cleanly on Intel i915 iGPU; only disable on NVIDIA dGPU glitches
        no_hardware_cursors = false,
        hide_on_key_press = true,
    },
    ecosystem = {
        no_donation_nag = true,
        no_update_news = true,
    },
})
