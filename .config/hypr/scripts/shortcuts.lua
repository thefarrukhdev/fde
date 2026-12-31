#!/usr/bin/env lua
-- Lists the shortcuts of keybinds.lua as JSON for the help panel (ShortcutsPanel.qml).
-- The file is executed against a recording stand-in for Hyprland's `hl`, so loops and
-- variables resolve exactly as they do in the compositor and nothing else happens.
-- Usage: shortcuts.lua [path/to/keybinds.lua]

local path = arg[1] or (os.getenv("HOME") .. "/.config/hypr/conf/keybinds.lua")

-- ── Stand-in for `hl` ────────────────────────────────────────────────────────
local function recorder(name)
    return setmetatable({}, {
        __index = function(_, key) return recorder(name .. "." .. key) end,
        __call = function(_, first) return { name = name, argument = first } end,
    })
end

local binds = {}
_G.hl = setmetatable({
    bind = function(keys, action, options)
        local command = ""
        if type(action) == "table" and action.name == "hl.dsp.exec_cmd" then
            command = action.argument
        end
        binds[#binds + 1] = { keys = keys, command = command, description = options and options.description }
    end,
    on = function() end,
    dispatch = function() end,
}, { __index = function(_, key) return recorder("hl." .. key) end })

dofile(path)

-- ── Keys as keycaps ──────────────────────────────────────────────────────────
local NAMES = {
    RETURN = "Enter", SPACE = "Space", ESCAPE = "Esc", PRINT = "PrtSc", TAB = "Tab", Tab = "Tab",
    GRAVE = "`", slash = "/", SUPER_L = "SUPER", left = "←", right = "→", up = "↑", down = "↓",
    mouse_up = "G'ildirak ↑", mouse_down = "G'ildirak ↓", ["mouse:272"] = "Chap tugma",
    ["mouse:273"] = "O'ng tugma", XF86AudioRaiseVolume = "Ovoz +", XF86AudioLowerVolume = "Ovoz −",
    XF86AudioMute = "Ovozsiz", XF86AudioMicMute = "Mikrofon", XF86MonBrightnessUp = "Yorqinlik +",
    XF86MonBrightnessDown = "Yorqinlik −", XF86KbdBrightnessUp = "Klaviatura +",
    XF86KbdBrightnessDown = "Klaviatura −", XF86Launch4 = "Fan tugmasi", XF86AudioNext = "Keyingi",
    XF86AudioPrev = "Oldingi", XF86AudioPlay = "Play", XF86AudioPause = "Pause",
}
local ARROWS = { ["←"] = true, ["→"] = true, ["↑"] = true, ["↓"] = true }

local function split(keys)
    local parts = {}
    for part in keys:gmatch("[^+]+") do
        parts[#parts + 1] = (part:gsub("^%s+", ""):gsub("%s+$", ""))
    end
    local key = table.remove(parts)
    return parts, NAMES[key] or key
end

local function join(list, extra)
    local all = { table.unpack(list) }
    all[#all + 1] = extra
    return all
end

-- Binds sharing a description become one row: "SUPER 1…0", "SUPER ← → ↑ ↓".
local function combos(entries)
    local mods = entries[1].mods
    for _, entry in ipairs(entries) do
        if table.concat(entry.mods, "+") ~= table.concat(mods, "+") then
            local separate = {}
            for _, e in ipairs(entries) do separate[#separate + 1] = join(e.mods, e.key) end
            return separate
        end
    end
    local keys, digits, arrows = {}, true, true
    for _, entry in ipairs(entries) do
        keys[#keys + 1] = entry.key
        digits = digits and entry.key:match("^%d$") ~= nil
        arrows = arrows and ARROWS[entry.key] == true
    end
    local cap
    if #keys == 1 then
        cap = keys[1]
    elseif digits and #keys > 2 then
        cap = keys[1] .. "…" .. keys[#keys]
    else
        cap = table.concat(keys, arrows and " " or " / ")
    end
    return { join(mods, cap) }
end

local groups, order = {}, {}
for _, bind in ipairs(binds) do
    local description = bind.description or ("Boshqa: " .. bind.keys)
    if not groups[description] then
        groups[description] = {}
        order[#order + 1] = description
    end
    local mods, key = split(bind.keys)
    table.insert(groups[description], { mods = mods, key = key, command = bind.command })
end

-- ── JSON ─────────────────────────────────────────────────────────────────────
local function quote(text)
    return '"' .. text:gsub('[%c"\\]', function(c)
        if c == '"' or c == "\\" then return "\\" .. c end
        return string.format("\\u%04x", c:byte())
    end) .. '"'
end

local function array(list, encode)
    local out = {}
    for i, item in ipairs(list) do out[i] = encode(item) end
    return "[" .. table.concat(out, ",") .. "]"
end

io.write(array(order, function(description)
    local entries = groups[description]
    local category, text = description:match("^(.-): (.+)$")
    -- A row is clickable only when all its keys run one and the same command.
    -- Wiping the clipboard is destructive: that one stays keyboard-only.
    local command = entries[1].command
    for _, entry in ipairs(entries) do
        if entry.command ~= command then command = "" end
    end
    if command:find("--wipe", 1, true) then command = "" end
    return string.format('{"category":%s,"text":%s,"command":%s,"combos":%s}',
        quote(category or "Boshqa"), quote(text or description), quote(command),
        array(combos(entries), function(caps) return array(caps, quote) end))
end), "\n")
