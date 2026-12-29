-- fister-keys client: /keys menu, live key reading, change helper, first-join note.

local isOpen = false
local busy = false          -- true while the player is in GTA's key settings
local lastState = nil

-- every row we check: server binds first, then GTA's own keys
local ALL = {}
local BY_ID = {}
for _, b in ipairs(Config.Binds) do ALL[#ALL + 1] = b end
for _, c in ipairs(Config.GameControls) do ALL[#ALL + 1] = c end
for _, e in ipairs(ALL) do BY_ID[e.id] = e end

local function sendNui(tbl) SendNUIMessage(tbl) end

---------------------------------------------------------------------------
-- Reading keys
---------------------------------------------------------------------------

-- The game can hand back the previous answer when a command has no key.
-- So we "prime" it with two different GTA keys: if the command's answer just
-- copies whatever we primed with both times, it really has no key.
local function readCmd(cmd)
    local hash = joaat(cmd) | 0x80000000
    local p1 = GetControlInstructionalButton(0, 0, true)    -- Next camera (V)
    local a  = GetControlInstructionalButton(0, hash, true)
    local p2 = GetControlInstructionalButton(0, 22, true)   -- Jump (Space)
    local b  = GetControlInstructionalButton(0, hash, true)
    if p1 ~= p2 and a == p1 and b == p2 then return '' end
    return b or ''
end

local function readRaw(e)
    if e.cmd then return readCmd(e.cmd) end
    return GetControlInstructionalButton(0, e.control, true) or ''
end

local function prettyCommand(name)
    if not name or name == '' then return '' end
    local s = tostring(name):gsub('^%+', '')
    s = s:gsub('[_%-]', ' ')
    s = s:gsub('([a-z])([A-Z])', '%1 %2')
    s = (s:gsub('%s+', ' '):gsub('^%s*(.-)%s*$', '%1'))
    if #s > 0 then s = s:sub(1, 1):upper() .. s:sub(2) end
    return s
end

local CONFIG_CMDS = {}
for _, b in ipairs(Config.Binds) do CONFIG_CMDS[b.cmd] = true end

-- only rows whose script is running and whose command really exists
-- (a stopped script or a wrong command name would otherwise show as "not set").
-- With Config.AutoFind, every other command that has a key is added too (locked scripts included).
local function activeRows()
    local registered, list = {}, GetRegisteredCommands() or {}
    for _, c in ipairs(list) do registered[c.name] = true end

    local rows = {}
    for _, e in ipairs(ALL) do
        if e.control then
            rows[#rows + 1] = e
        elseif (not e.script or GetResourceState(e.script) == 'started') and registered[e.cmd] then
            rows[#rows + 1] = e
        end
    end

    if Config.AutoFind then
        local ignore = {}
        for _, r in ipairs(Config.AutoIgnore or {}) do ignore[r] = true end
        for _, c in ipairs(list) do
            local name, res = c.name, c.resource or ''
            -- skip key-up halves (-cmd), secondary binds (~!+cmd), our list, ignored scripts
            if not CONFIG_CMDS[name] and not name:find('^[%-~]') and not ignore[res] then
                local raw = readCmd(name)
                if raw ~= '' then
                    local e = BY_ID['auto:' .. name]
                    if not e then
                        e = {
                            id = 'auto:' .. name, cmd = name, auto = true,
                            label = prettyCommand(name), group = 'other', script = res ~= '' and res or nil,
                            ctx = (Config.AutoCtx or {})[res] or 'place',
                            share = 'res:' .. res,  -- one script's own keys never clash with each other
                            setting = res ~= '' and T('the_line', res) or nil,
                        }
                        BY_ID[e.id] = e
                    end
                    rows[#rows + 1] = e
                end
            end
        end
    end
    return rows
end

local reported = {}
local function getState()
    local state = BuildKeyState(activeRows(), readRaw, KeyLabel)
    lastState = state

    -- tell the server about key codes we can't name yet (once each per session)
    local fresh = {}
    for _, code in ipairs(state.unknownCodes) do
        if code:match('^b_%d+$') and not reported[code] then
            reported[code] = true
            fresh[#fresh + 1] = code
        end
    end
    if #fresh > 0 then TriggerServerEvent('fister-keys:server:unknownCodes', fresh) end

    return state
end

local function suggestFor(state)
    local out = {}
    for _, k in ipairs(Config.SuggestKeys) do
        if not state.used[k] then out[#out + 1] = k end
    end
    return out
end

local function findRow(state, id)
    for _, r in ipairs(state.entries) do
        if r.id == id then return r end
    end
end

---------------------------------------------------------------------------
-- Menu
---------------------------------------------------------------------------

local function openMenu()
    if busy then return end
    local state = getState()
    isOpen = true
    SetNuiFocus(true, true)
    sendNui({ action = 'open', state = state, groups = Config.Groups, suggest = suggestFor(state),
              brand = Config.Brand, command = Config.Command, ui = L.ui or Locales.en.ui })
end

local function closeMenu()
    isOpen = false
    SetNuiFocus(false, false)
    sendNui({ action = 'close' })
end

RegisterCommand(Config.Command, function()
    if isOpen then closeMenu() else openMenu() end
end, false)
TriggerEvent('chat:addSuggestion', '/' .. Config.Command, T('suggestion'))

RegisterNUICallback('close', function(_, cb)
    closeMenu()
    cb(1)
end)

---------------------------------------------------------------------------
-- Changing a key: open GTA's key settings, watch for the new key
---------------------------------------------------------------------------

local function watchForChange(entry, onDone)
    local before = readRaw(entry)
    local startedAt = GetGameTimer()

    CreateThread(function()
        local waited = 0
        while not IsPauseMenuActive() and waited < 1500 do
            Wait(100)
            waited = waited + 100
        end
        if not IsPauseMenuActive() then
            onDone(false, before, before, 'nomenu')
            return
        end

        while IsPauseMenuActive() do
            if GetGameTimer() - startedAt >= 5 * 60 * 1000 then
                onDone(false, before, readRaw(entry), 'timeout')
                return
            end
            Wait(250)
        end

        Wait(300)
        local after = readRaw(entry)
        onDone(after ~= before, before, after, 'closed')
    end)
end

local function openKeySettings()
    -- straight to Settings > Key Bindings; fall back to the normal pause menu
    ActivateFrontendMenu(`FE_MENU_VERSION_LANDING_KEYMAPPING_MENU`, false, -1)
    SetTimeout(600, function()
        if not IsPauseMenuActive() then
            ActivateFrontendMenu(`FE_MENU_VERSION_SP_PAUSE`, false, -1)
        end
    end)
end

RegisterNUICallback('change', function(data, cb)
    cb(1)
    local entry = data and BY_ID[data.id]
    if not entry or not entry.cmd or busy then return end

    local state = lastState or getState()
    local row = findRow(state, entry.id) or { label = entry.label, clashWith = {} }

    busy = true
    isOpen = false
    SetNuiFocus(false, false)
    sendNui({ action = 'close' })
    sendNui({
        action = 'helper',
        entry = { label = row.label, key = row.key, clashWith = row.clashWith, script = entry.script },
        settingsName = entry.setting or entry.label,
        suggest = suggestFor(state),
    })

    openKeySettings()

    watchForChange(entry, function(changed, _, _, why)
        busy = false
        sendNui({ action = 'helperHide' })

        local newState = getState()
        local newRow = findRow(newState, entry.id) or {}
        local key = newRow.key

        if why == 'nomenu' then
            sendNui({ action = 'toast', ok = false, key = '?', title = T('no_settings'), text = T('no_settings_txt') })
            return
        end

        if not changed then
            sendNui({ action = 'toast', ok = false, key = key or '-', title = T('no_change'),
                text = key and T('still_on', entry.label, key) or T('still_none', entry.label) })
        elseif newRow.status == 'clash' then
            sendNui({ action = 'toast', ok = false, key = key or '-', title = T('now_on', entry.label, key or '?'),
                text = T('but_clash', table.concat(newRow.clashWith, ', ')) })
        else
            sendNui({ action = 'toast', ok = true, key = key or '-', title = T('now_on', entry.label, key or '?'),
                text = T('no_clash') })
        end

        -- back to the menu so they can carry on
        Wait(400)
        openMenu()
    end)
end)

---------------------------------------------------------------------------
-- Key names staff have added with /keyname
---------------------------------------------------------------------------

RegisterNetEvent('fister-keys:client:learned', function(map)
    KeyLabelOverride(map)
end)

CreateThread(function()
    while not NetworkIsSessionStarted() do Wait(500) end
    KeyLabelOverride(ServerCallback('getLearned'))
end)

---------------------------------------------------------------------------
-- First-join note (once ever, or again whenever keys clash)
---------------------------------------------------------------------------

OnPlayerLoaded(function()
    if not Config.FirstJoinNote then return end
    Wait(Config.FirstJoinDelay)

    local seen = GetResourceKvpInt('fister_keys_seen')
    local clash = getState().counts.clash or 0
    if seen == 1 and clash == 0 then return end

    local parts = {}
    if seen == 0 then parts[#parts + 1] = T('first_all', Config.Command) end
    if clash > 0 then parts[#parts + 1] = T('first_clash', clash, Config.Command) end

    SetResourceKvpInt('fister_keys_seen', 1)
    sendNui({ action = 'first', text = table.concat(parts, ' '), ui = L.ui or Locales.en.ui })
end)

---------------------------------------------------------------------------
-- For other scripts
---------------------------------------------------------------------------

-- exports['fister-keys']:GetKeyList() -> { { id, label, group, key, status }, ... }
exports('GetKeyList', function()
    local state = getState()
    local out = {}
    for _, r in ipairs(state.entries) do
        if r.group ~= 'game' then
            out[#out + 1] = { id = r.id, label = r.label, group = r.group, key = r.key, status = r.status }
        end
    end
    return out
end)

-- exports['fister-keys']:Open()
exports('Open', openMenu)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and isOpen then SetNuiFocus(false, false) end
end)
