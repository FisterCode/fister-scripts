-- On-screen sound alerts: sirens, gunshots, horns and car alarms near you, shown as coloured
-- glows on the screen edge they come from. Plus /soundtest to try it anywhere.

local EMS = {}
for _, m in ipairs(Config.EmsModels) do EMS[joaat(m)] = true end

local SECTORS = {   -- name, edges, words
    { 'front',        { 'top' },             'AHEAD' },
    { 'front-right',  { 'top', 'right' },    'AHEAD · RIGHT' },
    { 'right',        { 'right' },           'RIGHT' },
    { 'behind-right', { 'bottom', 'right' }, 'BEHIND YOU · RIGHT' },
    { 'behind',       { 'bottom' },          'BEHIND YOU' },
    { 'behind-left',  { 'bottom', 'left' },  'BEHIND YOU · LEFT' },
    { 'left',         { 'left' },            'LEFT' },
    { 'front-left',   { 'top', 'left' },     'AHEAD · LEFT' },
}
local BY_NAME = {}
for i, s in ipairs(SECTORS) do BY_NAME[s[1]] = i end

-- relative angle of a world point from the camera: 0 ahead, 90 right, 180 behind, -90 left
local function relAngle(pos)
    local cam = GetGameplayCamCoord()
    local h = math.rad(GetGameplayCamRot(2).z)
    local dx, dy = pos.x - cam.x, pos.y - cam.y
    local f = dx * -math.sin(h) + dy * math.cos(h)
    local r = dx * math.cos(h) + dy * math.sin(h)
    return math.deg(math.atan(r, f))
end

local function sectorOf(angle)
    local i = math.floor(((angle + 22.5) % 360) / 45) + 1
    return SECTORS[i]
end

local function distWord(d)
    if d < 25 then return 'VERY CLOSE' elseif d < 60 then return 'NEAR' else return 'FAR' end
end

A11y.sectorOf, A11y.relAngle = sectorOf, relAngle   -- used by the simulator

-- ───────── detection ─────────

local found = {}        -- type -> { pos, dist, key }
local lastDist = {}     -- key -> { d, t }
local lastShot = nil    -- { pos, t }
local peds = {}
A11y.trackedCount = function() local n = 0 for _ in pairs(lastDist) do n = n + 1 end return n end   -- used by the simulator

local function consider(kind, key, pos, d)
    local cur = found[kind]
    if not cur or d < cur.dist then found[kind] = { pos = pos, dist = d, key = key } end
end

local function wanted() return A11y.s.alerts end

-- Some siren scripts mute GTA's own siren and play their tones themselves, sharing them through a
-- vehicle state bag (Config.SirenStateBags). Those count as sirens too.
local TONE_KEYS = { 'tone', 'Tone', 'sound', 'Sound', 'toneKey', 'audio', 'siren' }
local MUTE_KEYS = { 'mute', 'muted', 'Mute', 'Muted', 'silent' }
local function toneOn(v)
    local t = type(v)
    if v == nil or v == false then return false end
    if t == 'boolean' then return v end
    if t == 'number' then return v > 0 end
    if t == 'string' then return v ~= '' and v ~= 'off' and v ~= 'none' end
    if t == 'table' then
        for _, k in ipairs(MUTE_KEYS) do if v[k] then return false end end
        for _, k in ipairs(TONE_KEYS) do
            if v[k] ~= nil then return toneOn(v[k]) end
        end
    end
    return nil   -- layout not recognised
end
A11y.toneOn = toneOn   -- used by the simulator

local function sirenSounding(veh)
    local on = IsVehicleSirenOn(veh)
    if on and IsVehicleSirenAudioOn(veh) then return true end
    local st = Entity(veh).state
    for _, bag in ipairs(Config.SirenStateBags or {}) do
        local v = st[bag]
        if v ~= nil then
            local r = toneOn(v)
            if r == nil then return on end   -- unknown layout: lights on counts
            if r then return true end
        end
    end
    return false
end
A11y.sirenSounding = sirenSounding

local function isEmsVehicle(veh)
    if EMS[GetEntityModel(veh)] then return true end
    local st = Entity(veh).state
    for _, bag in ipairs(Config.EmsStateBags or {}) do if st[bag] ~= nil then return true end end
    return false
end

-- /sirenpeek: shows the nearest vehicle's siren state (to check a siren script's state bag)
RegisterCommand('sirenpeek', function()
    local me = GetEntityCoords(PlayerPedId())
    local best, bd = nil, 30.0
    for _, veh in ipairs(GetGamePool('CVehicle')) do
        local d = #(me - GetEntityCoords(veh))
        if d < bd then best, bd = veh, d end
    end
    if not best then return lib.notify({ title = 'Siren peek', description = 'No vehicle within 30 m.', type = 'error' }) end
    local bags = {}
    for _, bag in ipairs(Config.SirenStateBags or {}) do bags[#bags + 1] = bag .. '=' .. (json.encode(Entity(best).state[bag]) or 'nil') end
    local line = ('%s | lights=%s | gtaAudio=%s | counts=%s'):format(#bags > 0 and table.concat(bags, ' ') or 'no state bags set',
        tostring(IsVehicleSirenOn(best)), tostring(IsVehicleSirenAudioOn(best)), tostring(sirenSounding(best)))
    print('[fister-access] ' .. line)
    lib.notify({ title = 'Siren peek (also in F8)', description = line, type = 'inform', duration = 15000 })
end, false)

-- vehicles: sirens, horns, alarms
CreateThread(function()
    while true do
        if not wanted() then Wait(1000) else
            local myPos = GetEntityCoords(PlayerPedId())
            local myVeh = GetVehiclePedIsIn(PlayerPedId(), false)
            found.police, found.ems, found.horn, found.alarm = nil, nil, nil, nil
            for _, veh in ipairs(GetGamePool('CVehicle')) do
                if veh ~= myVeh then
                    local pos = GetEntityCoords(veh)
                    local d = #(myPos - pos)
                    if d < Config.Ranges.police and sirenSounding(veh) then
                        consider(isEmsVehicle(veh) and 'ems' or 'police', veh, pos, d)
                    end
                    if d < Config.Ranges.horn and IsHornActive(veh) then consider('horn', veh, pos, d) end
                    if d < Config.Ranges.alarm and IsVehicleAlarmActivated(veh) then consider('alarm', veh, pos, d) end
                end
            end
            Wait(150)
        end
    end
end)

-- peds list for gunshots (refreshed twice a second)
CreateThread(function()
    while true do
        if not wanted() then peds = {} Wait(1000) else
            local me = PlayerPedId()
            local myPos = GetEntityCoords(me)
            local list = {}
            for _, ped in ipairs(GetGamePool('CPed')) do
                if ped ~= me and #(myPos - GetEntityCoords(ped)) < Config.Ranges.gun then list[#list + 1] = ped end
            end
            peds = list
            Wait(500)
        end
    end
end)

CreateThread(function()
    while true do
        if #peds == 0 then Wait(250) else
            for i = 1, #peds do
                local ped = peds[i]
                if DoesEntityExist(ped) and IsPedShooting(ped) then
                    lastShot = { pos = GetEntityCoords(ped), t = GetGameTimer() }
                end
            end
            Wait(0)
        end
    end
end)

-- ───────── tests (/soundtest) ─────────

local tests = {}   -- list of { kind, sector, untilT, closing }

local LABEL = { police = 'POLICE SIREN', ems = 'AMBULANCE / FIRE', gun = 'GUNSHOTS', horn = 'HORN', alarm = 'CAR ALARM' }

local function build(kind, sector, d, closing, test)
    local words = sector[3] .. ' · ' .. (closing and 'CLOSING' or distWord(d))
    return { k = kind, label = LABEL[kind], words = words, edges = sector[2], dir = sector[1],
             near = math.max(0.3, 1.0 - d / (Config.Ranges[kind] or 100)), test = test or nil }
end
A11y.buildAlert = build   -- used by the simulator

-- send alerts to the screen
local sentEmpty = false
CreateThread(function()
    while true do
        local now = GetGameTimer()
        local out = {}
        if wanted() then
            if lastShot and now - lastShot.t < 1600 then
                found.gun = { pos = lastShot.pos, dist = #(GetEntityCoords(PlayerPedId()) - lastShot.pos), key = 'gun' }
            else
                found.gun = nil
            end
            for kind, f in pairs(found) do
                local prev = lastDist[f.key]
                local closing = prev and (now - prev.t) < 2500 and (prev.d - f.dist) > 2.0
                if not prev or now - prev.t > 1000 then lastDist[f.key] = { d = f.dist, t = now } end
                out[#out + 1] = build(kind, sectorOf(relAngle(f.pos)), f.dist, closing and kind ~= 'gun')
            end
        else
            found.police, found.ems, found.horn, found.alarm, found.gun = nil, nil, nil, nil, nil
        end
        -- forget vehicles we haven't heard for a while (keeps the list small)
        for key, v in pairs(lastDist) do if now - v.t > 10000 then lastDist[key] = nil end end
        for i = #tests, 1, -1 do
            local t = tests[i]
            if now > t.untilT then table.remove(tests, i)
            else
                local d = t.closing and (60 - (60 * (1 - (t.untilT - now) / t.len))) + 10 or t.d
                out[#out + 1] = build(t.kind, t.sector, d, t.closing, true)
            end
        end
        if #out > 0 or not sentEmpty then
            A11y.ui({ type = 'alerts', alerts = out })
            sentEmpty = #out == 0
        end
        Wait(#out > 0 and 120 or 400)
    end
end)

local TYPES = { police = true, ems = true, gun = true, horn = true, alarm = true }

local function addTest(kind, dir, ms, closing)
    local sector = SECTORS[BY_NAME[dir] or 1]
    tests[#tests + 1] = { kind = kind, sector = sector, untilT = GetGameTimer() + ms, len = ms, closing = closing, d = 30 }
end

local function note(text) lib.notify({ title = 'Sound test', description = text, type = 'inform', duration = 6000 }) end

local running = false
local function runAll()
    if running then return note('A test is already running.') end
    running = true
    CreateThread(function()
        if not A11y.s.alerts then note('Sound alerts are off for you in /' .. Config.Command .. '. This test shows them anyway.') end
        local seq = {
            { 'police', 'left', true },
            { 'gun', 'right' },
            { 'ems', 'behind', true },
            { 'horn', 'front' },
            { 'alarm', 'behind-left' },
        }
        for i, s in ipairs(seq) do
            note(('%d of 5: %s from %s'):format(i, LABEL[s[1]]:lower(), (s[2]:gsub('-', ' '))))
            addTest(s[1], s[2], 3200, s[3])
            Wait(3600)
        end
        note('All five at once, each from a different side.')
        addTest('police', 'behind-left', 7000, true)
        addTest('gun', 'right', 7000)
        addTest('ems', 'front-left', 7000, true)
        addTest('horn', 'front', 7000)
        addTest('alarm', 'behind-right', 7000)
        A11y.fakeTalk(7000)
        Wait(7200)
        note('Sound test finished.')
        running = false
    end)
end

RegisterCommand('soundtest', function(_, args)
    local kind = (args[1] or ''):lower()
    local dir = (args[2] or 'left'):lower()
    if kind == 'all' or kind == '' then return runAll() end
    if kind == 'tag' then
        A11y.selfTag = true
        note('Showing the ' .. (A11y.s.tagKind == 'hoh' and 'hard of hearing' or 'deaf') .. ' tag above you for 10 seconds, as others see it. Turn the camera to look at yourself.')
        SetTimeout(10000, function() A11y.selfTag = false end)
        return
    end
    if kind == 'talk' then A11y.fakeTalk(6000) return note('Showing the talking indicator for 6 seconds.') end
    if not TYPES[kind] then
        return note('Use /soundtest all, or /soundtest police|ems|gun|horn|alarm [front|left|right|behind|front-left|front-right|behind-left|behind-right], /soundtest tag, /soundtest talk')
    end
    if not BY_NAME[dir] then dir = 'left' end
    if not A11y.s.alerts then note('Sound alerts are off for you in /' .. Config.Command .. '. This test shows them anyway.') end
    addTest(kind, dir, 5000, kind == 'police' or kind == 'ems')
end, false)
TriggerEvent('chat:addSuggestion', '/soundtest', 'Test the on-screen sound alerts', {
    { name = 'type', help = 'all, police, ems, gun, horn, alarm, tag or talk' },
    { name = 'side', help = 'front, left, right, behind, front-left, front-right, behind-left, behind-right' },
})
