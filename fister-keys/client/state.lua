-- Pure Lua: works out each bind's key, and which binds clash. No natives in here (so it can be tested offline).

-- 'place' = only works in one spot or moment (a menu, a job, a minigame): never counted as a clash
local function contextsOverlap(a, b)
    if a == 'place' or b == 'place' then return false end
    return a == 'any' or b == 'any' or a == b
end

local function addClash(row, otherLabel)
    if otherLabel == nil then return end
    row._seen = row._seen or {}
    if not row._seen[otherLabel] then
        row._seen[otherLabel] = true
        row.clashWith[#row.clashWith + 1] = otherLabel
    end
end

--- entries: Config.Binds + Config.GameControls rows; readRaw(entry) -> key code; labelFn(raw) -> label, known
function BuildKeyState(entries, readRaw, labelFn)
    local state = {
        entries      = {},
        counts       = { ok = 0, clash = 0, unset = 0 },
        unknownCodes = {},
        used         = {},
    }

    local n           = #entries
    local isControl   = {}
    local shares      = {}
    local byRaw       = {}
    local seenUnknown = {}

    for i = 1, n do
        local e   = entries[i]
        local ctx = e.ctx or 'any'
        local raw = readRaw(e)
        local label, known = labelFn(raw)
        known = known and true or false

        state.entries[i] = {
            id = e.id, label = e.label, group = e.group, script = e.script, setting = e.setting,
            ctx = ctx, key = label, raw = raw, known = known, status = 'unset', clashWith = {},
        }

        isControl[i] = e.control ~= nil
        shares[i]    = e.share

        if not known and type(raw) == 'string' and raw ~= '' and not seenUnknown[raw] then
            seenUnknown[raw] = true
            state.unknownCodes[#state.unknownCodes + 1] = raw
        end
        if label ~= nil then state.used[label] = true end

        -- same code = same key, even when we can't name it yet
        if label ~= nil and type(raw) == 'string' and raw ~= '' then
            local list = byRaw[raw]
            if list then list[#list + 1] = i else byRaw[raw] = { i } end
        end
    end

    for _, list in pairs(byRaw) do
        local m = #list
        if m > 1 then
            for a = 1, m - 1 do
                local ia = list[a]
                local ra = state.entries[ia]
                for b = a + 1, m do
                    local ib = list[b]
                    local rb = state.entries[ib]
                    if not (isControl[ia] and isControl[ib]) then
                        local sameShare = shares[ia] ~= nil and shares[ia] == shares[ib]
                        if not sameShare and contextsOverlap(ra.ctx, rb.ctx) then
                            addClash(ra, rb.label)
                            addClash(rb, ra.label)
                        end
                    end
                end
            end
        end
    end

    for i = 1, n do
        local row = state.entries[i]
        row._seen = nil
        if isControl[i] then
            row.status = 'ok'          -- GTA keys are never "wrong", but still list who they clash with
        elseif row.key == nil then
            row.status = 'unset'
        elseif #row.clashWith > 0 then
            row.status = 'clash'
        else
            row.status = 'ok'
        end
        if not isControl[i] then
            state.counts[row.status] = state.counts[row.status] + 1
        end
    end

    return state
end
