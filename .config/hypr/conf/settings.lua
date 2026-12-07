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
            size = 6,
            passes = 3,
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

-- Custom bezier curves (`border` uses Hyprland's built-in `default` curve)
hl.curve("linear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
hl.curve("md3_decel", { type = "bezier", points = { { 0.05, 0.7 }, { 0.1, 1 } } })
hl.curve("menu_decel", { type = "bezier", points = { { 0.1, 1 }, { 0, 1 } } })
-- Smooth ease-out exit curve so layers fade & shrink immediately without stalling then snapping
hl.curve("menu_accel", { type = "bezier", points = { { 0.22, 1 }, { 0.36, 1 } } })
-- Spatial overshoot springs for organic "liquid / droplet" settle on entry & workspace transitions
hl.curve("spatial_spring", { type = "bezier", points = { { 0.34, 1.38 }, { 0.24, 1.0 } } })
hl.curve("fluid_pop", { type = "bezier", points = { { 0.22, 1.24 }, { 0.36, 1.0 } } })

hl.animation({ leaf = "windows", enabled = true, speed = 3.8, bezier = "spatial_spring", style = "popin 82%" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 3.6, bezier = "spatial_spring", style = "popin 82%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2.4, bezier = "menu_accel", style = "popin 78%" })
hl.animation({ leaf = "border", enabled = true, speed = 10, bezier = "default" })
hl.animation({ leaf = "borderangle", enabled = false, speed = 100, bezier = "linear" })
hl.animation({ leaf = "fade", enabled = true, speed = 3, bezier = "md3_decel" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 2.8, bezier = "fluid_pop", style = "slide" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 2.0, bezier = "menu_accel" })
hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 2.2, bezier = "menu_decel" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.8, bezier = "menu_accel" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 4.8, bezier = "spatial_spring", style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 3.6, bezier = "spatial_spring", style = "slidevert" })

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
