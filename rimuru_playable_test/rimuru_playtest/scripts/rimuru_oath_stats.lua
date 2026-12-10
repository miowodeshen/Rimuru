local M = {}

local function FinitePositive(value)
    return type(value) == "number" and value == value
        and value > 0 and value < math.huge
end

function M.Capture(creature)
    local health = creature.components.health
    local combat = creature.components.combat
    local locomotor = creature.components.locomotor
    return {
        stat_schema = 1,
        base_health = health.maxhealth,
        base_damage = combat ~= nil and combat.defaultdamage or nil,
        base_speed = locomotor ~= nil and locomotor.runspeed or nil,
    }
end

function M.NormalizeEntry(entry, creature)
    if entry == nil then return false end
    local migrated = entry.stat_schema ~= 1
    if migrated then
        local original = FinitePositive(entry.base_health) and entry.base_health
            or FinitePositive(entry.maxhealth) and entry.maxhealth
            or creature ~= nil and creature.components.health ~= nil
                and creature.components.health.maxhealth or nil
        if not FinitePositive(original) then return false end
        entry.base_health = original
        entry.maxhealth = original * 3
        local saved_health = entry.record ~= nil and entry.record.data ~= nil
            and entry.record.data.health or nil
        if saved_health ~= nil then
            saved_health.health = math.min(entry.maxhealth,
                math.max(0, (saved_health.health or original) * 3))
            saved_health.maxhealth = entry.maxhealth
        end
        entry.stat_schema = 1
    end
    if creature ~= nil and creature.components ~= nil then
        local combat = creature.components.combat
        if entry.base_damage == nil and combat ~= nil then
            entry.base_damage = combat.defaultdamage
        end
        local locomotor = creature.components.locomotor
        if entry.base_speed == nil and locomotor ~= nil then
            entry.base_speed = locomotor.runspeed
        end
    end
    return migrated
end

function M.Apply(creature, entry)
    if creature == nil or entry == nil or not FinitePositive(entry.maxhealth) then
        return false
    end
    local health = creature.components.health
    if health ~= nil and health.SetMaxHealth ~= nil then
        local old_max = health.maxhealth
        local ratio = FinitePositive(old_max)
            and math.max(0, math.min(1, health.currenthealth / old_max)) or 1
        if old_max ~= entry.maxhealth then
            health:SetMaxHealth(entry.maxhealth)
            health:SetCurrentHealth(entry.maxhealth * ratio)
            if health.ForceUpdateHUD ~= nil then health:ForceUpdateHUD(true) end
        end
    end
    local combat = creature.components.combat
    if combat ~= nil and FinitePositive(entry.base_damage)
        and combat.SetDefaultDamage ~= nil then
        combat:SetDefaultDamage(entry.base_damage * 3)
    end
    local locomotor = creature.components.locomotor
    if locomotor ~= nil and locomotor.SetExternalSpeedMultiplier ~= nil then
        locomotor:SetExternalSpeedMultiplier(creature, "rimuru_oath_named", 1.3)
    end
    return true
end

return M
