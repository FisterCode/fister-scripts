local zones = {}          -- [id] = zone
local showWalls = Config.ShowWallsByDefault
local bypass = false
local creating = false
local prev = {}           -- last-frame positions of tracked points (for anti-tunnelling)
local CMD = Config.Commands

local function notify(msg)
    if type(Config.Notify) == 'function' then
        local ok = pcall(Config.Notify, msg)
        if ok then return end
    end
    TriggerEvent('chat:addMessage', { color = { 120, 220, 120 }, args = { T('title'), msg } })
end

-- Maths ------------------------------------------------------------------
-- A zone is a rotated box: width along its local X, length along its local Y
-- (local Y = the heading direction), between minZ and maxZ.

local function buildZone(d)
    local h = math.rad(d.heading or 0.0)
    return {
        id = d.id, label = d.label,
        x = d.x + 0.0, y = d.y + 0.0,
        minZ = d.minZ + 0.0, maxZ = d.maxZ + 0.0,
        length = d.length + 0.0, width = d.width + 0.0, heading = (d.heading or 0.0) + 0.0,
        hx = d.width / 2.0, hy = d.length / 2.0,
        c = math.cos(h), s = math.sin(h),
        radius = math.sqrt((d.width / 2.0) ^ 2 + (d.length / 2.0) ^ 2),
    }
end

local function toLocal(z, x, y)
    local dx, dy = x - z.x, y - z.y
    return dx * z.c + dy * z.s, -dx * z.s + dy * z.c
end

local function toWorld(z, lx, ly)
    return z.x + z.c * lx - z.s * ly, z.y + z.s * lx + z.c * ly
end

-- Does segment A->B (local coords) cross the rectangle [-ex,ex] x [-ey,ey]?
local function segmentHitsRect(ax, ay, bx, by, ex, ey)
    local t0, t1 = 0.0, 1.0
    local dx, dy = bx - ax, by - ay
    local function clip(p, q)
        if p == 0 then return q >= 0 end
        local t = q / p
        if p < 0 then
            if t > t1 then return false end
            if t > t0 then t0 = t end
        else
            if t < t0 then return false end
            if t < t1 then t1 = t end
        end
        return true
    end
    return clip(-dx, ax + ex) and clip(dx, ex - ax) and clip(-dy, ay + ey) and clip(dy, ey - ay)
end

-- Returns corrected world x,y and the outward wall normal, or nil if no contact.
local function resolve(z, px, py, prevX, prevY, r, zLow, zHigh)
    if zHigh < z.minZ or zLow > z.maxZ then return nil end

    local ex, ey = z.hx + r, z.hy + r
    local lx, ly = toLocal(z, px, py)
    local plx, ply
    if prevX then plx, ply = toLocal(z, prevX, prevY) end

    local inside = math.abs(lx) < ex and math.abs(ly) < ey
    local prevOutside = plx ~= nil and (math.abs(plx) >= ex or math.abs(ply) >= ey)

    if not inside then
        -- Moved so fast it skipped over a thin wall in one frame?
        if not (prevOutside and segmentHitsRect(plx, ply, lx, ly, ex, ey)) then return nil end
    end

    local nlx, nly, nx, ny
    if prevOutside then
        -- Push back out of the side they came in from
        if plx >= ex then nlx, nly, nx, ny = ex + 0.01, ly, 1, 0
        elseif plx <= -ex then nlx, nly, nx, ny = -ex - 0.01, ly, -1, 0
        elseif ply >= ey then nlx, nly, nx, ny = lx, ey + 0.01, 0, 1
        else nlx, nly, nx, ny = lx, -ey - 0.01, 0, -1 end
    else
        -- Already inside (spawned / teleported in): shortest way out
        local penX, penY = ex - math.abs(lx), ey - math.abs(ly)
        if penX < penY then
            local sgn = lx >= 0 and 1 or -1
            nlx, nly, nx, ny = sgn * (ex + 0.01), ly, sgn, 0
        else
            local sgn = ly >= 0 and 1 or -1
            nlx, nly, nx, ny = lx, sgn * (ey + 0.01), 0, sgn
        end
    end

    nlx = math.max(-ex - 0.01, math.min(ex + 0.01, nlx))
    nly = math.max(-ey - 0.01, math.min(ey + 0.01, nly))

    local wx, wy = toWorld(z, nlx, nly)
    return wx, wy, z.c * nx - z.s * ny, z.s * nx + z.c * ny
end

local function distToZone(z, x, y)
    local lx, ly = toLocal(z, x, y)
    local cx = math.max(math.abs(lx) - z.hx, 0.0)
    local cy = math.max(math.abs(ly) - z.hy, 0.0)
    return math.sqrt(cx * cx + cy * cy)
end

-- Drawing -----------------------------------------------------------------

local function zoneCorners(z)
    local pts = { { -z.hx, -z.hy }, { z.hx, -z.hy }, { z.hx, z.hy }, { -z.hx, z.hy } }
    local bottom, top = {}, {}
    for i, p in ipairs(pts) do
        local wx, wy = toWorld(z, p[1], p[2])
        bottom[i] = vector3(wx, wy, z.minZ)
        top[i] = vector3(wx, wy, z.maxZ)
    end
    return bottom, top
end

local function line(a, b, r, g, bl)
    DrawLine(a.x, a.y, a.z, b.x, b.y, b.z, r, g, bl, 255)
end

local function poly(a, b, c, r, g, bl, al)
    DrawPoly(a.x, a.y, a.z, b.x, b.y, b.z, c.x, c.y, c.z, r, g, bl, al)
end

local function drawZone(z, r, g, b, a)
    local bot, top = zoneCorners(z)
    for i = 1, 4 do
        local j = i % 4 + 1
        line(bot[i], bot[j], r, g, b)
        line(top[i], top[j], r, g, b)
        line(bot[i], top[i], r, g, b)
        -- both windings so the faces show from inside and outside
        poly(bot[i], bot[j], top[j], r, g, b, a)
        poly(top[j], bot[j], bot[i], r, g, b, a)
        poly(bot[i], top[j], top[i], r, g, b, a)
        poly(top[i], top[j], bot[i], r, g, b, a)
    end
end

local function drawText2D(x, y, text, scale)
    SetTextFont(4)
    SetTextScale(scale or 0.35, scale or 0.35)
    SetTextColour(255, 255, 255, 230)
    SetTextOutline()
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayText(x, y)
end

local function drawText3D(x, y, z, text)
    SetDrawOrigin(x, y, z, 0)
    SetTextCentre(true)
    drawText2D(0.0, 0.0, text, 0.32)
    ClearDrawOrigin()
end

-- Enforcement --------------------------------------------------------------

local function stopIntoWall(ent, nx, ny, bounce)
    local v = GetEntityVelocity(ent)
    local dot = v.x * nx + v.y * ny
    if dot < 0 then
        local k = dot * (1.0 + bounce)
        SetEntityVelocity(ent, v.x - nx * k, v.y - ny * k, v.z)
    end
end

local function firstHit(key, px, py, r, zLow, zHigh, near)
    local p = prev[key]
    for i = 1, #near do
        local wx, wy, nx, ny = resolve(near[i], px, py, p and p.x, p and p.y, r, zLow, zHigh)
        if wx then return wx - px, wy - py, nx, ny end
    end
end

local function handlePed(ped, pc, near)
    local dx, dy, nx, ny = firstHit('ped', pc.x, pc.y, Config.PedRadius, pc.z - 1.0, pc.z + 0.9, near)
    if dx then
        SetEntityCoordsNoOffset(ped, pc.x + dx, pc.y + dy, pc.z, false, false, false)
        stopIntoWall(ped, nx, ny, 0.0)
        prev.ped = vector2(pc.x + dx, pc.y + dy)
    else
        prev.ped = vector2(pc.x, pc.y)
    end
end

local dimCache = {}
local function vehDims(veh)
    local model = GetEntityModel(veh)
    local d = dimCache[model]
    if not d then
        local mn, mx = GetModelDimensions(model)
        d = {
            halfLen = math.max(mx.y, -mn.y) * 0.85,
            r = math.max(mx.x, -mn.x),
            zMin = mn.z, zMax = mx.z,
        }
        dimCache[model] = d
    end
    return d
end

local VEH_KEYS = { 'f', 'c', 'r' }
local function handleVehicle(veh, near)
    local d = vehDims(veh)
    local vc = GetEntityCoords(veh)
    local pts = {
        c = vc,
        f = GetOffsetFromEntityInWorldCoords(veh, 0.0, d.halfLen, 0.0),
        r = GetOffsetFromEntityInWorldCoords(veh, 0.0, -d.halfLen, 0.0),
    }
    local zLow, zHigh = vc.z + d.zMin, vc.z + d.zMax

    local hdx, hdy, hnx, hny
    for _, key in ipairs(VEH_KEYS) do
        local p = pts[key]
        local dx, dy, nx, ny = firstHit(key, p.x, p.y, d.r, zLow, zHigh, near)
        if dx then hdx, hdy, hnx, hny = dx, dy, nx, ny break end
    end

    if hdx then
        SetEntityCoordsNoOffset(veh, vc.x + hdx, vc.y + hdy, vc.z, false, false, false)
        stopIntoWall(veh, hnx, hny, Config.VehicleBounce)
    end

    local ox, oy = hdx or 0.0, hdy or 0.0
    for key, p in pairs(pts) do prev[key] = vector2(p.x + ox, p.y + oy) end
end

CreateThread(function()
    while true do
        local sleep = 250
        if not bypass and next(zones) then
            local ped = PlayerPedId()
            local pc = GetEntityCoords(ped)
            local near, n = {}, 0
            for _, z in pairs(zones) do
                local dx, dy = pc.x - z.x, pc.y - z.y
                local lim = z.radius + Config.CheckDistance
                if dx * dx + dy * dy < lim * lim then
                    n = n + 1
                    near[n] = z
                end
            end

            if n > 0 then
                sleep = 0
                local veh = GetVehiclePedIsIn(ped, false)
                if veh ~= 0 then
                    prev.ped = nil
                    -- whoever owns the vehicle (normally the driver) enforces it
                    if NetworkGetEntityOwner(veh) == PlayerId() then
                        handleVehicle(veh, near)
                    else
                        prev.f, prev.c, prev.r = nil, nil, nil
                    end
                else
                    prev.f, prev.c, prev.r = nil, nil, nil
                    handlePed(ped, pc, near)
                end
            else
                prev = {}
            end
        else
            prev = {}
        end
        Wait(sleep)
    end
end)

-- Outline view ----------------------------------------------------------------

CreateThread(function()
    while true do
        local sleep = 500
        if showWalls and next(zones) then
            sleep = 0
            local pc = GetEntityCoords(PlayerPedId())
            local maxD = Config.DebugDrawDistance
            for _, z in pairs(zones) do
                local dx, dy = pc.x - z.x, pc.y - z.y
                if dx * dx + dy * dy < (maxD + z.radius) ^ 2 then
                    drawZone(z, 255, 60, 60, 60)
                    drawText3D(z.x, z.y, z.maxZ + 0.3, ('#%d  %s'):format(z.id, z.label or ''))
                end
            end
        end
        Wait(sleep)
    end
end)

-- Creator ---------------------------------------------------------------------

local function rotToDir(rot)
    local rx, rz = math.rad(rot.x), math.rad(rot.z)
    local cx = math.abs(math.cos(rx))
    return vector3(-math.sin(rz) * cx, math.cos(rz) * cx, math.sin(rx))
end

local function raycastFromCam(dist)
    local cam = GetGameplayCamCoord()
    local dest = cam + rotToDir(GetGameplayCamRot(2)) * dist
    local handle = StartExpensiveSynchronousShapeTestLosProbe(cam.x, cam.y, cam.z, dest.x, dest.y, dest.z, 17, PlayerPedId(), 4)
    local _, hit, endCoords = GetShapeTestResult(handle)
    return hit == 1, endCoords
end

local DISABLED = { 24, 25, 37, 140, 141, 142, 257, 263, 264, 14, 15, 16, 17, 241, 242,
                   172, 173, 174, 175, 10, 11, 19, 44, 47, 191, 194 }

local function startCreator(label)
    if creating then return end
    creating = true

    local cfg = Config.Creator
    local box = {
        length = cfg.DefaultLength, width = cfg.DefaultWidth, height = cfg.DefaultHeight,
        heading = GetEntityHeading(PlayerPedId()), zOffset = 0.0,
    }
    local savedWidth, thin, locked, pos = box.width, false, false, nil
    local wasShowing = showWalls
    showWalls = true

    CreateThread(function()
        local startTime = GetGameTimer() -- ignore the Enter press that sent the chat command

        while creating do
            for i = 1, #DISABLED do DisableControlAction(0, DISABLED[i], true) end

            local ft = GetFrameTime()
            local fine = IsControlPressed(0, 21) -- Shift
            local rate = fine and 1.0 or 6.0
            local rotStep = fine and 1.0 or 5.0

            if not locked then
                local hit, coords = raycastFromCam(cfg.RaycastDistance)
                if hit then pos = coords end
            end

            if IsDisabledControlPressed(0, 19) then -- Alt + scroll: raise / lower
                if IsDisabledControlJustPressed(0, 241) then box.zOffset = box.zOffset + (fine and 0.05 or 0.25) end
                if IsDisabledControlJustPressed(0, 242) then box.zOffset = box.zOffset - (fine and 0.05 or 0.25) end
            else
                if IsDisabledControlJustPressed(0, 241) then box.heading = (box.heading + rotStep) % 360 end
                if IsDisabledControlJustPressed(0, 242) then box.heading = (box.heading - rotStep) % 360 end
            end

            if IsDisabledControlPressed(0, 172) then box.length = box.length + rate * ft end
            if IsDisabledControlPressed(0, 173) then box.length = box.length - rate * ft end
            if IsDisabledControlPressed(0, 175) then box.width = box.width + rate * ft end
            if IsDisabledControlPressed(0, 174) then box.width = box.width - rate * ft end
            if IsDisabledControlPressed(0, 10) then box.height = box.height + rate * ft end
            if IsDisabledControlPressed(0, 11) then box.height = box.height - rate * ft end

            box.length = math.max(0.1, math.min(Config.MaxSize, box.length))
            box.width = math.max(0.1, math.min(Config.MaxSize, box.width))
            box.height = math.max(0.5, math.min(100.0, box.height))

            if IsDisabledControlJustPressed(0, 44) then -- Q: thin wall toggle
                thin = not thin
                if thin then savedWidth = box.width; box.width = cfg.WallThickness else box.width = savedWidth end
            end
            if IsDisabledControlJustPressed(0, 47) then locked = not locked end -- G

            local ready = GetGameTimer() - startTime > 400
            if ready and IsDisabledControlJustPressed(0, 194) then -- Backspace
                creating = false
                break
            end
            if ready and pos and IsDisabledControlJustPressed(0, 191) then -- Enter
                local baseZ = pos.z + box.zOffset
                TriggerServerEvent('fister-walls:server:addZone', {
                    label = label, x = pos.x, y = pos.y,
                    minZ = baseZ - cfg.GroundSink, maxZ = baseZ + box.height,
                    length = box.length, width = box.width, heading = box.heading,
                })
                creating = false
                break
            end

            if pos then
                local baseZ = pos.z + box.zOffset
                drawZone(buildZone({
                    x = pos.x, y = pos.y, minZ = baseZ, maxZ = baseZ + box.height,
                    length = box.length, width = box.width, heading = box.heading,
                }), 40, 220, 90, 90)
            end

            local on, off = T('c_on'), T('c_off')
            local lines = {
                T('c_title', label or ''),
                T('c_aim', locked and on or off),
                T('c_rotate', box.heading, box.zOffset),
                T('c_size', box.length, box.width),
                T('c_height', box.height, thin and on or off),
                T('c_fine'),
                T('c_keys'),
            }
            for i, t in ipairs(lines) do drawText2D(0.015, 0.30 + (i - 1) * 0.027, t) end

            Wait(0)
        end

        showWalls = wasShowing
    end)
end

-- Client export: is a point inside any wall? exports['fister-walls']:IsInsideWall(vector3)
exports('IsInsideWall', function(p)
    if not p then return false end
    for _, z in pairs(zones) do
        if p.z >= z.minZ and p.z <= z.maxZ then
            local lx, ly = toLocal(z, p.x, p.y)
            if math.abs(lx) <= z.hx and math.abs(ly) <= z.hy then return true, z.id end
        end
    end
    return false
end)

-- Events ------------------------------------------------------------------------

RegisterNetEvent('fister-walls:client:notify', function(msg)
    if type(msg) == 'string' then notify(msg) end
end)

RegisterNetEvent('fister-walls:client:setZones', function(list)
    zones = {}
    for _, d in ipairs(list or {}) do zones[d.id] = buildZone(d) end
end)

RegisterNetEvent('fister-walls:client:addZone', function(d)
    zones[d.id] = buildZone(d)
end)

RegisterNetEvent('fister-walls:client:removeZone', function(id)
    zones[id] = nil
end)

RegisterNetEvent('fister-walls:client:startCreator', function(label)
    startCreator(label or '')
end)

RegisterNetEvent('fister-walls:client:toggleShow', function()
    showWalls = not showWalls
    notify(showWalls and T('outlines_shown') or T('outlines_hidden'))
end)

RegisterNetEvent('fister-walls:client:toggleBypass', function()
    bypass = not bypass
    notify(bypass and T('bypass_on') or T('bypass_off'))
end)

RegisterNetEvent('fister-walls:client:deleteNearest', function()
    local pc = GetEntityCoords(PlayerPedId())
    local best, bestD
    for _, z in pairs(zones) do
        local d = distToZone(z, pc.x, pc.y)
        if not bestD or d < bestD then best, bestD = z, d end
    end
    if best and bestD <= 10.0 then
        TriggerServerEvent('fister-walls:server:deleteZone', best.id)
    else
        notify(T('none_near', CMD.delete, CMD.list))
    end
end)

CreateThread(function()
    TriggerEvent('chat:addSuggestion', '/' .. CMD.create, T('help_create'), { { name = 'label', help = T('help_label') } })
    TriggerEvent('chat:addSuggestion', '/' .. CMD.delete, T('help_delete'), { { name = 'id', help = T('help_id') } })
    TriggerEvent('chat:addSuggestion', '/' .. CMD.list, T('help_list'))
    TriggerEvent('chat:addSuggestion', '/' .. CMD.show, T('help_show'))
    TriggerEvent('chat:addSuggestion', '/' .. CMD.bypass, T('help_bypass'))
    TriggerServerEvent('fister-walls:server:requestZones')
end)
