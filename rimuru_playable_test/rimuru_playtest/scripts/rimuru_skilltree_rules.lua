-- Keep Rimuru's configurable starting insight separate from earned skill XP.
-- DST persists skill XP by character prefab across worlds, so granting XP on
-- spawn would stack with or overwrite a player's existing progression.
local PREFAB = "rimuru_playtest"
local SIXTH_RANKS = {
    rimuru_predator_6 = true,
    rimuru_sage_6 = true,
    rimuru_stomach_6 = true,
}
local SkillTreeData = require("skilltreedata")
local old_points = SkillTreeData.GetPointsForSkillXP
local old_available = SkillTreeData.GetAvailableSkillPoints
local old_validate = SkillTreeData.ValidateCharacterData
local old_activate = SkillTreeData.ActivateSkill

local function StartingPoints()
    return TUNING.RIMURU_STARTING_SKILL_POINTS or 3
end

local function EarnedOathPoints(points)
    return math.min(5, math.floor(points / 3))
end

local function IsAwakened(owner)
    if owner ~= nil and owner.prefab == PREFAB then
        local book = owner.components ~= nil and owner.components.rimuru_abilitybook or nil
        if book ~= nil then return book.awakened_demon_lord == true end
        return owner._rimuru_awakened_demon_lord ~= nil
            and owner._rimuru_awakened_demon_lord:value()
    end
    -- The accomplishment is account-wide, while awakening belongs to this
    -- character save. No owner means the requirement is not yet proven.
    return false
end

function SkillTreeData:GetPointsForSkillXP(xp)
    local points = old_points(self, xp)
    if self._rimuru_validating
        or (self.owner ~= nil and self.owner.prefab == PREFAB) then
        return points + StartingPoints() + EarnedOathPoints(points)
    end
    return points
end

function SkillTreeData:GetAvailableSkillPoints(prefab)
    if prefab ~= PREFAB then return old_available(self, prefab) end
    local used = 0
    for _ in pairs(self:GetActivatedSkills(prefab) or {}) do used = used + 1 end
    local earned = old_points(self, self:GetSkillXP(prefab))
    return earned + StartingPoints() + EarnedOathPoints(earned) - used
end

function SkillTreeData:ValidateCharacterData(prefab, activated, xp)
    if prefab ~= PREFAB then return old_validate(self, prefab, activated, xp) end
    local previous = self._rimuru_validating
    self._rimuru_validating = true
    local valid = old_validate(self, prefab, activated, xp)
    self._rimuru_validating = previous
    return valid
end

function SkillTreeData:ActivateSkill(skill, prefab)
    if prefab == PREFAB and skill == "rimuru_oath_6" then
        return false
    end
    if prefab == PREFAB and SIXTH_RANKS[skill] and not self.skip_validation
        and not IsAwakened(self.owner) then
        return false
    end
    if prefab == PREFAB and self.skillxp[prefab] == nil then
        -- Vanilla validation requires an XP entry even when the new character
        -- spends one of its configured starting points before earning XP.
        self.skillxp[prefab] = 0
    end
    return old_activate(self, skill, prefab)
end

-- Affected 0.18.39 profiles may already have selected rank VI before
-- awakening. Remove only those invalid selections, preserving earned XP and
-- all lower ranks. This runs after the normal profile handshake as well.
local function RemovePrematureSixthRanks(inst)
    if not inst:IsValid() then return end
    local book = inst.components.rimuru_abilitybook
    local updater = inst.components.skilltreeupdater
    if book == nil or updater == nil or book.awakened_demon_lord then return end
    local changed = false
    for skill in pairs(SIXTH_RANKS) do
        if updater:IsActivated(skill) then
            local previous = updater.skilltree.skip_validation
            updater:SetSkipValidation(true)
            updater:DeactivateSkill(skill)
            updater.skilltree.skip_validation = previous
            changed = true
        end
    end
    if changed and inst.components.talker ~= nil then
        inst.components.talker:Say(require("rimuru_locale")(
            "《告。尚未觉醒魔王，第六级科技已重新锁定，技能点已返还。》"))
    end
end

AddPrefabPostInit(PREFAB, function(inst)
    if not TheWorld.ismastersim then return end
    inst:ListenForEvent("onsetskillselection_server", function(player)
        player:DoTaskInTime(0, RemovePrematureSixthRanks)
    end)
    inst:DoTaskInTime(2, RemovePrematureSixthRanks)
end)
