-- Framework-free helpers: works with Qbox, QBCore, ESX, ox_core, ND, or no framework at all.

L = Locales[Config.Locale] or Locales.en
function T(key, ...)
    local s = L[key] or Locales.en[key] or key
    if select('#', ...) > 0 then return s:format(...) end
    return s
end

-- Run fn once, when the player has actually loaded into the city (whatever the framework)
local loadedHandlers, fired = {}, false
function OnPlayerLoaded(fn) loadedHandlers[#loadedHandlers + 1] = fn end

local function fire()
    if fired then return end
    fired = true
    for _, fn in ipairs(loadedHandlers) do CreateThread(fn) end
end

for _, ev in ipairs({
    'QBCore:Client:OnPlayerLoaded',  -- QBCore and Qbox
    'esx:playerLoaded',              -- ESX
    'ox:playerLoaded',               -- ox_core
    'ND:characterLoaded',            -- ND
}) do
    RegisterNetEvent(ev, fire)
end

-- no framework (or one we don't know): first spawn, else once the session has been running a while
AddEventHandler('playerSpawned', function() SetTimeout(3000, fire) end)
CreateThread(function()
    while not NetworkIsSessionStarted() do Wait(500) end
    Wait(60000)
    fire()
end)

-- Server callback without ox_lib
local cbId, cbWait = 0, {}
function ServerCallback(name, ...)
    cbId = cbId + 1
    local id, p = cbId, promise.new()
    cbWait[id] = p
    TriggerServerEvent('fister-keys:cb', name, id, ...)
    SetTimeout(10000, function() if cbWait[id] then cbWait[id] = nil p:resolve(nil) end end)
    return Citizen.Await(p)
end
RegisterNetEvent('fister-keys:cbReply', function(id, result)
    local p = cbWait[id]
    if p then cbWait[id] = nil p:resolve(result) end
end)
