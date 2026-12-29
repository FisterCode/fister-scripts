-- Comfort & seizure safety. Only changes this player's own screen.
--  flash  : stops bright full-screen flash effects (taser, explosion flash, celebration/switch flashes)
--  lights : dims the glare of emergency lights near you (the flashing itself is synced by GTA and can't be stopped per player)
--  shake  : stops camera shake (explosions, crashes, gunfire, drunk sway)
--  blur   : stops drunk / high screen effects; the stumbling and slow reactions from those scripts still happen
-- A flash a script draws itself in its own page (some flashbangs do) can't be reached from here.

local FLASH_FX = {
    'Dont_tazeme_bro', 'ExplosionJosh3', 'MP_Celeb_Win', 'MP_Celeb_Win_Out', 'MP_Celeb_Lose', 'MP_Celeb_Lose_Out',
    'SuccessNeutral', 'SuccessMichael', 'SuccessFranklin', 'SuccessTrevor',
    'MinigameTransitionIn', 'MinigameTransitionOut', 'MinigameEndNeutral', 'MinigameEndMichael', 'MinigameEndFranklin', 'MinigameEndTrevor',
    'FocusIn', 'FocusOut', 'SwitchHUDIn', 'SwitchHUDOut', 'SwitchShortNeutralIn', 'SwitchShortNeutralMid',
    'SwitchShortMichaelIn', 'SwitchShortFranklinIn', 'SwitchShortTrevorIn', 'SwitchOpenNeutralFIB5',
    'CamPushInNeutral', 'CamPushInMichael', 'CamPushInFranklin', 'CamPushInTrevor',
    'Rampage', 'RampageOut', 'RaceTurbo', 'BeastLaunch', 'CrossLine', 'CrossLineOut', 'HeistCelebPass', 'HeistCelebEnd',
    'InchPickup', 'MP_SmugglerCheckpoint', 'MP_TransformRaceFlash', 'pennedIn', 'PPFilter',
}

local BLUR_FX = {
    'DrugsMichaelAliensFight', 'DrugsMichaelAliensFightIn', 'DrugsMichaelAliensFightOut',
    'DrugsTrevorClownsFight', 'DrugsTrevorClownsFightIn', 'DrugsTrevorClownsFightOut',
    'DrugsDrivingIn', 'DrugsDrivingOut', 'ChopVision', 'DMT_flight', 'DMT_flight_intro',
    'PeyoteIn', 'PeyoteOut', 'PeyoteEndIn', 'PeyoteEndOut', 'Dont_tazeme_bro',
}

local BLUR_TC = {
    'spectator5', 'spectator6', 'drug_flying_base', 'drug_flying_01', 'drug_flying_02', 'drug_drive_blend01', 'drug_drive_blend02',
    'DRUG_gas_huffin', 'Drunk', 'drug_wobbly', 'Drug_deadman', 'Drug_deadman_blend', 'stoned', 'stoned_cutscene',
    'stoned_monkeys', 'stoned_aliens', 'DrugsMichaelAliensFight01', 'DrugsTrevorClownsFight01',
}
local blurIdx = nil
local function blurIndexes()
    if blurIdx then return blurIdx end
    blurIdx = {}
    for _, name in ipairs(BLUR_TC) do
        local ok, idx = pcall(GetTimecycleModifierIndexByName, name)
        if ok and idx and idx >= 0 then blurIdx[idx] = true end
    end
    return blurIdx
end

local function stopFx(list)
    for i = 1, #list do
        if AnimpostfxIsRunning(list[i]) then AnimpostfxStop(list[i]) end
    end
end

-- effects (checked often so a flash never gets more than a frame or two)
CreateThread(function()
    while true do
        local s = A11y.s
        if s.flash or s.blur or s.shake then
            if s.flash then stopFx(FLASH_FX) end
            if s.blur then
                stopFx(BLUR_FX)
                local idx = blurIndexes()
                local cur = GetTimecycleModifierIndex()
                if cur >= 0 and idx[cur] then ClearTimecycleModifier() end
                local extra = GetExtraTimecycleModifierIndex()
                if extra >= 0 and idx[extra] then ClearExtraTimecycleModifier() end
                SetPedMotionBlur(PlayerPedId(), false)
            end
            if s.shake then
                if IsGameplayCamShaking() then StopGameplayCamShaking(true) end
                if IsCinematicCamShaking() then StopCinematicCamShaking(true) end
                SetGameplayCamShakeAmplitude(0.0)
            end
            Wait(0)
        else
            Wait(500)
        end
    end
end)

-- emergency light glare
local dimmed = false
local function setGlare(on)
    if on == dimmed then return end
    dimmed = on
    local G = Config.Glare
    SetVisualSettingFloat('misc.coronas.intensityScaleGlobal', on and G.softIntensity or G.normalIntensity)
    SetVisualSettingFloat('misc.coronas.sizeScaleGlobal', on and G.softSize or G.normalSize)
end

CreateThread(function()
    while true do
        if not A11y.s.lights then
            setGlare(false)
            Wait(1000)
        else
            local myPos = GetEntityCoords(PlayerPedId())
            local near = false
            for _, veh in ipairs(GetGamePool('CVehicle')) do
                if IsVehicleSirenOn(veh) and #(myPos - GetEntityCoords(veh)) < 120.0 then near = true break end
            end
            setGlare(near)
            Wait(500)
        end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and dimmed then setGlare(false) end
end)
