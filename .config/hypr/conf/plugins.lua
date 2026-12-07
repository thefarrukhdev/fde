---@module 'hl'

local function is_loaded(name)
    local ok, plugins = pcall(hl.get_loaded_plugins)
    if not ok or type(plugins) ~= "table" then return false end
    for _, p in ipairs(plugins) do
        if p and p.name == name then return true end
    end
    return false
end

-- Do NOT load binary C++ plugins synchronously during Hyprland startup:
-- `hyprexpo` invokes HyprlandAPI::reloadConfig() / CFunctionHooks before
-- compositor init finishes, which can deadlock cold boot from SDDM.
-- Configure options only if already loaded at runtime (e.g. via `hyprctl plugin load`).
_G.hyprexpo_loaded = is_loaded("hyprexpo")

if _G.hyprexpo_loaded then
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
