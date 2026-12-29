local RES = GetCurrentResourceName()
local FILE = 'zones.json'
local CMD = Config.Commands

local zones = {}
local nextId = 1

local function loadZones()
    local raw = LoadResourceFile(RES, FILE)
    if raw and raw ~= '' then
        local ok, data = pcall(json.decode, raw)
        if ok and type(data) == 'table' then zones = data end
    end
    for _, z in ipairs(zones) do
        if z.id >= nextId then nextId = z.id + 1 end
    end
    print(('[fister-walls] loaded %d wall(s)'):format(#zones))
end

local function saveZones()
    SaveResourceFile(RES, FILE, json.encode(zones, { indent = true }), -1)
end

local function allowed(src)
    return src == 0 or IsPlayerAceAllowed(src, Config.AcePermission)
end

local function notify(src, msg)
    if src == 0 then
        print('[fister-walls] ' .. msg)
    else
        TriggerClientEvent('fister-walls:client:notify', src, msg)
    end
end

local function num(v, min, max)
    v = tonumber(v)
    if not v or v ~= v or v == math.huge or v == -math.huge then return nil end
    if min and v < min then v = min end
    if max and v > max then v = max end
    return v + 0.0
end

-- Adds a wall. Returns the new wall, or nil if the data is not valid.
local function addZone(d, createdBy)
    if type(d) ~= 'table' then return nil end
    local z = {
        id      = nextId,
        label   = type(d.label) == 'string' and d.label:sub(1, 48) or '',
        x       = num(d.x),
        y       = num(d.y),
        minZ    = num(d.minZ),
        maxZ    = num(d.maxZ),
        length  = num(d.length, 0.1, Config.MaxSize),
        width   = num(d.width, 0.1, Config.MaxSize),
        heading = num(d.heading or 0.0, -360.0, 360.0),
    }
    if not (z.x and z.y and z.minZ and z.maxZ and z.length and z.width and z.heading) or z.maxZ <= z.minZ then
        return nil
    end
    if z.label == '' then z.label = T('default_label', z.id) end
    z.createdBy = createdBy

    nextId = nextId + 1
    zones[#zones + 1] = z
    saveZones()
    TriggerClientEvent('fister-walls:client:addZone', -1, z)
    return z
end

local function removeZone(id)
    for i, z in ipairs(zones) do
        if z.id == id then
            table.remove(zones, i)
            saveZones()
            TriggerClientEvent('fister-walls:client:removeZone', -1, id)
            return z
        end
    end
end

-- Exports for other scripts -----------------------------------------------
-- exports['fister-walls']:AddWall({ x, y, minZ, maxZ, length, width, heading, label }) -> id or nil
-- exports['fister-walls']:RemoveWall(id) -> true / false
-- exports['fister-walls']:GetWalls() -> list of walls

exports('AddWall', function(d)
    local z = addZone(d, GetInvokingResource() or RES)
    return z and z.id or nil
end)

exports('RemoveWall', function(id)
    return removeZone(tonumber(id)) ~= nil
end)

exports('GetWalls', function()
    local copy = {}
    for i, z in ipairs(zones) do
        local c = {}
        for k, v in pairs(z) do c[k] = v end
        copy[i] = c
    end
    return copy
end)

-- Events ------------------------------------------------------------------

RegisterNetEvent('fister-walls:server:requestZones', function()
    TriggerClientEvent('fister-walls:client:setZones', source, zones)
end)

RegisterNetEvent('fister-walls:server:addZone', function(d)
    local src = source
    if not allowed(src) then return end
    local z = addZone(d, GetPlayerName(src))
    if not z then return notify(src, T('invalid')) end
    notify(src, T('saved', z.id, z.label))
end)

RegisterNetEvent('fister-walls:server:deleteZone', function(id)
    local src = source
    if not allowed(src) then return end
    id = tonumber(id)
    local z = id and removeZone(id)
    notify(src, z and T('deleted', z.id, z.label) or T('not_found'))
end)

-- Commands ----------------------------------------------------------------

RegisterCommand(CMD.create, function(src, args)
    if src == 0 then return notify(0, T('ingame_only')) end
    if not allowed(src) then return notify(src, T('no_permission')) end
    TriggerClientEvent('fister-walls:client:startCreator', src, table.concat(args, ' '))
end, false)

RegisterCommand(CMD.delete, function(src, args)
    if not allowed(src) then return notify(src, T('no_permission')) end
    local id = tonumber(args[1])
    if id then
        local z = removeZone(id)
        notify(src, z and T('deleted', z.id, z.label) or T('no_id', id))
    elseif src ~= 0 then
        TriggerClientEvent('fister-walls:client:deleteNearest', src)
    end
end, false)

RegisterCommand(CMD.list, function(src)
    if not allowed(src) then return notify(src, T('no_permission')) end
    if #zones == 0 then return notify(src, T('none_placed')) end
    for _, z in ipairs(zones) do
        notify(src, T('list_line', z.id, z.label, z.x, z.y, z.minZ, z.length, z.width))
    end
end, false)

RegisterCommand(CMD.show, function(src)
    if src == 0 or not allowed(src) then return end
    TriggerClientEvent('fister-walls:client:toggleShow', src)
end, false)

RegisterCommand(CMD.bypass, function(src)
    if src == 0 then return end
    if not (allowed(src) or (Config.BypassAce and IsPlayerAceAllowed(src, Config.BypassAce))) then
        return notify(src, T('no_permission'))
    end
    TriggerClientEvent('fister-walls:client:toggleBypass', src)
end, false)

loadZones()
