-- fister-keys server: remembers key codes staff have named, and counts codes nobody has named yet.
-- No framework or ox_lib needed.
local RES = GetCurrentResourceName()
local L = Locales[Config.Locale] or Locales.en
local function T(key, ...) local s = L[key] or Locales.en[key] or key return select('#', ...) > 0 and s:format(...) or s end

local learned = {}   -- code -> label (saved in data/keynames.json)
local unknown = {}   -- code -> times seen (memory only)
local lastSent = {}  -- source -> os.time()

do
    local raw = LoadResourceFile(RES, 'data/keynames.json')
    if raw then
        local ok, decoded = pcall(json.decode, raw)
        if ok and type(decoded) == 'table' then learned = decoded end
    end
end

local function saveLearned()
    SaveResourceFile(RES, 'data/keynames.json', json.encode(learned, { indent = true }), -1)
end

local function tell(src, text)
    if src == 0 then return print(('[fister-keys] %s'):format(text)) end
    TriggerClientEvent('chat:addMessage', src, { args = { 'Keys', text } })
end

-- tiny callback (no ox_lib)
local callbacks = {
    getLearned = function() return learned end,
}
RegisterNetEvent('fister-keys:cb', function(name, id)
    local src = source
    local fn = callbacks[name]
    if type(id) ~= 'number' or not fn then return end
    TriggerClientEvent('fister-keys:cbReply', src, id, fn(src))
end)

RegisterNetEvent('fister-keys:server:unknownCodes', function(codes)
    local src = source
    if type(codes) ~= 'table' then return end

    local now = os.time()
    if lastSent[src] and (now - lastSent[src]) < 30 then return end
    lastSent[src] = now

    local count = 0
    for _, code in ipairs(codes) do
        if count >= 40 then break end
        if type(code) == 'string' and #code <= 12 and code:match('^b_%d+$') then
            if not learned[code] then unknown[code] = (unknown[code] or 0) + 1 end
            count = count + 1
        end
    end
end)

-- staff: add_ace group.admin command.keyname allow
RegisterCommand('keyname', function(source, args)
    local code, label = args[1], (args[2] or ''):upper()
    if not code or not code:match('^b_%d+$') or #code > 12 then return tell(source, T('not_code')) end
    if #label < 1 or #label > 12 then return tell(source, T('name_len')) end

    learned[code] = label
    unknown[code] = nil
    saveLearned()
    TriggerClientEvent('fister-keys:client:learned', -1, learned)
    tell(source, T('named', code, label))
end, true)

-- staff: add_ace group.admin command.keycodes allow
RegisterCommand('keycodes', function(source)
    local lines = {}
    for code, count in pairs(unknown) do lines[#lines + 1] = { code = code, count = count } end
    if #lines == 0 then return tell(source, T('no_unknown')) end

    table.sort(lines, function(a, b) return a.count > b.count end)
    for i = 1, math.min(#lines, 20) do
        tell(source, T('unknown_line', lines[i].code, lines[i].count, lines[i].code))
    end
end, true)

AddEventHandler('playerDropped', function()
    lastSent[source] = nil
end)
