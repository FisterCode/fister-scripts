-- Turns GetControlInstructionalButton() codes into readable key names.
-- "t_E" style codes are printable keys. "b_1015" style codes are special keys.
-- The b_ list is best-known; staff can name any missing code in game with /keyname (saved to data/keynames.json).

KeyNames = {
    b_100  = 'MOUSE L',
    b_101  = 'MOUSE R',
    b_102  = 'MOUSE M',
    b_103  = 'MOUSE 4',
    b_104  = 'MOUSE 5',
    b_115  = 'WHEEL UP',
    b_116  = 'WHEEL DN',
    b_1000 = 'L-SHIFT',
    b_1001 = 'R-SHIFT',
    b_1002 = 'TAB',
    b_1003 = 'ENTER',
    b_1004 = 'BKSP',
    b_1008 = 'HOME',
    b_1009 = 'PGUP',
    b_1010 = 'PGDN',
    b_1012 = 'CAPS',
    b_1013 = 'L-CTRL',
    b_1014 = 'R-CTRL',
    b_1015 = 'L-ALT',
    b_1016 = 'R-ALT',
    b_1017 = 'WIN',
    b_2000 = 'SPACE',
    b_194  = 'UP',
    b_195  = 'DOWN',
    b_196  = 'LEFT',
    b_197  = 'RIGHT',
    b_198  = 'DEL',
    b_199  = 'ESC',
    b_200  = 'INS',
    b_201  = 'END',
}

-- F1..F12 are b_170 .. b_181
for i = 0, 11 do
    KeyNames['b_' .. (170 + i)] = 'F' .. (i + 1)
end

-- Some printable keys come back as words
local TextNames = { SPACE = 'SPACE', ['`'] = '`' }

local function labelOne(raw)
    if type(raw) ~= 'string' or raw == '' then return nil, true end

    local text = raw:match('^t_(.+)$')
    if text then return TextNames[text:upper()] or text:upper(), true end
    if raw == 't_' then return nil, true end

    if raw:match('^b_%d+$') and KeyNames[raw] then return KeyNames[raw], true end

    local digits = raw:match('%d+$')
    if digits then return 'KEY ' .. digits, false end
    return raw, false
end

--- Label a key code. Combos ("b_1013%t_A") become "L-CTRL + A".
--- Returns label (nil = not set), known (false = code we can't name yet)
function KeyLabel(raw)
    if type(raw) ~= 'string' or raw == '' then return nil, true end

    local parts, known = {}, true
    for part in raw:gmatch('[^%%]+') do
        local label, ok = labelOne(part)
        if not ok then known = false end
        if label then parts[#parts + 1] = label end
    end

    if #parts == 0 then return nil, true end
    return table.concat(parts, ' + '), known
end

--- Merge staff-named codes (from the server) into KeyNames
function KeyLabelOverride(map)
    if type(map) ~= 'table' then return end
    for code, label in pairs(map) do
        if type(code) == 'string' and type(label) == 'string' and label ~= '' then
            KeyNames[code] = label
        end
    end
end
