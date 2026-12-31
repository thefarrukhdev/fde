---@module 'hl'

local mainMod = "SUPER"

-- ==============================================
-- AI-NATIVE PRO SHORTCUTS
-- All bindings are DRY and direct (no wrapper scripts where unnecessary)
-- ==============================================

-- 1. Essential Apps (Toggles included)
hl.bind(mainMod .. " + W", hl.dsp.exec_cmd("~/.config/hypr/scripts/wallpaper_picker.sh"))
hl.bind(mainMod .. "+SHIFT+W", hl.dsp.exec_cmd("waypaper --random"))
hl.bind(mainMod .. "+ALT+W", hl.dsp.exec_cmd("pkill -x waypaper || waypaper"))
hl.bind(mainMod .. " + RETURN", hl.dsp.exec_cmd("kitty"))
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd("google-chrome-stable"))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd("env QT_QPA_PLATFORMTHEME=kde QT_PLUGIN_PATH=$HOME/.local/lib/qt6/plugins dolphin"))
hl.bind(mainMod .. "+SHIFT+E", hl.dsp.exec_cmd("code"))

-- Launcher Toggle (Press once to open, press again to close)
hl.bind(mainMod .. " + SPACE", hl.dsp.exec_cmd("pkill -x rofi || rofi -show drun"))

-- Clipboard Manager Toggle (Uses rofi to display history; Alt+Delete removes entry)
hl.bind(mainMod .. " + V", hl.dsp.exec_cmd("~/.config/hypr/scripts/clipboard_manager.sh"))

-- Color Picker (Copies hex code to clipboard instantly)
hl.bind(mainMod .. " + C", hl.dsp.exec_cmd("hyprpicker -a"))

-- Notification Center & Night Light Toggles
hl.bind(mainMod .. " + N", hl.dsp.exec_cmd("swaync-client -t -sw"))
hl.bind(mainMod .. "+SHIFT+N", hl.dsp.exec_cmd("~/.config/hypr/scripts/nightlight.sh"))

-- Waybar Weather Toggles (~/.config/quickshell/WaybarWeather.qml); A follows the weather outside
hl.bind(mainMod .. "+ALT+N", hl.dsp.exec_cmd("qs ipc call weather snow"))
hl.bind(mainMod .. "+ALT+R", hl.dsp.exec_cmd("qs ipc call weather rain"))
hl.bind(mainMod .. "+ALT+Y", hl.dsp.exec_cmd("qs ipc call weather stars"))
hl.bind(mainMod .. "+ALT+U", hl.dsp.exec_cmd("qs ipc call weather aurora"))
hl.bind(mainMod .. "+ALT+A", hl.dsp.exec_cmd("qs ipc call weather auto"))

-- 2. Window Management (Close, Fullscreen, Float, Pin, Focus, Move, Swap, Resize)
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. "+SHIFT+Q", hl.dsp.window.kill())
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
hl.bind(mainMod .. " + M", hl.dsp.window.fullscreen({ mode = "maximized" }))
hl.bind(mainMod .. " + T", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + P", hl.dsp.window.pin())
hl.bind(mainMod .. "+SHIFT+C", hl.dsp.window.center())
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + K", hl.dsp.layout("swapsplit"))

-- Arrow Keys for Focus
hl.bind(mainMod .. " + left", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down", hl.dsp.focus({ direction = "down" }))

-- Window Moving (SHIFT + Arrows)
hl.bind(mainMod .. "+SHIFT+left", hl.dsp.window.move({ direction = "left" }))
hl.bind(mainMod .. "+SHIFT+right", hl.dsp.window.move({ direction = "right" }))
hl.bind(mainMod .. "+SHIFT+up", hl.dsp.window.move({ direction = "up" }))
hl.bind(mainMod .. "+SHIFT+down", hl.dsp.window.move({ direction = "down" }))

-- Window Swapping (ALT + Arrows)
hl.bind(mainMod .. "+ALT+left", hl.dsp.window.swap({ direction = "left" }))
hl.bind(mainMod .. "+ALT+right", hl.dsp.window.swap({ direction = "right" }))
hl.bind(mainMod .. "+ALT+up", hl.dsp.window.swap({ direction = "up" }))
hl.bind(mainMod .. "+ALT+down", hl.dsp.window.swap({ direction = "down" }))

-- Window Resizing (CTRL + Arrows, holding repeats smoothly)
hl.bind(mainMod .. "+CTRL+right", hl.dsp.window.resize({ x = 20, y = 0, relative = true }), { repeating = true })
hl.bind(mainMod .. "+CTRL+left", hl.dsp.window.resize({ x = -20, y = 0, relative = true }), { repeating = true })
hl.bind(mainMod .. "+CTRL+down", hl.dsp.window.resize({ x = 0, y = 20, relative = true }), { repeating = true })
hl.bind(mainMod .. "+CTRL+up", hl.dsp.window.resize({ x = 0, y = -20, relative = true }), { repeating = true })

-- 3. System & UI Controls
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd("~/.config/hypr/scripts/show_desktop.sh"))
hl.bind(mainMod .. "+CTRL+R", hl.dsp.exec_cmd("hyprctl reload"))
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("~/.config/hypr/scripts/lock.sh"))
hl.bind(mainMod .. "+SHIFT+L", hl.dsp.exec_cmd("~/.config/hypr/scripts/lock.sh --wipe"))
hl.bind(mainMod .. "+SHIFT+B", hl.dsp.exec_cmd("systemctl --user restart waybar"))
hl.bind(mainMod .. "+ALT+B", hl.dsp.exec_cmd("pkill -SIGUSR1 -x waybar"))
hl.bind(mainMod .. "+ALT+M", hl.dsp.exec_cmd("~/.config/hypr/scripts/bar_mode.sh toggle"))
hl.bind(mainMod .. "+ALT+T", hl.dsp.exec_cmd("~/.config/hypr/scripts/theme.sh toggle"))
hl.bind(mainMod .. " + ESCAPE", hl.dsp.exec_cmd("qs ipc call powermenu toggle || pkill -x wlogout || wlogout"))
hl.bind(mainMod .. "+ALT+ESCAPE", hl.dsp.exec_cmd("pkill -x wlogout || wlogout"))
if _G.hyprexpo_loaded and pcall(function() return hl.plugin.hyprexpo.expo end) then
    hl.bind(mainMod .. " + GRAVE", function()
        hl.plugin.hyprexpo.expo("toggle")
    end)
end

-- Screenshots, OCR & Screen Recording
hl.bind("PRINT", hl.dsp.exec_cmd("~/.config/hypr/scripts/screenshot.sh"))
hl.bind(mainMod .. " + PRINT", hl.dsp.exec_cmd("bash -c 'set -o pipefail; grim - | wl-copy && notify-send \"📸 Screenshot\" \"Butun ekran xotiraga olindi!\" -t 3000'"))
hl.bind(mainMod .. "+ALT+S", hl.dsp.exec_cmd("bash -c 'set -o pipefail; geom=$(slurp) || exit 0; grim -g \"$geom\" - | wl-copy && notify-send \"✂️ Screenshot\" \"Qirqib olingan joy xotiraga olindi!\" -t 3000'"))
hl.bind(mainMod .. "+SHIFT+S", hl.dsp.exec_cmd("~/.config/hypr/scripts/screenshot.sh"))
hl.bind(mainMod .. "+SHIFT+O", hl.dsp.exec_cmd("~/.config/hypr/scripts/ocr.sh"))
hl.bind(mainMod .. "+SHIFT+R", hl.dsp.exec_cmd("~/.config/hypr/scripts/record.sh"))

-- 4. Workspaces
for i = 1, 9 do
    hl.bind(mainMod .. " + " .. tostring(i), hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. tostring(i), hl.dsp.window.move({ workspace = i }))
end
hl.bind(mainMod .. " + 0", hl.dsp.focus({ workspace = 10 }))
hl.bind(mainMod .. " + SHIFT + 0", hl.dsp.window.move({ workspace = 10 }))

-- Quick Workspace Cycle & Visual Window Switcher
hl.bind(mainMod .. " + TAB", hl.dsp.focus({ workspace = "previous" }))
hl.bind(mainMod .. "+SHIFT+TAB", hl.dsp.exec_cmd("pkill -x rofi || rofi -show window"))

-- Special Workspace (Scratchpad for quick notes/terminals)
hl.bind(mainMod .. " + S", hl.dsp.workspace.toggle_special("scratchpad"))
hl.bind(mainMod .. "+SHIFT+M", hl.dsp.window.move({ workspace = "special:scratchpad" }))

-- 5. Mouse Interaction
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- 6. Hardware / Multimedia Keys (Works even when screen is locked!)
local NOTIFY = os.getenv("HOME") .. "/.config/hypr/scripts/notify"

hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd(NOTIFY .. "/volume.sh up"),       { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd(NOTIFY .. "/volume.sh down"),     { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd(NOTIFY .. "/volume.sh mute"),     { locked = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd(NOTIFY .. "/volume.sh mic-mute"), { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd(NOTIFY .. "/brightness.sh up"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(NOTIFY .. "/brightness.sh down"), { locked = true, repeating = true })
hl.bind("XF86KbdBrightnessUp",   hl.dsp.exec_cmd("asusctl leds next"),             { locked = true })
hl.bind("XF86KbdBrightnessDown", hl.dsp.exec_cmd("asusctl leds prev"),             { locked = true })
hl.bind("XF86Launch4",           hl.dsp.exec_cmd("~/.config/hypr/scripts/power_profile.sh next"))

-- Fallback Brightness Shortcuts (SUPER + F7 / F8)
hl.bind(mainMod .. " + F7", hl.dsp.exec_cmd(NOTIFY .. "/brightness.sh down"), { locked = true, repeating = true })
hl.bind(mainMod .. " + F8", hl.dsp.exec_cmd(NOTIFY .. "/brightness.sh up"),   { locked = true, repeating = true })
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })

-- Alt-Tab (Cycle Windows)
hl.bind("ALT + Tab", hl.dsp.window.cycle_next())
hl.bind("ALT + SHIFT + Tab", hl.dsp.window.cycle_next({ next = false }))

-- Touchpad map while Super is held (~/.config/quickshell/TouchpadMap.qml)
hl.bind("SUPER_L", hl.dsp.global("quickshell:touchpadPanel"), { non_consuming = true })

-- ...but not when Super turns out to be part of a shortcut (Super + another key)
local superAlone = false
hl.on("input.keyboard.key", function(keycode, _, state)
    if state ~= 1 then return end
    if keycode == 133 then -- Super_L
        superAlone = true
    elseif superAlone then
        superAlone = false
        hl.dispatch(hl.dsp.global("quickshell:touchpadPanelCancel"))
    end
end)
