-- fister-access client: settings, the /access menu, and exports other scripts can read.

A11y = { s = {}, ready = false, menu = false, name = '' }
for k, v in pairs(Config.Defaults) do A11y.s[k] = v end

local function ui(msg) SendNUIMessage(msg) end
A11y.ui = ui

local function apply()
    ui({ type = 'settings', settings = A11y.s, tagHint = Config.TagHint })
    TriggerEvent('fister-access:changed', A11y.s)
end

local function resetToDefaults()
    for k, v in pairs(Config.Defaults) do A11y.s[k] = v end
    A11y.ready, A11y.name = false, ''
    apply()
end

-- Load this character's settings. Before a character is picked the server answers nil, so keep asking
-- (any framework, or none, works this way without needing its "loaded" event).
local loading = false
function A11y.load()
    if loading then return end
    loading = true
    CreateThread(function()
        for _ = 1, 600 do   -- up to 30 minutes in character select
            local ok, r = pcall(function() return lib.callback.await('fister-access:load', false) end)
            if ok and type(r) == 'table' and type(r.settings) == 'table' then
                for k, v in pairs(r.settings) do
                    if Config.Defaults[k] ~= nil and type(v) == type(Config.Defaults[k]) then A11y.s[k] = v end
                end
                A11y.name = r.name or ''
                A11y.ready = true
                apply()
                break
            end
            Wait(3000)
        end
        loading = false
    end)
end

-- character picked (each framework's own event, so it's instant) ...
AddEventHandler('QBCore:Client:OnPlayerLoaded', function() SetTimeout(1000, A11y.load) end)
RegisterNetEvent('qbx_core:client:playerLoaded', function() SetTimeout(1000, A11y.load) end)
RegisterNetEvent('esx:playerLoaded', function() SetTimeout(1000, A11y.load) end)
RegisterNetEvent('ox:playerLoaded', function() SetTimeout(1000, A11y.load) end)
RegisterNetEvent('ND:characterLoaded', function() SetTimeout(1000, A11y.load) end)
-- ... and on joining / resource restart, ask until there is a character
CreateThread(function()
    while not NetworkIsSessionStarted() do Wait(500) end
    Wait(1500)
    A11y.load()
end)

-- back to character select: everything off until the next character loads
local function loggedOut()
    resetToDefaults()
    TriggerServerEvent('fister-access:loggedOut')
end
RegisterNetEvent('qbx_core:client:playerLoggedOut', loggedOut)
RegisterNetEvent('QBCore:Client:OnPlayerUnload', loggedOut)
RegisterNetEvent('esx:onPlayerLogout', loggedOut)
RegisterNetEvent('ox:playerLogout', loggedOut)
RegisterNetEvent('ND:characterUnloaded', loggedOut)

-- ───────── menu ─────────

local function keyLabel()
    -- the key the player has bound to auto-walk (they may have changed it)
    local ok, k = pcall(GetControlInstructionalButton, 0, joaat('a11yautowalk') | 0x80000000, true)
    if ok and type(k) == 'string' and k:sub(1, 2) == 't_' then return k:sub(3) end
    return Config.AutoWalkKey == 'EQUALS' and '=' or Config.AutoWalkKey
end

local function openMenu()
    if A11y.menu then return end
    A11y.menu = true
    SetNuiFocus(true, true)
    ui({ type = 'open', settings = A11y.s, defaults = Config.Defaults, name = A11y.name ~= '' and A11y.name or 'this character',
         saved = A11y.ready, server = Config.ServerName, command = Config.Command, walkKey = keyLabel() })
end

local function closeMenu()
    A11y.menu = false
    SetNuiFocus(false, false)
    ui({ type = 'close' })
end

RegisterCommand(Config.Command, openMenu, false)
TriggerEvent('chat:addSuggestion', '/' .. Config.Command, 'Accessibility & comfort settings (text size, deaf tag, sound alerts, flash protection...)')
exports('open', openMenu)

RegisterNUICallback('close', function(_, cb) closeMenu() cb(1) end)

RegisterNUICallback('save', function(data, cb)
    local s = data and data.settings
    if type(s) ~= 'table' then return cb({ ok = false }) end
    -- use the new settings straight away, even if saving fails (they last until you leave)
    for k, def in pairs(Config.Defaults) do
        if s[k] ~= nil and type(s[k]) == type(def) then A11y.s[k] = s[k] end
    end
    apply()
    local ok, saved = pcall(function() return lib.callback.await('fister-access:save', false, A11y.s) end)
    cb({ ok = ok and saved == true })
end)

-- ───────── exports for other scripts ─────────

exports('get', function(key) if key then return A11y.s[key] end return A11y.s end)
exports('isOn', function(key) return A11y.s[key] == true end)

-- Held-key helper. With "tap instead of hold" on, one tap starts the action and the next tap stops it.
-- Use: if exports['fister-access']:held('hose', 0, 24, true) then ... end   (call it every frame while it can be used)
local latched, polled = {}, {}
exports('held', function(id, group, control, disabled)
    local pressed = disabled and IsDisabledControlPressed(group, control) or IsControlPressed(group, control)
    if not A11y.s.tap then latched[id] = nil return pressed end
    local now = GetGameTimer()
    if polled[id] and now - polled[id] > 1000 then latched[id] = nil end   -- not asked for a second (dropped the tool, left the car): stop
    polled[id] = now
    local just = disabled and IsDisabledControlJustPressed(group, control) or IsControlJustPressed(group, control)
    if just then latched[id] = not latched[id] end
    return latched[id] == true
end)
exports('releaseHeld', function(id) latched[id] = nil end)

RegisterNUICallback('test', function(data, cb)
    closeMenu()
    local cmd = (tostring(data and data.cmd or 'all'):gsub('[^%w%- ]', ''))
    SetTimeout(300, function() ExecuteCommand('soundtest ' .. cmd) end)
    cb(1)
end)

-- other resources' pages ask for the settings through a11y.js
RegisterNUICallback('get', function(_, cb) cb(A11y.s) end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and A11y.menu then SetNuiFocus(false, false) end
end)
