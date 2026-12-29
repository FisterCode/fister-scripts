-- fister-access server: saves each character's settings and shares the deaf tag with nearby players.

local cache = {}      -- character id -> settings table
local lastSave = {}   -- source -> GetGameTimer() of the last save

CreateThread(function()
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS `fister_access` (
        `citizenid` VARCHAR(64) NOT NULL PRIMARY KEY,
        `data` LONGTEXT NOT NULL,
        `updated` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
    )]])
end)

local function cid(src) return FB.id(src) end

-- only keep keys we know, with the right type
local function clean(input)
    local out = {}
    for k, def in pairs(Config.Defaults) do
        local v = type(input) == 'table' and input[k]
        if type(def) == 'boolean' then out[k] = v == true
        elseif type(def) == 'number' then out[k] = (type(v) == 'number' and v >= 0 and v <= 2) and math.floor(v) or def
        elseif k == 'tagKind' then out[k] = (v == 'hoh') and 'hoh' or 'deaf'
        else out[k] = def end
    end
    return out
end
ACCESS_CLEAN = clean   -- for the tests

local function shareTag(src, s)
    Player(src).state:set('a11yTag', s and s.tag and s.tagKind or false, true)
end

-- nil = the player has no character yet (still in character select): the client asks again later
lib.callback.register('fister-access:load', function(src)
    local id = cid(src)
    if not id then return nil end
    if not cache[id] then
        local row = MySQL.single.await('SELECT data FROM fister_access WHERE citizenid = ?', { id })
        local ok, data = pcall(json.decode, row and row.data or '{}')
        cache[id] = clean(ok and data or {})
    end
    shareTag(src, cache[id])
    return { settings = cache[id], name = FB.name(src) }
end)

lib.callback.register('fister-access:save', function(src, settings)
    local id = cid(src)
    local s = clean(settings)
    shareTag(src, s)
    if not id then return false end
    cache[id] = s
    local now = GetGameTimer()
    if lastSave[src] and now - lastSave[src] < 1000 then
        -- pressed Save again within a second: the settings are kept, the database catches up shortly
        SetTimeout(1000, function()
            if cache[id] == s then MySQL.insert('INSERT INTO fister_access (citizenid, data) VALUES (?, ?) ON DUPLICATE KEY UPDATE data = VALUES(data)', { id, json.encode(s) }) end
        end)
        return true
    end
    lastSave[src] = now
    MySQL.insert.await('INSERT INTO fister_access (citizenid, data) VALUES (?, ?) ON DUPLICATE KEY UPDATE data = VALUES(data)', { id, json.encode(s) })
    return true
end)

-- the character is gone (logged out to character select): take the tag down until the next one loads
RegisterNetEvent('fister-access:loggedOut', function()
    shareTag(source, nil)
end)

-- character names for the talking indicator: only for people on the asker's own radio channel
local function sameRadio(src, other)
    local ch = Player(src).state.radioChannel
    return ch and ch ~= 0 and Player(other).state.radioChannel == ch
end

-- "Ofc. Reed" for police on duty, otherwise the full name
local function radioName(id)
    local full = FB.name(id)
    if not full or full == '' then return nil end
    local job, duty = FB.job(id)
    local title = job and duty ~= false and Config.RadioTitles[job]
    if not title and duty ~= false then
        local p = FB.player(id)
        local j = p and p.PlayerData and p.PlayerData.job
        if j and j.type == 'leo' then title = 'Ofc.' end
    end
    if title then return title .. ' ' .. (full:match('(%S+)%s*$') or full) end
    return full
end

lib.callback.register('fister-access:names', function(src, ids)
    local out = {}
    if type(ids) ~= 'table' then return out end
    for i = 1, math.min(#ids, 32) do
        local id = tonumber(ids[i])
        if id and id ~= src and GetPlayerName(id) and (Config.NearbyNames or sameRadio(src, id)) then
            out[tostring(id)] = radioName(id)
        end
    end
    return out
end)

AddEventHandler('playerDropped', function() lastSave[source] = nil end)

-- Exports for other server scripts: exports['fister-access']:get(source) -> settings table
exports('get', function(src)
    local id = cid(src)
    return id and cache[id] or clean({})
end)
