---@module 'hl'

local mainMod = "SUPER"

-- ==============================================
-- AI-NATIVE PRO SHORTCUTS
-- All bindings are DRY and direct (no wrapper scripts where unnecessary)
-- ==============================================

-- 1. Essential Apps (Toggles included)
hl.bind(mainMod .. " + W", hl.dsp.exec_cmd("~/.config/hypr/scripts/wallpaper_picker.sh"), { description = "Ko'rinish: Wallpaper tanlash" })
hl.bind(mainMod .. "+SHIFT+W", hl.dsp.exec_cmd("waypaper --random"), { description = "Ko'rinish: Tasodifiy wallpaper" })
hl.bind(mainMod .. "+ALT+W", hl.dsp.exec_cmd("pkill -x waypaper || waypaper"), { description = "Ko'rinish: Waypaper oynasi" })
hl.bind(mainMod .. " + RETURN", hl.dsp.exec_cmd("kitty"), { description = "Ilovalar: Terminal (Kitty)" })
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd("google-chrome-stable"), { description = "Ilovalar: Brauzer (Chrome)" })
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd("env QT_QPA_PLATFORMTHEME=kde QT_PLUGIN_PATH=$HOME/.local/lib/qt6/plugins dolphin"), { description = "Ilovalar: Fayl menejeri (Dolphin)" })
hl.bind(mainMod .. "+SHIFT+E", hl.dsp.exec_cmd("code"), { description = "Ilovalar: VS Code" })

-- Launcher Toggle (Press once to open, press again to close)
hl.bind(mainMod .. " + SPACE", hl.dsp.exec_cmd("pkill -x rofi || rofi -show drun"), { description = "Ilovalar: Dastur qidirish (Rofi)" })

-- Clipboard Manager Toggle (Uses rofi to display history; Alt+Delete removes entry)
hl.bind(mainMod .. " + V", hl.dsp.exec_cmd("~/.config/hypr/scripts/clipboard_manager.sh"), { description = "Vositalar: Clipboard tarixi" })

-- Color Picker (Copies hex code to clipboard instantly)
hl.bind(mainMod .. " + C", hl.dsp.exec_cmd("hyprpicker -a"), { description = "Vositalar: Rang tanlagich" })

-- Notification Center & Night Light Toggles
hl.bind(mainMod .. " + N", hl.dsp.exec_cmd("swaync-client -t -sw"), { description = "Tizim: Bildirishnomalar markazi" })
hl.bind(mainMod .. "+SHIFT+N", hl.dsp.exec_cmd("~/.config/hypr/scripts/nightlight.sh"), { description = "Ko'rinish: Tungi yorug'lik" })

-- Waybar Weather Toggles (~/.config/quickshell/WaybarWeather.qml); A follows the weather outside
hl.bind(mainMod .. "+ALT+N", hl.dsp.exec_cmd("qs ipc call weather snow"), { description = "Ob-havo: Qor" })
hl.bind(mainMod .. "+ALT+R", hl.dsp.exec_cmd("qs ipc call weather rain"), { description = "Ob-havo: Yomg'ir va chaqmoq" })
hl.bind(mainMod .. "+ALT+Y", hl.dsp.exec_cmd("qs ipc call weather stars"), { description = "Ob-havo: Yulduzli tun" })
hl.bind(mainMod .. "+ALT+U", hl.dsp.exec_cmd("qs ipc call weather aurora"), { description = "Ob-havo: Aurora" })
hl.bind(mainMod .. "+ALT+A", hl.dsp.exec_cmd("qs ipc call weather auto"), { description = "Ob-havo: Avto (tashqaridagidek)" })

-- Help panel: every bind carries a "Category: text" description, which the panel lists
hl.bind(mainMod .. " + slash", hl.dsp.exec_cmd("qs ipc call shortcuts toggle"), { description = "Tizim: Yordam oynasi (shu ro'yxat)" })

-- 2. Window Management (Close, Fullscreen, Float, Pin, Focus, Move, Swap, Resize)
hl.bind(mainMod .. " + Q", hl.dsp.window.close(), { description = "Oynalar: Yopish" })
hl.bind(mainMod .. "+SHIFT+Q", hl.dsp.window.kill(), { description = "Oynalar: Majburan yopish" })
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }), { description = "Oynalar: To'liq ekran" })
hl.bind(mainMod .. " + M", hl.dsp.window.fullscreen({ mode = "maximized" }), { description = "Oynalar: Kattalashtirish" })
hl.bind(mainMod .. " + T", hl.dsp.window.float({ action = "toggle" }), { description = "Oynalar: Suzuvchi yoki plitka" })
hl.bind(mainMod .. " + P", hl.dsp.window.pin(), { description = "Oynalar: Barcha ish stollarida qoldirish (pin)" })
hl.bind(mainMod .. "+SHIFT+C", hl.dsp.window.center(), { description = "Oynalar: Markazga qo'yish" })
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"), { description = "Oynalar: Bo'linish yo'nalishi" })
hl.bind(mainMod .. " + K", hl.dsp.layout("swapsplit"), { description = "Oynalar: Bo'linish joylarini almashtirish" })

-- Arrow Keys for Focus
hl.bind(mainMod .. " + left", hl.dsp.focus({ direction = "left" }), { description = "Oynalar: Fokusni o'tkazish" })
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }), { description = "Oynalar: Fokusni o'tkazish" })
hl.bind(mainMod .. " + up", hl.dsp.focus({ direction = "up" }), { description = "Oynalar: Fokusni o'tkazish" })
hl.bind(mainMod .. " + down", hl.dsp.focus({ direction = "down" }), { description = "Oynalar: Fokusni o'tkazish" })

-- Window Moving (SHIFT + Arrows)
hl.bind(mainMod .. "+SHIFT+left", hl.dsp.window.move({ direction = "left" }), { description = "Oynalar: Ko'chirish" })
hl.bind(mainMod .. "+SHIFT+right", hl.dsp.window.move({ direction = "right" }), { description = "Oynalar: Ko'chirish" })
hl.bind(mainMod .. "+SHIFT+up", hl.dsp.window.move({ direction = "up" }), { description = "Oynalar: Ko'chirish" })
hl.bind(mainMod .. "+SHIFT+down", hl.dsp.window.move({ direction = "down" }), { description = "Oynalar: Ko'chirish" })

-- Window Swapping (ALT + Arrows)
hl.bind(mainMod .. "+ALT+left", hl.dsp.window.swap({ direction = "left" }), { description = "Oynalar: O'rin almashtirish" })
hl.bind(mainMod .. "+ALT+right", hl.dsp.window.swap({ direction = "right" }), { description = "Oynalar: O'rin almashtirish" })
hl.bind(mainMod .. "+ALT+up", hl.dsp.window.swap({ direction = "up" }), { description = "Oynalar: O'rin almashtirish" })
hl.bind(mainMod .. "+ALT+down", hl.dsp.window.swap({ direction = "down" }), { description = "Oynalar: O'rin almashtirish" })

-- Window Resizing (CTRL + Arrows, holding repeats smoothly)
hl.bind(mainMod .. "+CTRL+right", hl.dsp.window.resize({ x = 20, y = 0, relative = true }), { repeating = true, description = "Oynalar: O'lchamini o'zgartirish" })
hl.bind(mainMod .. "+CTRL+left", hl.dsp.window.resize({ x = -20, y = 0, relative = true }), { repeating = true, description = "Oynalar: O'lchamini o'zgartirish" })
hl.bind(mainMod .. "+CTRL+down", hl.dsp.window.resize({ x = 0, y = 20, relative = true }), { repeating = true, description = "Oynalar: O'lchamini o'zgartirish" })
hl.bind(mainMod .. "+CTRL+up", hl.dsp.window.resize({ x = 0, y = -20, relative = true }), { repeating = true, description = "Oynalar: O'lchamini o'zgartirish" })

-- 3. System & UI Controls
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd("~/.config/hypr/scripts/show_desktop.sh"), { description = "Oynalar: Ish stolini ko'rsatish" })
hl.bind(mainMod .. "+CTRL+R", hl.dsp.exec_cmd("hyprctl reload"), { description = "Tizim: Hyprland sozlamalarini qayta yuklash" })
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("~/.config/hypr/scripts/lock.sh"), { description = "Tizim: Ekranni qulflash" })
hl.bind(mainMod .. "+SHIFT+L", hl.dsp.exec_cmd("~/.config/hypr/scripts/lock.sh --wipe"), { description = "Tizim: Qulflash va clipboard'ni tozalash" })
hl.bind(mainMod .. "+SHIFT+B", hl.dsp.exec_cmd("systemctl --user restart waybar"), { description = "Tizim: Waybar'ni qayta ishga tushirish" })
hl.bind(mainMod .. "+ALT+B", hl.dsp.exec_cmd("pkill -SIGUSR1 -x waybar"), { description = "Tizim: Waybar'ni yashirish yoki ko'rsatish" })
hl.bind(mainMod .. "+ALT+M", hl.dsp.exec_cmd("~/.config/hypr/scripts/bar_mode.sh toggle"), { description = "Ko'rinish: Panel tepada yoki chapda" })
hl.bind(mainMod .. "+ALT+T", hl.dsp.exec_cmd("~/.config/hypr/scripts/theme.sh toggle"), { description = "Ko'rinish: Temani almashtirish" })
hl.bind(mainMod .. " + ESCAPE", hl.dsp.exec_cmd("qs ipc call powermenu toggle || pkill -x wlogout || wlogout"), { description = "Tizim: Quvvat menyusi" })
hl.bind(mainMod .. "+ALT+ESCAPE", hl.dsp.exec_cmd("pkill -x wlogout || wlogout"), { description = "Tizim: Zaxira chiqish menyusi" })
if _G.hyprexpo_loaded and pcall(function() return hl.plugin.hyprexpo.expo end) then
    hl.bind(mainMod .. " + GRAVE", function()
        hl.plugin.hyprexpo.expo("toggle")
    end, { description = "Oynalar: Barcha ish stollari (hyprexpo)" })
end

-- Screenshots, OCR & Screen Recording
hl.bind("PRINT", hl.dsp.exec_cmd("~/.config/hypr/scripts/screenshot.sh"), { description = "Skrinshot: Tanlangan joyni faylga saqlash" })
hl.bind(mainMod .. " + PRINT", hl.dsp.exec_cmd("bash -c 'set -o pipefail; grim - | wl-copy && notify-send \"📸 Screenshot\" \"Butun ekran xotiraga olindi!\" -t 3000'"), { description = "Skrinshot: Butun ekranni nusxalash" })
hl.bind(mainMod .. "+ALT+S", hl.dsp.exec_cmd("bash -c 'set -o pipefail; geom=$(slurp) || exit 0; grim -g \"$geom\" - | wl-copy && notify-send \"✂️ Screenshot\" \"Qirqib olingan joy xotiraga olindi!\" -t 3000'"), { description = "Skrinshot: Tanlangan joyni nusxalash" })
hl.bind(mainMod .. "+SHIFT+S", hl.dsp.exec_cmd("~/.config/hypr/scripts/screenshot.sh"), { description = "Skrinshot: Tanlangan joyni faylga saqlash" })
hl.bind(mainMod .. "+SHIFT+O", hl.dsp.exec_cmd("~/.config/hypr/scripts/ocr.sh"), { description = "Vositalar: Ekrandan matn o'qish (OCR)" })
hl.bind(mainMod .. "+SHIFT+R", hl.dsp.exec_cmd("~/.config/hypr/scripts/record.sh"), { description = "Vositalar: Ekranni yozib olish" })

-- 4. Workspaces
for i = 1, 9 do
    hl.bind(mainMod .. " + " .. tostring(i), hl.dsp.focus({ workspace = i }), { description = "Ish stollari: Raqamli ish stoliga o'tish" })
    hl.bind(mainMod .. " + SHIFT + " .. tostring(i), hl.dsp.window.move({ workspace = i }), { description = "Ish stollari: Oynani raqamli ish stoliga yuborish" })
end
hl.bind(mainMod .. " + 0", hl.dsp.focus({ workspace = 10 }), { description = "Ish stollari: Raqamli ish stoliga o'tish" })
hl.bind(mainMod .. " + SHIFT + 0", hl.dsp.window.move({ workspace = 10 }), { description = "Ish stollari: Oynani raqamli ish stoliga yuborish" })

-- Quick Workspace Cycle & Visual Window Switcher
hl.bind(mainMod .. " + TAB", hl.dsp.focus({ workspace = "previous" }), { description = "Ish stollari: Oldingisiga qaytish" })
hl.bind(mainMod .. "+SHIFT+TAB", hl.dsp.exec_cmd("pkill -x rofi || rofi -show window"), { description = "Oynalar: Ochiq oynalar ro'yxati" })

-- Special Workspace (Scratchpad for quick notes/terminals)
hl.bind(mainMod .. " + S", hl.dsp.workspace.toggle_special("scratchpad"), { description = "Ish stollari: Yashirin stol (scratchpad)" })
hl.bind(mainMod .. "+SHIFT+M", hl.dsp.window.move({ workspace = "special:scratchpad" }), { description = "Ish stollari: Oynani scratchpad'ga yuborish" })

-- 5. Mouse Interaction
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }), { description = "Ish stollari: G'ildirak bilan almashish" })
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }), { description = "Ish stollari: G'ildirak bilan almashish" })
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true, description = "Oynalar: Sichqoncha bilan surish" })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true, description = "Oynalar: Sichqoncha bilan o'lchash" })

-- 6. Hardware / Multimedia Keys (Works even when screen is locked!)
local NOTIFY = os.getenv("HOME") .. "/.config/hypr/scripts/notify"

hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd(NOTIFY .. "/volume.sh up"),       { locked = true, repeating = true, description = "Tugmalar: Ovozni balandlatish" })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd(NOTIFY .. "/volume.sh down"),     { locked = true, repeating = true, description = "Tugmalar: Ovozni pasaytirish" })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd(NOTIFY .. "/volume.sh mute"),     { locked = true, description = "Tugmalar: Ovozni o'chirish" })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd(NOTIFY .. "/volume.sh mic-mute"), { locked = true, description = "Tugmalar: Mikrofonni o'chirish" })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd(NOTIFY .. "/brightness.sh up"),   { locked = true, repeating = true, description = "Tugmalar: Yorqinlikni oshirish" })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(NOTIFY .. "/brightness.sh down"), { locked = true, repeating = true, description = "Tugmalar: Yorqinlikni kamaytirish" })
hl.bind("XF86KbdBrightnessUp",   hl.dsp.exec_cmd("asusctl leds next"),             { locked = true, description = "Tugmalar: Klaviatura chirog'i, keyingi" })
hl.bind("XF86KbdBrightnessDown", hl.dsp.exec_cmd("asusctl leds prev"),             { locked = true, description = "Tugmalar: Klaviatura chirog'i, oldingi" })
hl.bind("XF86Launch4",           hl.dsp.exec_cmd("~/.config/hypr/scripts/power_profile.sh next"), { description = "Tugmalar: Quvvat rejimini almashtirish" })

-- Fallback Brightness Shortcuts (SUPER + F7 / F8)
hl.bind(mainMod .. " + F7", hl.dsp.exec_cmd(NOTIFY .. "/brightness.sh down"), { locked = true, repeating = true, description = "Tugmalar: Yorqinlikni kamaytirish" })
hl.bind(mainMod .. " + F8", hl.dsp.exec_cmd(NOTIFY .. "/brightness.sh up"),   { locked = true, repeating = true, description = "Tugmalar: Yorqinlikni oshirish" })
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true, description = "Tugmalar: Keyingi trek" })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true, description = "Tugmalar: Musiqa play yoki pauza" })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true, description = "Tugmalar: Musiqa play yoki pauza" })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true, description = "Tugmalar: Oldingi trek" })

-- Alt-Tab (Cycle Windows)
hl.bind("ALT + Tab", hl.dsp.window.cycle_next(), { description = "Oynalar: Keyingi oyna" })
hl.bind("ALT + SHIFT + Tab", hl.dsp.window.cycle_next({ next = false }), { description = "Oynalar: Oldingi oyna" })

-- Touchpad map while Super is held (~/.config/quickshell/TouchpadMap.qml)
hl.bind("SUPER_L", hl.dsp.global("quickshell:touchpadPanel"), { non_consuming = true, description = "Vositalar: Touchpad xaritasi (Super ushlab turilganda)" })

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
