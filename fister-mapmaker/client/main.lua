-- fister-mapmaker client: flies a camera straight down over a grid and photographs each spot,
-- and builds the map tiles from the photos in this page (see html/build.js).
local running, stopping = false, false
local pendingAck

local function enforceLook()
    local nextWeather = 0
    while running do
        HideHudAndRadarThisFrame()
        DisplayRadar(false)
        -- keep your character out of the photos, even if it was replaced (dying, a respawn)
        local me = PlayerPedId()
        SetEntityVisible(me, false, false)
        SetEntityLocallyInvisible(me)
        SetVehicleDensityMultiplierThisFrame(0.0)
        SetRandomVehicleDensityMultiplierThisFrame(0.0)
        SetParkedVehicleDensityMultiplierThisFrame(0.0)
        SetPedDensityMultiplierThisFrame(0.0)
        SetScenarioPedDensityMultiplierThisFrame(0.0, 0.0)
        NetworkOverrideClockTime(Config.Hour, Config.Minute, 0)
        -- draw shadows far from the camera (GTA's long-range mode for planes), or the ground has none from this high
        if (Config.ShadowReach or 1.0) > 1.0 then
            CascadeShadowsSetAircraftMode(true)
            CascadeShadowsSetCascadeBoundsScale(Config.ShadowReach)
            CascadeShadowsSetDynamicDepthMode(false)
            CascadeShadowsEnableEntityTracker(false)
        end
        if GetGameTimer() >= nextWeather then
            nextWeather = GetGameTimer() + 500
            SetWeatherTypeNowPersist(Config.Weather)
            SetOverrideWeather(Config.Weather)
            SetRainLevel(0.0)
            ClearCloudHat()
            SetCloudHatOpacity(0.0)
            -- no snow on the ground
            ForceSnowPass(false)
            SetSnowLevel(0.0)
        end
        if IsControlJustPressed(0, 177) then stopping = true end   -- Backspace stops
        Wait(0)
    end
end

-- where on screen some ground points land, so the stitching knows the exact scale of each photo
local function calibrate(s, info)
    local out = {}
    for _, o in ipairs({ { -0.25, 0.25 }, { 0.25, 0.25 }, { -0.25, -0.25 }, { 0.25, -0.25 }, { 0.0, 0.0 } }) do
        local gx, gy = s.x + o[1] * info.w, s.y + o[2] * info.h
        -- no collision is requested here: loading it at every spot filled the game's physics pool (phInstGta)
        -- the ground height from the heightmap (works without loading the ground's collision)
        local gz = math.max(GetHeightmapBottomZForPosition(gx, gy) or 0.0, 0.0)
        local on, sx, sy = GetScreenCoordFromWorldCoord(gx, gy, gz)
        out[#out + 1] = { x = gx, y = gy, z = gz, sx = sx, sy = sy, on = on }
    end
    return out
end

-- camera height over the ground at a spot (heightmap works before the area has loaded)
local function camZ(x, y)
    local top = GetHeightmapTopZForPosition(x, y)
    return math.max(top or 0.0, 0.0) + Config.Height
end

-- measure how many metres the screen really covers at this resolution and FOV (any monitor shape)
local function measure(cam, x, y)
    local z = camZ(x, y)
    SetCamCoord(cam, x, y, z)
    SetCamRot(cam, -90.0, 0.0, 0.0, 2)
    Wait(500)
    local g = z - Config.Height
    local _, ax, ay = GetScreenCoordFromWorldCoord(x, y, g)
    local _, bx = GetScreenCoordFromWorldCoord(x + 100.0, y, g)
    local _, _, cy = GetScreenCoordFromWorldCoord(x, y + 100.0, g)
    local dx, dy = math.abs(bx - ax), math.abs(cy - ay)
    if dx >= 0.0001 and dy >= 0.0001 then return 100.0 / dx, 100.0 / dy end
    -- fallback: GTA's FOV is vertical
    local sw, sh = GetActiveScreenResolution()
    return GRID.footprint(Config.Height, Config.Fov, sw / sh)
end


-- take a photo, then let our page trim it to the middle and shrink it (about 200 KB instead of 2 MB)
local shrinkWait, shrinkId = {}, 0
RegisterNUICallback('shrunk', function(d, cb)
    cb(1)
    local p = d and shrinkWait[d.id]
    if p then shrinkWait[d.id] = nil p:resolve(d) end
end)

local function photo(aspect)
    local raw = promise.new()
    exports['screenshot-basic']:requestScreenshot({ encoding = 'jpg', quality = 0.95 }, function(data) raw:resolve(data) end)
    local data = Citizen.Await(raw)
    if type(data) ~= 'string' or #data < 1000 then return nil end
    shrinkId = shrinkId + 1
    local id, p = shrinkId, promise.new()
    shrinkWait[id] = p
    SetTimeout(15000, function() if shrinkWait[id] then shrinkWait[id] = nil p:resolve({ error = 'timeout' }) end end)
    -- on wide screens keep the same 16:9-shaped middle (that is all the stitching uses)
    local cropY = Config.SendCrop
    local cropX = math.min(1.0, Config.SendCrop * math.min(1.0, (16 / 9) / aspect))
    SendNUIMessage({ action = 'shrink', id = id, data = data, cropX = cropX, cropY = cropY, width = Config.SendWidth, quality = Config.Quality })
    local out = Citizen.Await(p)
    if not out or out.error or type(out.data) ~= 'string' then return nil end
    out.cropX, out.cropY = cropX, cropY
    return out
end

-- send in small pieces, one after another, at a gentle rate
local function send(areaName, key, info, data)
    local comma = data:find(',', 1, true)
    local b64 = comma and data:sub(comma + 1) or data
    local n = math.ceil(#b64 / Config.ChunkSize)
    for i = 1, n do
        local piece = b64:sub((i - 1) * Config.ChunkSize + 1, i * Config.ChunkSize)
        pendingAck = promise.new()
        local ack = pendingAck
        SetTimeout(30000, function() if pendingAck == ack then pendingAck = nil ack:resolve(false) end end)
        TriggerLatentServerEvent('fister-mapmaker:piece', Config.SendRate, areaName, key, i, n, piece, i == n and info or nil)
        if not Citizen.Await(ack) then return false end
    end
    return true
end

RegisterNetEvent('fister-mapmaker:ack', function(ok)
    if pendingAck then local p = pendingAck pendingAck = nil p:resolve(ok) end
end)
RegisterNetEvent('fister-mapmaker:stop', function() stopping = true end)

RegisterNetEvent('fister-mapmaker:run', function(areaName)
    if running then return lib.notify({ title = 'Map maker', description = 'Already running. Backspace or /mapmaker stop.', type = 'error' }) end
    local area = Config.Areas[areaName]
    if not area then return end
    local sw, sh = GetActiveScreenResolution()
    local aspect = sw / sh

    -- measure the real ground footprint for this screen before planning the grid
    local mcam = CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', area.minX, area.maxY, camZ(area.minX, area.maxY), -90.0, 0.0, 0.0, Config.Fov, false, 0)
    SetCamActive(mcam, true)
    RenderScriptCams(true, false, 0, true, true)
    local mw, mh = measure(mcam, (area.minX + area.maxX) / 2, (area.minY + area.maxY) / 2)
    RenderScriptCams(false, false, 0, true, true)
    DestroyCam(mcam, false)
    mw, mh = math.floor(mw * 10 + 0.5) / 10, math.floor(mh * 10 + 0.5) / 10
    -- carrying on an earlier run: keep its exact grid, so every spot is the same place as before
    local prev = lib.callback.await('fister-mapmaker:previous', false, areaName)
    if prev and prev.groundW and prev.height == Config.Height and prev.fov == Config.Fov and math.abs((prev.aspect or 0) - aspect) < 0.001 then
        mw, mh = prev.groundW, prev.groundH
    end

    local spots, info = GRID.spots(area, mw, mh, Config.UseFraction, Config.MaxUseAspect)
    local done = lib.callback.await('fister-mapmaker:begin', false, areaName, {
        height = Config.Height, fov = Config.Fov, aspect = aspect, width = sw, heightPx = sh, use = Config.UseFraction,
        groundW = mw, groundH = mh, hour = Config.Hour, weather = Config.Weather, area = area, grid = info, map = Config.Map,
    })
    if not done then return lib.notify({ title = 'Map maker', description = 'Not allowed.', type = 'error' }) end
    print(('[fister-mapmaker] screen %dx%d: each photo covers %.0f x %.0f m, grid %d x %d'):format(sw, sh, mw, mh, info.cols, info.rows))

    local todo = 0
    for _, s in ipairs(spots) do if not done[GRID.key(s)] then todo = todo + 1 end end
    lib.notify({ title = 'Map maker', description = ('%s: %d photos to take (%d already done). Hands off - Backspace stops. Progress in F8.'):format(areaName, todo, #spots - todo), duration = 8000 })
    Wait(3000)

    running, stopping = true, false
    -- pause weather/time syncs while the photos are taken (Renewed, qb/qbx weathersync and scripts that follow them)
    local hadSync = LocalPlayer.state.syncWeather
    LocalPlayer.state:set('syncWeather', false, true)
    TriggerEvent('qb-weathersync:client:DisableSync')
    CreateThread(enforceLook)
    Wait(1500)
    local ped = PlayerPedId()
    local home, homeH = GetEntityCoords(ped), GetEntityHeading(ped)
    SetEntityVisible(ped, false, false)
    SetEntityInvincible(ped, true)
    FreezeEntityPosition(ped, true)

    -- start the camera at the first photo still to take (not back at the first one)
    local start = spots[1]
    for _, s in ipairs(spots) do if not done[GRID.key(s)] then start = s break end end
    local cam = CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', start.x, start.y, camZ(start.x, start.y), -90.0, 0.0, 0.0, Config.Fov, false, 0)
    SetCamActive(cam, true)
    RenderScriptCams(true, false, 0, true, true)

    local taken, failed, first, sinceRest = 0, 0, true, 0
    for _, s in ipairs(spots) do
        if stopping then break end
        -- every so often look back home for a few seconds so the game can unload what it streamed in
        if sinceRest >= (Config.RestEvery or 20) then
            sinceRest = 0
            print('[fister-mapmaker] letting the game unload for a moment')
            ClearFocus()
            SetFocusPosAndVel(home.x, home.y, home.z, 0.0, 0.0, 0.0)
            SetCamCoord(cam, home.x, home.y, home.z + 300.0)
            SetCamRot(cam, 10.0, 0.0, 0.0, 2) -- looks at the horizon while it waits (nothing is photographed here)
            Wait(Config.RestMs or 6000)
            first = true
        end
        local key = GRID.key(s)
        if not done[key] then
            local z = camZ(s.x, s.y)
            -- the character stays at home: moving it under every spot loaded physics all over the map
            SetCamCoord(cam, s.x, s.y, z)
            SetCamRot(cam, -90.0, 0.0, 0.0, 2)
            -- stream from up where the camera is, not from the ground: a ground-level focus loaded every tree and
            -- building with its physics (phInstGta) and forests filled the pool. From 900 m the game shows the
            -- distant (LOD) versions anyway, so the photo looks the same.
            SetFocusPosAndVel(s.x, s.y, z, 0.0, 0.0, 0.0)
            ClearAreaOfVehicles(s.x, s.y, 40.0, 700.0, false, false, false, false, false)
            ClearAreaOfPeds(s.x, s.y, 40.0, 700.0, 1)
            Wait(first and Config.FirstSettleMs or Config.SettleMs)
            first = false
            local calib = calibrate(s, info)
            local shot = photo(aspect)
            -- the game sometimes hasn't finished drawing (black areas): wait a little and take it again
            local tries = 1
            while shot and (shot.dark or 0) > (Config.MaxDark or 0.02) and tries < (Config.Retries or 3) and not stopping do
                print(('[fister-mapmaker] %s came out %.0f%% black, taking it again'):format(key, shot.dark * 100))
                Wait(Config.SettleMs)
                shot = photo(aspect)
                tries = tries + 1
            end
            if shot and (shot.dark or 0) > (Config.MaxDark or 0.02) then shot = nil end -- leave it for the next run
            local saved = shot and send(areaName, key, {
                x = s.x, y = s.y, z = z, r = s.r, c = s.c, calib = calib,
                cropX = shot.cropX, cropY = shot.cropY, w = shot.w, h = shot.h, srcW = shot.srcW, srcH = shot.srcH,
            }, shot.data)
            if saved then taken = taken + 1 else failed = failed + 1 end
            sinceRest = sinceRest + 1
            print(('[fister-mapmaker] %s %s  %d/%d  (%d failed)'):format(areaName, key, taken, todo, failed))
        end
    end

    running = false
    RenderScriptCams(false, false, 0, true, true)
    DestroyCam(cam, false)
    ClearFocus()
    ped = PlayerPedId()
    SetEntityCoordsNoOffset(ped, home.x, home.y, home.z, false, false, false)
    SetEntityHeading(ped, homeH)
    FreezeEntityPosition(ped, false)
    SetEntityInvincible(ped, false)
    SetEntityVisible(ped, true, false)
    ClearOverrideWeather()
    ClearWeatherTypePersist()
    NetworkClearClockTimeOverride()
    CascadeShadowsSetAircraftMode(false)
    CascadeShadowsSetCascadeBoundsScale(1.0)
    CascadeShadowsSetDynamicDepthMode(true)
    CascadeShadowsEnableEntityTracker(true)
    LocalPlayer.state:set('syncWeather', hadSync == nil and true or hadSync, true)
    TriggerEvent('qb-weathersync:client:EnableSync')
    DisplayRadar(true)
    lib.notify({ title = 'Map maker', description = (stopping and 'Stopped. ' or 'Done. ') .. ('%d photos saved, %d failed. Run it again to carry on where it left off%s.'):format(taken, failed, (not stopping and failed == 0) and (', or /mapmaker build ' .. areaName .. ' to make the map') or ''), type = failed >= 1 and 'warning' or 'success', duration = 10000 })
end)

AddEventHandler('onResourceStop', function(r)
    if r == GetCurrentResourceName() and running then
        RenderScriptCams(false, false, 0, true, true)
        ClearFocus()
        local ped = PlayerPedId()
        FreezeEntityPosition(ped, false)
        SetEntityVisible(ped, true, false)
        SetEntityInvincible(ped, false)
        LocalPlayer.state:set('syncWeather', true, true)
        TriggerEvent('qb-weathersync:client:EnableSync')
        CascadeShadowsSetAircraftMode(false)
        CascadeShadowsSetCascadeBoundsScale(1.0)
    end
end)

----------------------------------------------------------------------
-- building the map: the page does the stitching, this passes photos in and tiles out
----------------------------------------------------------------------
local build -- { area, photo = { [key] = promise }, queue = {}, bytes, sending }

RegisterNetEvent('fister-mapmaker:build', function(area, metaJson, optsJson)
    if build then return lib.notify({ title = 'Map maker', description = 'Already building.', type = 'error' }) end
    build = { area = area, photo = {}, queue = {}, bytes = 0 }
    lib.notify({ title = 'Map maker', description = 'Building the map. It takes a few minutes; you can keep playing.', duration = 8000 })
    SendNUIMessage({ action = 'build', area = area, meta = metaJson, opts = optsJson })
end)

RegisterNetEvent('fister-mapmaker:photo', function(key, b64)
    local p = build and build.photo[key]
    if p then build.photo[key] = nil p:resolve(b64 or false) end
end)

RegisterNUICallback('photo', function(d, cb)
    if not build or type(d.key) ~= 'string' then return cb({ ok = false }) end
    local p = promise.new()
    build.photo[d.key] = p
    SetTimeout(60000, function() if build and build.photo[d.key] == p then build.photo[d.key] = nil p:resolve(false) end end)
    TriggerServerEvent('fister-mapmaker:want', build.area, d.key)
    local b64 = Citizen.Await(p)
    cb({ ok = b64 and true or false, data = b64 or nil })
end)

-- tiles go up in batches of about 100 KB, one batch at a time
local tilesAck
RegisterNetEvent('fister-mapmaker:tilesAck', function(ok) if tilesAck then local p = tilesAck tilesAck = nil p:resolve(ok) end end)
local function sender()
    while build and (#build.queue > 0 or not build.finished) do
        if #build.queue == 0 then Wait(50) else
            local batch, size = {}, 0
            while #build.queue > 0 and size < 100000 do
                local t = table.remove(build.queue, 1)
                batch[#batch + 1] = t
                size = size + #t.data
            end
            build.bytes = build.bytes - size
            tilesAck = promise.new()
            local ack = tilesAck
            SetTimeout(60000, function() if tilesAck == ack then tilesAck = nil ack:resolve(false) end end)
            TriggerLatentServerEvent('fister-mapmaker:tiles', Config.BuildRate or 2000000, batch)
            if not Citizen.Await(ack) then build.failed = 'the server stopped taking tiles' break end
        end
    end
    if build then
        TriggerServerEvent('fister-mapmaker:buildDone', not build.failed and not build.error, build.failed or build.error)
        build = nil
    end
end

RegisterNUICallback('tile', function(d, cb)
    if not build or type(d.name) ~= 'string' or type(d.data) ~= 'string' then return cb({ ok = false }) end
    build.queue[#build.queue + 1] = { name = d.name, data = d.data }
    build.bytes = build.bytes + #d.data
    if not build.sending then build.sending = true CreateThread(sender) end
    -- hold the page back while a lot is waiting to go up
    while build and build.bytes > 400000 do Wait(20) end
    cb({ ok = build ~= nil })
end)

RegisterNUICallback('buildProgress', function(d, cb)
    cb(1)
    if d.done and d.total and d.done % 100 == 0 then print(('[fister-mapmaker] map tiles %d / %d'):format(d.done, d.total)) end
end)

RegisterNUICallback('buildEnd', function(d, cb)
    cb(1)
    if not build then return end
    if not d.ok then build.error = d.msg or 'the stitching failed' end
    build.finished = true
    if not build.sending then build.sending = true CreateThread(sender) end
end)
