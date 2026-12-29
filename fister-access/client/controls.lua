-- Controls: tap to sprint and auto-walk. "Tap instead of hold" is the 'held' export in main.lua,
-- used by other scripts for actions you would normally hold a key for.
--
-- How the moving works: faking key presses (SetControlNormal) and forcing sprint animations both
-- proved unreliable in game (stop-start running, auto-walk doing nothing). So while one of these
-- modes is on, we walk the character ourselves with a "go straight" task, pointed where the camera
-- faces (plus W/A/S/D when held), at walk, run or sprint pace. The mouse still steers.

local sprinting, walking = false, false
local stillSince = 0
local driving = false            -- our go-straight task is on the ped
local lastDir, lastSpeed, lastIssue = nil, 0, 0
local GO_STRAIGHT = 2106541073   -- SCRIPT_TASK_GO_STRAIGHT_TO_COORD
local WALK, RUN, SPRINT = 1.0, 2.0, 3.0

local function tip(text) lib.notify({ description = text, type = 'inform', duration = 1600 }) end

local function stopDriving(ped)
    if driving then
        if GetScriptTaskStatus(ped, GO_STRAIGHT) ~= 7 then ClearPedTasks(ped) end
        driving, lastDir, lastSpeed = false, nil, 0
    end
end

local function stopAll(ped, why)
    if walking and why then tip(why) end
    sprinting, walking = false, false
    stopDriving(ped)
end

-- the way to go: camera forward plus whatever W/A/S/D adds (nil = no direction)
local function wantedDir(autoForward)
    local ud, lr = 0.0, 0.0
    if IsControlPressed(0, 32) then ud = ud + 1.0 end
    if IsControlPressed(0, 33) then ud = ud - 1.0 end
    if IsControlPressed(0, 34) then lr = lr - 1.0 end
    if IsControlPressed(0, 35) then lr = lr + 1.0 end
    if autoForward and ud == 0.0 then ud = 1.0 end
    if ud == 0.0 and lr == 0.0 then return nil end
    local h = math.rad(GetGameplayCamRot(2).z)
    local x = -math.sin(h) * ud + math.cos(h) * lr
    local y = math.cos(h) * ud + math.sin(h) * lr
    local len = math.sqrt(x * x + y * y)
    return x / len, y / len
end

local function tired()
    return GetPlayerSprintStaminaRemaining(PlayerId()) >= 99.0   -- this native counts stamina USED
end

-- Tap to sprint: the sprint key toggles running. Holding it still works the normal way.
RegisterCommand('+a11ysprint', function()
    if not A11y.s.sprint then return end
    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) then return end
    sprinting = not sprinting
    stillSince = 0
    if not sprinting and not walking then stopDriving(ped) end
    tip(sprinting and 'Sprinting · tap again to walk' or (walking and 'Auto-walk' or 'Walking'))
end, false)
RegisterCommand('-a11ysprint', function() end, false)
RegisterKeyMapping('+a11ysprint', 'Tap to sprint (accessibility, turn on in /' .. Config.Command .. ')', 'keyboard', 'LSHIFT')

-- Auto-walk: one press and you keep walking where the camera faces. S, the key again,
-- or getting in a car stops it. Tap Shift while auto-walking to auto-run.
RegisterCommand('a11yautowalk', function()
    if not A11y.s.walk then return tip('Turn on Auto-walk in /' .. Config.Command .. ' first') end
    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) then return end
    walking = not walking
    if not walking and not sprinting then stopDriving(ped) end
    tip(walking and 'Auto-walk on · steer with the mouse · S to stop' or 'Auto-walk off')
end, false)
RegisterKeyMapping('a11yautowalk', 'Auto-walk (accessibility, turn on in /' .. Config.Command .. ')', 'keyboard', Config.AutoWalkKey)

A11y.controlsState = function() return { sprinting = sprinting, walking = walking, driving = driving } end   -- simulator

CreateThread(function()
    while true do
        if not (sprinting or walking) then Wait(250) else
            local ped = PlayerPedId()
            if IsPedInAnyVehicle(ped, false) or IsEntityDead(ped) or IsPedRagdoll(ped) or IsPedSwimming(ped)
                or not A11y.s.sprint and sprinting or not A11y.s.walk and walking then
                stopAll(ped, 'Auto-walk off')
            elseif driving and GetScriptTaskStatus(ped, GO_STRAIGHT) == 7 and GetGameTimer() - lastIssue > 600 then
                -- another script gave the ped a task (emote, cuffs, progress bar): get out of the way
                driving, lastDir = false, nil
                stopAll(ped, 'Auto-walk off')
            else
                local now = GetGameTimer()
                if walking and IsControlJustPressed(0, 33) and not IsControlPressed(0, 32) then   -- S
                    walking = false
                    tip('Auto-walk off')
                end
                -- aiming, shooting, jumping, climbing, crouch-stealth: hand control back for now
                local busy = IsControlPressed(0, 25) or IsPedShooting(ped) or IsControlJustPressed(0, 22) or IsPedJumping(ped)
                    or IsPedClimbing(ped) or IsPedFalling(ped) or IsPedGettingIntoAVehicle(ped)
                local x, y = nil, nil
                if not busy and (walking or sprinting) then x, y = wantedDir(walking) end
                if not x then
                    stopDriving(ped)
                    if sprinting and not walking then
                        if stillSince == 0 then stillSince = now end
                        if now - stillSince > 2500 then sprinting = false end   -- stood still: back to normal
                    end
                else
                    stillSince = 0
                    local speed = sprinting and (tired() and RUN or SPRINT) or WALK
                    local turned = not lastDir or (lastDir[1] * x + lastDir[2] * y) < 0.985   -- ~10 degrees
                    if not driving or turned or speed ~= lastSpeed or now - lastIssue > 4000 then
                        local p = GetEntityCoords(ped)
                        TaskGoStraightToCoord(ped, p.x + x * 40.0, p.y + y * 40.0, p.z, speed, -1,
                            math.deg(math.atan(-x, y)), 0.0)
                        driving, lastDir, lastSpeed, lastIssue = true, { x, y }, speed, now
                    end
                end
            end
            Wait(0)
        end
    end
end)
