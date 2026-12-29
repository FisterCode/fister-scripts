-- fister-mapmaker server: puts each photo back together from its pieces, saves it, remembers which spots are done,
-- and while building the map sends the photos back to the builder and saves the tiles it makes.
local RES = GetCurrentResourceName()
local meta = {}   -- [area] = { settings, shots = { [key] = info } }

local function path(area, file) return ('captures/%s/%s'):format(area, file) end
local function loadMeta(area)
    if meta[area] then return meta[area] end
    local raw = LoadResourceFile(RES, path(area, 'meta.json'))
    local ok, m = pcall(json.decode, raw or '')
    meta[area] = (ok and type(m) == 'table') and m or { shots = {} }
    meta[area].shots = meta[area].shots or {}
    return meta[area]
end
local function saveMeta(area) SaveResourceFile(RES, path(area, 'meta.json'), json.encode(meta[area]), -1) end

local function allowed(src) return src and src > 0 and IsPlayerAceAllowed(src, 'command.mapmaker') end

-- the settings of the run so far (so a resumed run uses exactly the same grid)
lib.callback.register('fister-mapmaker:previous', function(src, area)
    if not allowed(src) or not Config.Areas[area] then return nil end
    return loadMeta(area).settings
end)

-- starting (or resuming) a run: store the settings, hand back the spots already done
lib.callback.register('fister-mapmaker:begin', function(src, area, settings)
    if not allowed(src) or not Config.Areas[area] or type(settings) ~= 'table' then return nil end
    local m = loadMeta(area)
    -- a different camera setup means the old photos do not match: start again
    if m.settings and (m.settings.height ~= settings.height or m.settings.fov ~= settings.fov
        or math.abs((m.settings.aspect or 0) - (settings.aspect or 0)) > 0.001) then
        m.shots = {}
    end
    m.settings = settings
    saveMeta(area)
    local done, n = {}, 0
    for k in pairs(m.shots) do done[k] = true n = n + 1 end
    print(('[%s] %s started %s (%d spots already done)'):format(RES, GetPlayerName(src) or src, area, n))
    return done
end)

local B64 = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
local DEC, ENC = {}, {}
for i = 1, 64 do DEC[B64:byte(i)] = i - 1 ENC[i - 1] = B64:sub(i, i) end
local function b64decode(s)
    local out, n = {}, 0
    for i = 1, #s, 4 do
        local a, b, c, d = s:byte(i, i + 3)
        local va, vb = DEC[a], DEC[b]
        if not va or not vb then break end
        local vc, vd = c and DEC[c], d and DEC[d]
        local v = (va << 18) | (vb << 12) | ((vc or 0) << 6) | (vd or 0)
        n = n + 1
        if not vc then out[n] = string.char((v >> 16) & 255)
        elseif not vd then out[n] = string.char((v >> 16) & 255, (v >> 8) & 255)
        else out[n] = string.char((v >> 16) & 255, (v >> 8) & 255, v & 255) end
    end
    return table.concat(out)
end
local function b64encode(s)
    local out, n = {}, 0
    for i = 1, #s, 3 do
        local a, b, c = s:byte(i, i + 2)
        local v = (a << 16) | ((b or 0) << 8) | (c or 0)
        n = n + 1
        out[n] = ENC[(v >> 18) & 63] .. ENC[(v >> 12) & 63] .. (b and ENC[(v >> 6) & 63] or '=') .. (c and ENC[v & 63] or '=')
    end
    return table.concat(out)
end
MAPMAKER_B64, MAPMAKER_B64E = b64decode, b64encode   -- for the tests

-- photos arrive in small pieces; put them together and save
local parts = {}   -- [src] = { key, n, list }
RegisterNetEvent('fister-mapmaker:piece', function(area, key, i, n, piece, info)
    local src = source
    if not allowed(src) or not Config.Areas[area] or type(key) ~= 'string' or not key:match('^r%d%d%d_c%d%d%d$')
        or math.type(i) ~= 'integer' or math.type(n) ~= 'integer' or n > 80 or i < 1 or i > n
        or type(piece) ~= 'string' or #piece > (Config.ChunkSize or 60000) then
        parts[src] = nil
        return TriggerClientEvent('fister-mapmaker:ack', src, false)
    end
    if i == 1 then parts[src] = { key = key, n = n, list = {} } end
    local p = parts[src]
    if not p or p.key ~= key or p.n ~= n or #p.list ~= i - 1 then
        parts[src] = nil
        return TriggerClientEvent('fister-mapmaker:ack', src, false)
    end
    p.list[i] = piece
    if i < n then return TriggerClientEvent('fister-mapmaker:ack', src, true) end

    parts[src] = nil
    local bin = b64decode(table.concat(p.list))
    local ok = #bin >= 1000 and SaveResourceFile(RES, path(area, key .. '.jpg'), bin, #bin)
    if ok and type(info) == 'table' then
        local m = loadMeta(area)
        m.shots[key] = info
        saveMeta(area)
    else
        print(('[%s] could not save %s/%s (%d bytes)'):format(RES, area, key, #bin))
    end
    TriggerClientEvent('fister-mapmaker:ack', src, ok and true or false)
end)
AddEventHandler('playerDropped', function() parts[source] = nil end)

----------------------------------------------------------------------
-- building the tiles
----------------------------------------------------------------------
local building = {}   -- [src] = { area, out, count }

local function outputResource()
    local r = Config.Build and Config.Build.resource
    if r and r ~= '' and GetResourceState(r) ~= 'missing' then return r end
    return RES
end

local function look()
    local name = Config.Build and Config.Build.look or 'rich'
    if name == 'natural' then return nil end
    local raw = LoadResourceFile(RES, ('data/look_%s.json'):format(name))
    local ok, g = pcall(json.decode, raw or '')
    return ok and g or nil
end

local function startBuild(src, area)
    local m = loadMeta(area)
    local n = 0
    for _ in pairs(m.shots) do n = n + 1 end
    if n == 0 or not m.settings then
        return TriggerClientEvent('ox_lib:notify', src, { title = 'Map maker', description = ('No photos of %s yet. Run /mapmaker %s first.'):format(area, area), type = 'error' })
    end
    local out = outputResource()
    building[src] = { area = area, out = out, count = 0 }
    print(('[%s] %s is building the %s map (%d photos) into %s/tiles'):format(RES, GetPlayerName(src) or src, area, n, out))
    local settings = {}
    for k, v in pairs(m.settings) do settings[k] = v end
    settings.map = Config.Map
    TriggerLatentClientEvent('fister-mapmaker:build', src, Config.BuildRate or 2000000, area, json.encode({ settings = settings, shots = m.shots }), json.encode({
        grade = look(), sea = Config.Build and Config.Build.sea, quality = Config.Build and Config.Build.quality, out = out,
    }))
end

-- the builder asks for one photo at a time
RegisterNetEvent('fister-mapmaker:want', function(area, key)
    local src = source
    local b = building[src]
    if not allowed(src) or not b or b.area ~= area or type(key) ~= 'string' or not key:match('^r%d%d%d_c%d%d%d$') then return end
    local bin = LoadResourceFile(RES, path(area, key .. '.jpg'))
    TriggerLatentClientEvent('fister-mapmaker:photo', src, Config.BuildRate or 2000000, key, bin and b64encode(bin) or nil)
end)

-- tiles come back in batches: { { name = 'z_x_y', data = base64 }, ... }
RegisterNetEvent('fister-mapmaker:tiles', function(batch)
    local src = source
    local b = building[src]
    if not allowed(src) or not b or type(batch) ~= 'table' then return TriggerClientEvent('fister-mapmaker:tilesAck', src, false) end
    for _, t in ipairs(batch) do
        local z, x, y = tostring(t.name or ''):match('^(%d)_(%d+)_(%d+)$')
        z, x, y = tonumber(z), tonumber(x), tonumber(y)
        if z and z <= 5 and x < 2 ^ z and y < 2 ^ z and type(t.data) == 'string' and #t.data < 400000 then
            local bin = b64decode(t.data)
            if #bin > 100 and SaveResourceFile(b.out, ('tiles/%d_%d_%d.jpg'):format(z, x, y), bin, #bin) then b.count = b.count + 1 end
        end
    end
    TriggerClientEvent('fister-mapmaker:tilesAck', src, true)
end)

RegisterNetEvent('fister-mapmaker:buildDone', function(ok, msg)
    local src = source
    local b = building[src]
    if not b then return end
    building[src] = nil
    local text = ok and ('Map built: %d tiles saved to %s/tiles. Run "restart %s" so players get them.'):format(b.count, b.out, b.out)
        or ('Map build stopped: %s'):format(tostring(msg or 'unknown error'))
    print(('[%s] %s'):format(RES, text))
    TriggerClientEvent('ox_lib:notify', src, { title = 'Map maker', description = text, type = ok and 'success' or 'error', duration = 15000 })
end)
AddEventHandler('playerDropped', function() building[source] = nil end)

lib.addCommand('mapmaker', {
    help = 'Photograph the map and build map tiles (test | island | cayo | stop | build <area> | reset <area>)',
    params = { { name = 'what', type = 'string', optional = true }, { name = 'area', type = 'string', optional = true } },
    restricted = Config.Group,
}, function(src, args)
    local what = args.what or 'test'
    if what == 'stop' then return TriggerClientEvent('fister-mapmaker:stop', src) end
    if what == 'build' then
        local area = args.area or 'island'
        if not Config.Areas[area] then
            return TriggerClientEvent('ox_lib:notify', src, { title = 'Map maker', description = 'Use /mapmaker build island (or another area).', type = 'error' })
        end
        return startBuild(src, area)
    end
    if what == 'reset' and Config.Areas[args.area or ''] then
        local m = loadMeta(args.area)
        m.shots = {}
        saveMeta(args.area)
        return TriggerClientEvent('ox_lib:notify', src, { title = 'Map maker', description = args.area .. ' cleared. Next run starts from the beginning.' })
    end
    if not Config.Areas[what] then
        return TriggerClientEvent('ox_lib:notify', src, { title = 'Map maker', description = 'Use /mapmaker test, /mapmaker island, /mapmaker build island or /mapmaker stop', type = 'error' })
    end
    TriggerClientEvent('fister-mapmaker:run', src, what)
end)
