Config = {}

-- 'auto' finds Qbox, QBCore, ESX, ox_core or ND_Core. Or set one: 'qbx', 'qb', 'esx', 'ox', 'nd', 'none'.
-- Without a framework, settings are saved to the player's license (one set per player).
Config.Framework = 'auto'

-- The command that opens the menu, and the name shown at the top of it
Config.Command = 'access'
Config.ServerName = ''          -- e.g. 'MY CITY' shows "MY CITY · /ACCESS"; empty shows just "/ACCESS"

-- Every setting a player can change, with its default. Everything starts off.
Config.Defaults = {
    size   = 0,        -- 0 normal, 1 large, 2 extra large (this menu and pages that support it)
    cb     = 0,        -- colour-blind colours: 0 off, 1 red/green, 2 blue/yellow
    dys    = false,    -- dyslexia-friendly font
    hc     = false,    -- high contrast
    tag    = false,    -- deaf / HoH tag above me
    tagKind = 'deaf',  -- 'deaf' or 'hoh'
    talk   = false,    -- talking indicator (radio + nearby)
    alerts = false,    -- sound alerts on screen
    flash  = false,    -- flash protection
    lights = false,    -- soften emergency lights
    shake  = false,    -- no camera shake
    blur   = false,    -- no drunk / high blur
    sprint = false,    -- tap to sprint
    walk   = false,    -- auto-walk key
    tap    = false,    -- tap instead of hold (scripts that use the 'held' export)
}

Config.TagRange    = 25.0   -- metres: how far away other players see the deaf tag
Config.TagHint     = 'TYPE OR /ME'   -- second half of the tag ("DEAF · TYPE OR /ME"); '' for none
Config.TalkRange   = 15.0   -- metres: "Nearby: someone on your left is talking"
Config.NearbyNames = false  -- false: nearby talkers show as "someone on your left" (no names, no metagaming).
                            -- Radio talkers always show their character name (on your own channel only).
Config.AutoWalkKey = 'EQUALS'  -- default key; players can rebind it in Settings > Key Bindings > FiveM

-- Radio talkers from these jobs (on duty) show as title + surname, e.g. "Ofc. Reed".
-- Qbox / QBCore jobs with type = 'leo' count as police too.
Config.RadioTitles = { police = 'Ofc.', sheriff = 'Dep.', bcso = 'Dep.', sasp = 'Tpr.' }

-- Sound alerts: how far away each sound is picked up (metres)
Config.Ranges = {
    police = 140.0,  -- police sirens
    ems    = 140.0,  -- ambulance / fire sirens
    gun    = 90.0,   -- gunshots
    horn   = 40.0,   -- car horns
    alarm  = 60.0,   -- car alarms
}

-- Sirens on these models count as EMS / fire (red). Every other siren is police (red/blue).
Config.EmsModels = {
    'ambulance', 'firetruk', 'lguard',   -- add your custom EMS / fire spawn names here
}

-- Siren scripts that mute GTA's own siren and play their own tones share them in a vehicle state bag.
-- List those state bag names here so their sirens count too (use /sirenpeek next to a car to check).
-- 'nnSiren' is NANO's police siren console.
Config.SirenStateBags = { 'nnSiren' }
-- Vehicles with any of these state bags count as fire / EMS (for example a fire job marking its trucks)
Config.EmsStateBags = { 'fireRig' }

-- "Soften emergency lights" turns the light glare down, then back to these values. Leave at 1.0 unless your
-- graphics mod changes misc.coronas.intensityScaleGlobal / sizeScaleGlobal in visualsettings.dat.
Config.Glare = { normalIntensity = 1.0, normalSize = 1.0, softIntensity = 0.35, softSize = 0.6 }

-- Police jobs (used by the framework bridge)
Config.PoliceJobs = { police = true, sheriff = true, bcso = true, sasp = true }
