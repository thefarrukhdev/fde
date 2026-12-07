local home = os.getenv("HOME") or ""
local config_dir = home .. "/.config/hypr/"
package.path = package.path .. ";" .. config_dir .. "?.lua;" .. config_dir .. "conf/?.lua"

-- Load colors.lua inside an isolated sandbox table so `error = ...` never overwrites _G.error
local function load_colors_lua(filepath)
    local env = {}
    local chunk = loadfile(filepath, "t", env)
    if not chunk then return nil end
    if not pcall(chunk) then return nil end
    return env
end

-- Fallback: parse pywal colors safely into a local table (avoiding global namespace pollution)
local function load_pywal_colors(filepath)
    local colors = {}
    local f = io.open(filepath, "r")
    if not f then return colors end
    local content = f:read("*a")
    f:close()

    for key, hex in content:gmatch('"([^"]+)":%s*"#(%x+)"') do
        if #hex == 6 then
            colors[key] = "rgba(" .. hex .. "ff)"
        end
    end
    return colors
end

local theme_colors = load_colors_lua(config_dir .. "colors.lua")
local wal_colors = {}
if not theme_colors then
    wal_colors = load_pywal_colors(home .. "/.cache/wal/colors.json")
end

-- Explicitly define only necessary global variables used by settings.lua
_G.primary = (theme_colors and theme_colors.primary) or wal_colors.color10 or "rgba(adc6ffff)"
_G.on_primary = (theme_colors and theme_colors.on_primary) or wal_colors.color0 or "rgba(102f60ff)"
_G.outline_variant = (theme_colors and theme_colors.outline_variant) or "rgba(44474fff)"
_G.surface_container_lowest = (theme_colors and theme_colors.surface_container_lowest) or "rgba(0c0e13ff)"

local function file_exists(path)
    local f = io.open(path, "r")
    if f then
        f:close()
        return true
    end
    return false
end

-- Use nwg-displays generated monitors.lua when present; otherwise fall back to conf/monitors.lua
if file_exists(config_dir .. "monitors.lua") then
    local ok, err = pcall(require, "monitors")
    if not ok then
        print("monitors.lua load error: " .. tostring(err))
        require("conf.monitors")
    end
else
    require("conf.monitors")
end
pcall(require, "workspaces")

require("conf.env")
pcall(require, "conf.plugins")
require("conf.input")
require("conf.settings")
require("conf.rules")
require("conf.keybinds")
require("conf.autostart")

-- Custom configuration (non-blocking)
pcall(require, "custom")
