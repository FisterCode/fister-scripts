-- Deaf / HoH tag above players who switched it on. Everyone sees it; no names are shown.

local shown = false

CreateThread(function()
    while true do
        local me = PlayerPedId()
        local myPos = GetEntityCoords(me)
        local list, n = {}, 0
        for _, pid in ipairs(GetActivePlayers()) do
            if pid ~= PlayerId() then
                local sid = GetPlayerServerId(pid)
                local kind = Player(sid).state.a11yTag
                if kind then
                    local ped = GetPlayerPed(pid)
                    if ped ~= 0 and IsEntityVisible(ped) then
                        local pos = GetPedBoneCoords(ped, 31086, 0.0, 0.0, 0.0)   -- head
                        local d = #(myPos - pos)
                        if d < Config.TagRange and HasEntityClearLosToEntity(me, ped, 17) then
                            local onScreen, sx, sy = GetScreenCoordFromWorldCoord(pos.x, pos.y, pos.z + 0.42)
                            if onScreen then
                                n = n + 1
                                list[n] = { id = sid, x = sx, y = sy, k = kind, s = math.max(0.6, 1.0 - d / 60.0) }
                            end
                        end
                    end
                end
            end
        end
        -- test tag on yourself (/soundtest tag) so you can see what others see
        if A11y.selfTag then
            local pos = GetPedBoneCoords(me, 31086, 0.0, 0.0, 0.0)
            local onScreen, sx, sy = GetScreenCoordFromWorldCoord(pos.x, pos.y, pos.z + 0.42)
            if onScreen then n = n + 1 list[n] = { id = -1, x = sx, y = sy, k = A11y.s.tagKind or 'deaf', s = 1.0 } end
        end
        if n > 0 then
            A11y.ui({ type = 'tags', tags = list })
            shown = true
            Wait(0)
        else
            if shown then A11y.ui({ type = 'tags', tags = {} }) shown = false end
            Wait(400)
        end
    end
end)
