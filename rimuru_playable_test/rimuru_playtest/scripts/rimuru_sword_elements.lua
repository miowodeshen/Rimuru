local M = {}
M.GEMS = { redgem = "fire", bluegem = "ice", purplegem = "electric", rimuru_dragon_core = "rainbow" }
M.PREFABS = { fire = "redgem", ice = "bluegem", electric = "purplegem", rainbow = "rimuru_dragon_core" }
M.SLASH_RANGE = 74.375 * .6 * .6
M.SLASH_TYPES = { "fire", "ice", "electric" }
M.SLASH_MODES = { "random", "fire", "ice", "electric" }

function M.IsValidSlashMode(mode)
    return mode == "random" or mode == "fire" or mode == "ice"
        or mode == "electric"
end

function M.SelectSlashType(sword)
    local mode = sword ~= nil and sword._rimuru_gem == "rainbow"
        and sword._rimuru_slash_mode or nil
    if mode ~= nil and mode ~= "random" and M.IsValidSlashMode(mode) then
        return mode
    end
    return M.SLASH_TYPES[math.random(#M.SLASH_TYPES)]
end
local active_ice_springs = {}
local MAX_ICE_SPRINGS = 3

local function ValidTarget(owner, target)
    return owner ~= nil and target ~= nil and target:IsValid()
        and target ~= owner and target.components.combat ~= nil
        and target.components.health ~= nil and not target.components.health:IsDead()
        and not target:HasTag("playerghost") and not owner.components.combat:IsAlly(target)
end
M.ValidTarget = ValidTarget

local function IceSpring(owner, target)
    -- Sword slashes can hit many creatures in the same frame. Keep the active
    -- deer ice pools bounded for this shard, regardless of the number of
    -- Rimuru players, and retire the oldest pool before creating a new one.
    for index = #active_ice_springs, 1, -1 do
        if not active_ice_springs[index]:IsValid() then
            table.remove(active_ice_springs, index)
        end
    end
    if #active_ice_springs >= MAX_ICE_SPRINGS then
        active_ice_springs[1]:Remove()
        table.remove(active_ice_springs, 1)
    end
    local spring = SpawnPrefab("rimuru_ice_spring")
    if spring ~= nil then
        spring.Transform:SetPosition(target.Transform:GetWorldPosition())
        spring.owner = owner
        table.insert(active_ice_springs, spring)
    end
end

function M.Apply(owner, target, element, sword, damage_scale)
    if not ValidTarget(owner, target) then return end
    local book = owner.components.rimuru_abilitybook
    local maxmagic = (book ~= nil and book.max_magic or 0) * (damage_scale or 1)
    if element == "fire" then
        if maxmagic > 0 then
            target.components.combat:GetAttacked(owner, maxmagic / 100, sword, "fire")
        end
        if math.random() < .25 and target.components.burnable ~= nil
            and not target.components.burnable:IsBurning() then
            target.components.burnable:Ignite(true, owner)
        end
    elseif element == "ice" then
        if target.components.freezable ~= nil then
            target.components.freezable:AddColdness(3)
            target.components.freezable:SpawnShatterFX()
        end
        IceSpring(owner, target)
    elseif element == "electric" then
        if maxmagic > 0 then
            target.components.combat:GetAttacked(owner, maxmagic / 60, sword, "electric")
        end
        local fx = SpawnPrefab("electricchargedfx")
        if fx ~= nil then fx.Transform:SetPosition(target.Transform:GetWorldPosition()) end
    end
end

function M.OnSwordAttack(sword, owner, target)
    if sword._rimuru_processing_attack or owner == nil
        or not owner:HasTag("rimuru") then return end
    local element = sword._rimuru_gem
    if element == nil then return end
    sword._rimuru_processing_attack = true
    if element == "rainbow" then
        -- The sweep reaches 1.5 times the vanilla melee reach, in a front half-circle.
        local radius = (owner.components.combat.attackrange or 2) * 1.5
        local x, y, z = owner.Transform:GetWorldPosition()
        local forward = owner.Transform:GetRotation() * DEGREES
        for _, ent in ipairs(TheSim:FindEntities(x, y, z, radius,
                { "_combat", "_health" }, { "INLIMBO", "playerghost", "notarget" })) do
            if ent ~= target and ValidTarget(owner, ent) then
                local ex, _, ez = ent.Transform:GetWorldPosition()
                local dx, dz = ex - x, ez - z
                if dx * math.cos(forward) - dz * math.sin(forward) >= 0 then
                    owner.components.combat:DoAttack(ent, sword)
                end
            end
        end
        if math.random() < .7 then
            local kind = M.SelectSlashType(sword)
            local slash = SpawnPrefab("rimuru_sword_slash")
            if slash ~= nil then slash:Launch(owner, sword, kind, forward) end
        end
    else
        M.Apply(owner, target, element, sword)
    end
    sword._rimuru_processing_attack = nil
end

return M
