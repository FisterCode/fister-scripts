-- Talking indicator: who is talking on your radio channel, and who is talking near you.
-- Radio needs pma-voice. "Nearby" works with any FiveM (Mumble) voice: pma-voice, mumble-voip and others.
-- TeamSpeak-based voice (SaltyChat, TokoVOIP) isn't visible to the game, so it can't be shown. Nothing is transcribed.

local radio = {}       -- server id -> true while talking on radio
local names = {}       -- server id -> name
local asking = {}
local channel = 0
local fake = nil
local WHERE = {
    front = 'ahead of you', ['front-right'] = 'ahead on your right', right = 'on your right', ['behind-right'] = 'behind you on the right',
    behind = 'behind you', ['behind-left'] = 'behind you on the left', left = 'on your left', ['front-left'] = 'ahead on your left',
}

local myId = GetPlayerServerId(PlayerId())
RegisterNetEvent('pma-voice:setTalkingOnRadio', function(src, on)
    if src == myId then return end   -- not yourself
    radio[src] = on or nil
end)
-- a new channel (or none): whoever was talking on the old one isn't any more
RegisterNetEvent('pma-voice:clSetPlayerRadio', function(ch)
    local new = tonumber(ch) or 0
    if new ~= channel then radio = {} end
    channel = new
end)
RegisterNetEvent('pma-voice:removePlayerFromRadio', function(src) radio[src] = nil end)
-- players who left
AddEventHandler('onPlayerDropped', function(src) radio[tonumber(src) or -1] = nil end)

local function nameOf(sid)
    if names[sid] then return names[sid] end
    if not asking[sid] then
        asking[sid] = true
        CreateThread(function()
            local ok, res = pcall(function() return lib.callback.await('fister-access:names', false, { sid }) end)
            if ok and res and res[tostring(sid)] then names[sid] = res[tostring(sid)] end
            SetTimeout(60000, function() asking[sid] = nil end)
        end)
    end
    return 'Someone'
end

-- names can change (new character), so forget them now and then
CreateThread(function() while true do Wait(600000) names = {} end end)

local function fmtChannel(ch)
    if not ch or ch == 0 then return nil end
    if ch % 1 == 0 then return tostring(math.floor(ch)) end
    return ('%.2f'):format(ch):gsub('0+$', '')
end

function A11y.fakeTalk(ms)
    fake = GetGameTimer() + ms
end

local shown = false
CreateThread(function()
    while true do
        local now = GetGameTimer()
        local data = nil
        if fake and now < fake then
            data = { ch = '1', radio = { 'Ofc. Reed' }, near = { Config.NearbyNames and 'Jo Carter' or 'Someone on your left' } }
        elseif A11y.s.talk then
            local r, nearby = {}, {}
            local ch = tonumber(LocalPlayer.state.radioChannel) or channel
            if ch == 0 then radio = {} end
            for sid in pairs(radio) do r[#r + 1] = nameOf(sid) end   -- far away people on the channel count too
            local me = PlayerPedId()
            local myPos = GetEntityCoords(me)
            for _, pid in ipairs(GetActivePlayers()) do
                if pid ~= PlayerId() and NetworkIsPlayerTalking(pid) then
                    local sid = GetPlayerServerId(pid)
                    local ped = GetPlayerPed(pid)
                    if not radio[sid] and ped ~= 0 and #(myPos - GetEntityCoords(ped)) < Config.TalkRange then
                        if Config.NearbyNames then
                            nearby[#nearby + 1] = nameOf(sid)
                        else
                            local sec = A11y.sectorOf(A11y.relAngle(GetEntityCoords(ped)))
                            nearby[#nearby + 1] = 'Someone ' .. (WHERE[sec[1]] or 'nearby')
                        end
                    end
                end
            end
            if #r > 0 or #nearby > 0 then
                data = { ch = fmtChannel(ch) or '', radio = r, near = nearby }
            end
        end
        if data then
            A11y.ui({ type = 'talk', talk = data })
            shown = true
        elseif shown then
            A11y.ui({ type = 'talk', talk = false })
            shown = false
        end
        Wait(200)
    end
end)
