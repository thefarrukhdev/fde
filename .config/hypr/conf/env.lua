---@module 'hl'

-- ==============================================================================
-- PRO ARCHITECTURE: Environment Variables
-- Stripped down to the bare essentials for Wayland + NVIDIA.
-- Redundant XDG vars and legacy OpenGL/Vulkan fallbacks have been eliminated.
-- ==============================================================================

-- Core NVIDIA Hardware Acceleration (DISABLED for Battery/Cooling)
-- WARNING: Enabling these forces all apps to use the dedicated GPU, causing 
-- 20W+ idle power draw and loud fans (4700 RPM).
-- hl.env("LIBVA_DRIVER_NAME", "nvidia")
-- hl.env("GBM_BACKEND", "nvidia-drm")
-- hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")

-- Wayland Toolkit Enforcers (3rd arg `true` propagates to systemd/D-Bus activation env)
-- Ensure ~/.local/bin stays in PATH before Hyprland imports PATH into systemd --user
local home = os.getenv("HOME")
local cur_path = os.getenv("PATH") or "/usr/local/bin:/usr/bin"
if home and not ((":" .. cur_path .. ":"):find(":" .. home .. "/.local/bin:", 1, true)) then
    hl.env("PATH", home .. "/.local/bin:" .. cur_path, true)
end

hl.env("GDK_BACKEND", "wayland,x11", true)
hl.env("QT_QPA_PLATFORM", "wayland;xcb", true)
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1", true)
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1", true)
-- Both qt5ct and qt6ct plugins recognize "qt6ct"
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct", true)

-- Cursor theme/size (do NOT force HYPRCURSOR_THEME; Bibata-Modern-Ice is XCursor-only without a hyprcursor manifest)
hl.env("XCURSOR_THEME", "Bibata-Modern-Ice", true)
hl.env("XCURSOR_SIZE", "24", true)
hl.env("HYPRCURSOR_SIZE", "24", true)

-- Electron / Chromium / Mozilla Native Wayland Support
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto", true)
hl.env("MOZ_ENABLE_WAYLAND", "1", true)
hl.env("EDITOR", "nvim", true)
hl.env("VISUAL", "code --wait", true)

-- Single-GPU Setup (Intel iGPU ONLY for 0W dGPU sleep)
-- dGPU is used strictly on-demand via prime-run for gaming.
local function file_exists(path)
    local f = io.open(path, "r")
    if f then
        f:close()
        return true
    end
    return false
end

local igpu = "/dev/dri/intel-igpu"
local aq_devices = ""

local function read_trimmed(path)
    local f = io.open(path, "r")
    if not f then return nil end
    local val = f:read("*l")
    f:close()
    return val and val:match("^%s*(.-)%s*$") or nil
end

if file_exists(igpu) then
    aq_devices = igpu
else
    -- Fallback: scan DRM cards dynamically for Intel vendor (0x8086) or internal eDP-1 panel
    for i = 0, 7 do
        local card = "/dev/dri/card" .. i
        if file_exists(card) then
            local vendor = read_trimmed("/sys/class/drm/card" .. i .. "/device/vendor")
            if vendor == "0x8086" or file_exists("/sys/class/drm/card" .. i .. "-eDP-1/status") then
                aq_devices = card
                break
            end
        end
    end
end

if aq_devices ~= "" then
    -- Keep AQ_DRM_DEVICES local to Hyprland/Aquamarine without polluting global D-Bus env
    hl.env("AQ_DRM_DEVICES", aq_devices)
end
