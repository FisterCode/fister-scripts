-- Framework bridge (server). Works with Qbox, QBCore, ESX, ox_core and ND_Core, or none.
-- Everything the script needs from a framework goes through here; set Config.Framework to force one.
FB = {}

local function started(res) return GetResourceState(res) == 'started' end
local function try(fn, ...) local ok, a, b = pcall(fn, ...) if ok then return a, b end end

local function detect()
    if Config.Framework and Config.Framework ~= 'auto' then return Config.Framework end
    for _, f in ipairs({ { 'qbx', 'qbx_core' }, { 'qb', 'qb-core' }, { 'esx', 'es_extended' }, { 'ox', 'ox_core' }, { 'nd', 'ND_Core' } }) do
        if started(f[2]) then return f[1] end
    end
    return 'none'
end
CreateThread(function() Wait(0); FB.fw = detect(); print(('[%s] framework: %s'):format(GetCurrentResourceName(), FB.fw)) end)

local QB, ESX
local function qb() if not QB then QB = try(function() return exports['qb-core']:GetCoreObject() end) end return QB end
local function esx() if not ESX then ESX = try(function() return exports.es_extended:getSharedObject() end) end return ESX end

function FB.player(src)
    FB.fw = FB.fw or detect()
    if FB.fw == 'qbx' then return try(function() return exports.qbx_core:GetPlayer(src) end)
    elseif FB.fw == 'qb' then local c = qb() return c and try(function() return c.Functions.GetPlayer(src) end)
    elseif FB.fw == 'esx' then local c = esx() return c and try(function() return c.GetPlayerFromId(src) end)
    elseif FB.fw == 'ox' then return try(function() return exports.ox_core:GetPlayer(src) end)
    elseif FB.fw == 'nd' then return try(function() return exports.ND_Core:getPlayer(src) end)
    end
end

-- the character's id (used to save progress). Without a framework: the player's license.
function FB.id(src)
    local p = FB.player(src)
    if p then
        if FB.fw == 'qbx' or FB.fw == 'qb' then return p.PlayerData and p.PlayerData.citizenid
        elseif FB.fw == 'esx' then return p.identifier
        elseif FB.fw == 'ox' then local id = p.stateId or p.charId return id and tostring(id)
        elseif FB.fw == 'nd' then return p.id and tostring(p.id) end
    end
    if FB.fw == 'none' then return GetPlayerIdentifierByType(src, 'license') end
end

-- "Jane Doe"
function FB.name(src)
    local p = FB.player(src)
    if p then
        if FB.fw == 'qbx' or FB.fw == 'qb' then
            local ci = p.PlayerData and p.PlayerData.charinfo
            if ci then return ('%s %s'):format(ci.firstname or '', ci.lastname or '') end
        elseif FB.fw == 'esx' then return try(function() return p.getName() end) or p.name
        elseif FB.fw == 'ox' or FB.fw == 'nd' then
            local fn, ln = p.firstName or p.firstname, p.lastName or p.lastname
            if fn then return fn .. ' ' .. (ln or '') end
        end
    end
    return GetPlayerName(src) or 'Unknown'
end

-- money: account is 'cash' or 'bank'. Without a supported framework, cash is the ox_inventory 'money' item.
local function account(acc) if FB.fw == 'esx' and acc == 'cash' then return 'money' end return acc end
local function cashItem() return GetResourceState('ox_inventory') == 'started' and Config.CashItem or nil end
function FB.addMoney(src, acc, amount, reason)
    if amount <= 0 then return true end
    local p = FB.player(src)
    if p and (FB.fw == 'qbx' or FB.fw == 'qb') then return p.Functions.AddMoney(acc, amount, reason) end
    if p and FB.fw == 'esx' then p.addAccountMoney(account(acc), amount, reason) return true end
    if p and FB.fw == 'nd' then return try(function() return p.addMoney(acc, amount, reason) end) end
    local item = cashItem()
    return item and exports.ox_inventory:AddItem(src, item, amount) and true or false
end
function FB.removeMoney(src, acc, amount, reason)
    if amount <= 0 then return true end
    local p = FB.player(src)
    if p and (FB.fw == 'qbx' or FB.fw == 'qb') then return p.Functions.RemoveMoney(acc, amount, reason) end
    if p and FB.fw == 'esx' then
        local a = p.getAccount(account(acc)); if not a or a.money < amount then return false end
        p.removeAccountMoney(account(acc), amount, reason) return true
    end
    if p and FB.fw == 'nd' then return try(function() return p.deductMoney(acc, amount, reason) end) or false end
    local item = cashItem()
    if not item or (exports.ox_inventory:Search(src, 'count', item) or 0) < amount then return false end
    return exports.ox_inventory:RemoveItem(src, item, amount) and true or false
end

-- job name and whether on duty
function FB.job(src)
    local p = FB.player(src)
    if not p then return nil end
    if FB.fw == 'qbx' or FB.fw == 'qb' then local j = p.PlayerData and p.PlayerData.job return j and j.name, j and j.onduty ~= false end
    if FB.fw == 'esx' then return p.job and p.job.name, true end
    if FB.fw == 'nd' then return p.job, true end
    if FB.fw == 'ox' then for name in pairs(Config.PoliceJobs or {}) do if try(function() return p.getGroup(name) end) then return name, true end end end
end
function FB.isPolice(src)
    local name, duty = FB.job(src)
    return name ~= nil and Config.PoliceJobs[name] ~= nil and duty ~= false
end

-- keys for a hired vehicle
function FB.giveKeys(src, veh, plate)
    if Config.GiveKeys then return pcall(Config.GiveKeys, src, veh, plate) end
    if started('qbx_vehiclekeys') then pcall(function() exports.qbx_vehiclekeys:GiveKeys(src, veh, true) end) end
    TriggerClientEvent('vehiclekeys:client:SetOwner', src, plate)
end
