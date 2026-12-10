-- Eighteen rank tags can push a player past DST's 63 replicated-tag limit
-- when another mod adds character tags. Keep the same per-rank semantics in
-- one replicated integer instead.
local GROUP_OFFSET = { predator = 0, sage = 6, stomach = 12, oath = 18 }

local function GetBit(skill)
    local group, rank = skill:match("^rimuru_skill_(predator)_(%d)$")
    if group == nil then group, rank = skill:match("^rimuru_skill_(sage)_(%d)$") end
    if group == nil then group, rank = skill:match("^rimuru_skill_(stomach)_(%d)$") end
    if group == nil then group, rank = skill:match("^rimuru_skill_(oath)_(%d)$") end
    rank = tonumber(rank)
    return group ~= nil and rank ~= nil and rank >= 1 and rank <= 6
        and 2 ^ (GROUP_OFFSET[group] + rank - 1) or nil
end

local function Has(inst, skill)
    if inst == nil then return false end
    local bit = GetBit(skill)
    local net = inst._rimuru_skill_mask
    if bit == nil or net == nil then return inst:HasTag(skill) end
    return math.floor(net:value() / bit) % 2 == 1
end

local function Set(inst, skill, enabled)
    local bit = GetBit(skill)
    local net = inst ~= nil and inst._rimuru_skill_mask or nil
    if bit == nil or net == nil then return false end
    local mask = net:value()
    local active = math.floor(mask / bit) % 2 == 1
    if active ~= enabled then
        net:set(mask + (enabled and bit or -bit))
    end
    -- Clear legacy rank tags left by an older save or character snapshot.
    if inst:HasTag(skill) then inst:RemoveTag(skill) end
    return not active and enabled
end

return { Has = Has, Set = Set }
