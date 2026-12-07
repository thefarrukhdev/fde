---@module 'hl'

local home = os.getenv("HOME") or ""
local hyprload_dir = home .. "/.local/share/hyprload"
local so_path = hyprload_dir .. "/hyprexpo.so"
local abi_path = hyprload_dir .. "/hyprexpo.abi"

local function read_trimmed(path)
    local f = io.open(path, "r")
    if not f then return nil end
    local v = f:read("*a")
    f:close()
    return v and v:match("^%s*(.-)%s*$") or nil
end

local function file_exists(path)
    local f = io.open(path, "r")
    if f then
        f:close()
        return true
    end
    return false
end

local function is_loaded(name)
    local ok, plugins = pcall(hl.get_loaded_plugins)
    if not ok or type(plugins) ~= "table" then return false end
    for _, p in ipairs(plugins) do
        if p and p.name == name then return true end
    end
    return false
end

local loaded = is_loaded("hyprexpo")

if not loaded and file_exists(so_path) and file_exists(abi_path) then
    local target_abi = read_trimmed(abi_path)
    local p = io.popen("hyprctl version -j 2>/dev/null")
    local ver_json = p and p:read("*a") or ""
    if p then p:close() end
    local current_abi = ver_json:match('"abiHash"%s*:%s*"([^"]+)"')
    if target_abi and current_abi and target_abi == current_abi then
        pcall(hl.plugin.load, so_path)
        loaded = is_loaded("hyprexpo")
    end
end

_G.hyprexpo_loaded = loaded

if loaded then
    hl.config({
        plugin = {
            hyprexpo = {
                columns = 3,
                gaps_in = 10,
                gaps_out = 20,
                bg_col = _G.surface_container_lowest or "rgba(0c0e13ff)",
                workspace_method = "center current",
                skip_empty = true,
                enable_keyboard_nav = true,
                enable_drag_move = true,
                tile_rounding = 12,
                tile_rounding_power = 3.5,
                border_width = 2,
                border_color = _G.outline_variant or "rgba(44474fff)",
                border_color_current = _G.primary or "rgba(adc6ffff)",
                border_color_hover = _G.primary or "rgba(adc6ffff)",
                label_enable = true,
                label_font_family = "Fira Sans",
                label_font_size = 13,
                label_bg_enable = true,
                label_bg_rounding = 10,
            },
        },
    })
end
