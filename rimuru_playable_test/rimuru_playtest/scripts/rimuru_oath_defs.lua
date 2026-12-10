-- Pure rules shared by the server and the client. Rank VI is deliberately
-- absent until the user designs its effect.
local LIMITS = {
    [1] = { roster = 5, normal = 3, boss = 0 },
    [2] = { roster = 10, normal = 5, boss = 0 },
    [3] = { roster = 20, normal = 10, boss = 0 },
    [4] = { roster = 30, normal = 15, boss = 1 },
    [5] = { roster = 50, normal = 30, boss = 3 },
}

local COLORS = {
    { 1, 1, 1 }, { 1, .78, .24 }, { .47, .82, 1 }, { .75, .54, 1 },
    { 1, .42, .42 }, { .48, 1, .63 }, { 1, .64, .94 }, { 1, .82, .55 },
}

local WORKERS = { pigman = true, pigguard = true, merm = true,
    mermguard = true, bunnyman = true }
local HOUNDS = { hound = true, firehound = true, icehound = true }
local HONEY = { bee = true, butterfly = true }

local function GetCommands(prefab)
    if WORKERS[prefab] then
        return { "follow", "stay", "chop", "mine", "collect", "recall" }
    elseif HOUNDS[prefab] then
        return { "follow", "stay", "hunt", "recall" }
    elseif HONEY[prefab] then
        return { "follow", "stay", "honey", "recall" }
    end
    return { "follow", "stay", "recall" }
end

local function CanOrder(prefab, order)
    for _, candidate in ipairs(GetCommands(prefab)) do
        if candidate == order then return true end
    end
    return false
end

local function GetLimits(rank)
    return LIMITS[rank]
end

local function CanSummon(rank, bosses, normal, new_boss)
    local limit = LIMITS[rank]
    if limit == nil then return false end
    bosses = bosses + (new_boss and 1 or 0)
    normal = normal + (new_boss and 0 or 1)
    if bosses > limit.boss or normal > limit.normal then return false end
    if rank == 4 then return bosses == 0 or normal == 0 end
    if rank == 5 then return bosses <= 1 or normal == 0 end
    return bosses == 0
end

local function NamingCost(maxhealth)
    if type(maxhealth) ~= "number" or maxhealth <= 0 then return nil end
    return math.max(1, math.ceil(maxhealth / 10))
end

local function SummonCost(maxhealth, wisdom)
    local cost = NamingCost(maxhealth)
    return cost ~= nil and cost / 10 * (wisdom and .1 or 1) or nil
end

local function CleanName(name)
    if type(name) ~= "string" or #name > 72 or name:find("%c") then
        return nil
    end
    name = name:gsub("^%s+", ""):gsub("%s+$", "")
    local units = 0
    for i = 1, #name do
        local byte = name:byte(i)
        if byte < 128 then
            units = units + 1
        elseif byte >= 192 then
            units = units + 2
        elseif i == 1 or name:byte(i - 1) < 128 then
            return nil
        end
    end
    return units > 0 and units <= 24 and name or nil
end

return {
    GetLimits = GetLimits,
    CanSummon = CanSummon,
    NamingCost = NamingCost,
    SummonCost = SummonCost,
    CleanName = CleanName,
    GetCommands = GetCommands,
    CanOrder = CanOrder,
    COLORS = COLORS,
}
