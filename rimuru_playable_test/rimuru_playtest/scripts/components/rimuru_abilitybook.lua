local FLIGHT_HEIGHT = 0.65
local BioArmor = require "rimuru_bio_armor"
local SkillState = require "rimuru_skill_state"
local L = require "rimuru_locale"
local ThermalLock = require "rimuru_thermal_lock"
local DestinyControl = require "rimuru_destiny_control"
local FLIGHT_THRESHOLD = TUNING.RIMURU_FLIGHT_THRESHOLD or 5
local REGEN_FOOD_THRESHOLD = TUNING.RIMURU_REGEN_FOOD_THRESHOLD or 5
local REGEN_MEAT_THRESHOLD = TUNING.RIMURU_REGEN_MEAT_THRESHOLD or 20
local REGEN_DISH_THRESHOLD = TUNING.RIMURU_REGEN_DISH_THRESHOLD or 50
local REGEN_DELAY_AFTER_HIT = 10
local BASE_STOMACH_CAPACITY = 9
local STOMACH_CAPACITY_LEVEL_1 = 15
local STOMACH_CAPACITY_LEVEL_2 = 30
local STOMACH_CAPACITY_PREDATOR_5 = 50
-- DST clamps entity temperature to this engine range. Full adaptation reaches
-- the real playable extremes instead of advertising unreachable values.
local MAX_COLD_TOLERANCE = math.abs(TUNING.MIN_ENTITY_TEMP or -20)
local MAX_HEAT_TOLERANCE = (TUNING.MAX_ENTITY_TEMP or 90)
    - (TUNING.OVERHEAT_TEMP or 70)
local MAX_TORCH_SAMPLES = TUNING.RIMURU_FIREHOUND_THRESHOLD or 10
local MAX_ICE_SAMPLES = TUNING.RIMURU_ICEHOUND_THRESHOLD or 10
local MAX_RABBIT_SAMPLES = TUNING.RIMURU_RABBIT_THRESHOLD or 5
local SPIDER_WEB_SPEED_MULT = 1.15
local WATER_SAMPLE_THRESHOLD = TUNING.RIMURU_WATER_THRESHOLD or 10
local MAX_ELECTRIC_SAMPLES = TUNING.RIMURU_ELECTRIC_THRESHOLD or 10
local MIMIC_THRESHOLD = TUNING.RIMURU_MIMIC_THRESHOLD or 10
local MAX_MAGIC = 100
local MIMIC_HOSTILITY_DURATION = 60
local easing = require "easing"
local MIMIC_DEFS = require "rimuru_mimic_defs"
local MAGIC_DEFS = require "rimuru_magic_defs"

-- Growth ceilings apply only to new gains. Existing saves may exceed them.
local function AllowedGrowth(current, amount, limit)
    return math.min(amount, math.max(0, limit - current))
end

-- The stats replicas are unsigned shorts; preserve larger real save values.
local function NetStat(value)
    return math.clamp(math.floor(value), 0, 65535)
end

local function HasBurningCampfireNearby(inst)
    if TheWorld == nil or not TheWorld.state.isnight then
        return false
    end
    local x, y, z = inst.Transform:GetWorldPosition()
    for _, fire in ipairs(TheSim:FindEntities(x, y, z, 4, { "campfire" }, { "INLIMBO" })) do
        if fire.components.burnable ~= nil and fire.components.burnable:IsBurning() then
            return true
        end
    end
    return false
end

local function SetFlightPhysics(inst, enabled)
    if inst.Physics == nil then
        return
    end
    if enabled then
        if not inst._rimuru_flight_colliders_removed then
            RemovePhysicsColliders(inst)
            inst._rimuru_flight_colliders_removed = true
        end
    elseif inst._rimuru_flight_colliders_removed then
        ChangeToCharacterPhysics(inst)
        inst._rimuru_flight_colliders_removed = nil
    end
end

local function RemoveFlightWings(self)
    if self.flight_wings ~= nil then
        if self.flight_wings:IsValid() then
            self.flight_wings:Remove()
        end
        self.flight_wings = nil
    end
end

local function SpawnFlightWings(self)
    RemoveFlightWings(self)
    -- Wings are part of the native human flight animations. No follower FX.
end

local RimuruAbilityBook = Class(function(self, inst)
    self.inst = inst
    self.version = 2
    self.destiny_lucky_samples = 0
    self.destiny_krampus_samples = 0
    self.destiny_luck = 0
    self.flight_samples = 0
    self.flight_unlocked = false
    self.flight_active = false
    self.healing_value = 0
    self.regen_level = 0
    self.food_samples = 0
    self.meat_samples = 0
    self.dish_samples = 0
    self.creatures_devoured = 0
    self.awakened_demon_lord = false
    self.lightflier_after_wisdom = false
    self.klaus_after_void = false
    self.stomach_capacity = BASE_STOMACH_CAPACITY
    self.predator_health_bonus = 0
    -- 胃袋是角色首次进入永恒领域时携带的一次性物品。单独保存发放
    -- 状态，避免玩家把它丢下、存入别处或重新载入后再次生成。
    self.stomach_granted = false
    self.guide_granted = false
    self.cold_tolerance = 0
    self.heat_tolerance = 0
    self.torch_samples = 0
    self.ice_samples = 0
    self.firehound_samples = 0
    self.icehound_samples = 0
    self.rabbit_samples = 0
    self.spider_web_unlocked = false
    self.fast_harvest_unlocked = false
    self.bio_armor_level = 0
    self.water_samples = 0
    self.water_absorption_unlocked = false
    self.electric_samples = 0
    self.black_lightning_unlocked = false
    self.magic_unlocks = {}
    self.seasonal_boss_devoured = {}
    self.magic_unlocks.summon_dragon_sword = true
    self.magic_unlocks.summon_sage_guide = true
    self.magic_unlocks.summon_stomach_space = true
    self.magic_unlocks.summon_palace = true
    if TUNING.RIMURU_LOCAL_TEST_MAGIC then
        self.magic_unlocks.black_thunder = true
        self.magic_unlocks.black_flame = true
        self.magic_unlocks.water_ice_spear = true
    end
    self.magic = MAX_MAGIC
    self.max_magic = MAX_MAGIC
    self.mimic_kills = 0
    self.mimic_unlocked = false
    self.spider_mimic_unlocked = false
    self.mole_mimic_unlocked = false
    self.rabbit_mimic_unlocked = false
    self.mimic_species = {}
    self.mimic_forms = {}
    self.mole_nightvision_unlocked = false
    self.mole_nightvision_active = false
    inst:WatchWorldState("isnight", function()
        self:RefreshNightVisionEffect()
    end)
    self.mimic_form = "human"
    self.mimic_hostility = {}
    self._mimic_affinity_tags = {}
    self._mimic_avoiders = {}
    self._mimic_hostility_tasks = {}
    self._regen_elapsed = 0
    self._water_health_elapsed = 0
    self._magic_regen_elapsed = 0
    self._base_unarmed_damage = inst.components.combat ~= nil and inst.components.combat.defaultdamage or TUNING.UNARMED_DAMAGE
    self._base_attack_range = inst.components.combat ~= nil and inst.components.combat.attackrange or 2
    self._base_hit_range = inst.components.combat ~= nil and inst.components.combat.hitrange or 3
    self._base_run_speed = inst.components.locomotor ~= nil and inst.components.locomotor.runspeed or 6
    self._base_overheat_temp = inst.components.temperature ~= nil
        and inst.components.temperature.overheattemp or TUNING.OVERHEAT_TEMP
    self._base_fire_damage_scale = inst.components.health ~= nil
        and inst.components.health.fire_damage_scale or 1
    if inst.components.freezable ~= nil and not inst._rimuru_freeze_wrapped then
        inst._rimuru_freeze_wrapped = true
        local old_AddColdness = inst.components.freezable.AddColdness
        local old_Freeze = inst.components.freezable.Freeze
        inst.components.freezable.AddColdness = function(freezable, coldness, ...)
            local book = freezable.inst.components.rimuru_abilitybook
            if coldness > 0 and book ~= nil then
                if book:IsIceImmune() then
                    book:SayImmunityLine("ice")
                    return
                end
                coldness = coldness * (1 - math.min(1, book.icehound_samples / book:GetEffectiveThreshold(MAX_ICE_SAMPLES)))
            end
            return old_AddColdness(freezable, coldness, ...)
        end
        inst.components.freezable.Freeze = function(freezable, ...)
            local book = freezable.inst.components.rimuru_abilitybook
            if book ~= nil then
                book:TryUnlockMagic("water_ice_spear", "freeze_attempt")
            end
            if book ~= nil and book:IsIceImmune() then
                book:SayImmunityLine("ice")
                return
            end
            return old_Freeze(freezable, ...)
        end
    end
    if inst.components.burnable ~= nil and not inst._rimuru_burn_wrapped then
        inst._rimuru_burn_wrapped = true
        local old_Ignite = inst.components.burnable.Ignite
        inst.components.burnable.Ignite = function(burnable, ...)
            local book = burnable.inst.components.rimuru_abilitybook
            if book ~= nil and book:IsFireImmune() then
                book:SayImmunityLine("fire")
                return
            end
            return old_Ignite(burnable, ...)
        end
    end
    if inst.components.combat ~= nil and not inst._rimuru_electric_wrapped then
        inst._rimuru_electric_wrapped = true
        local old_GetAttacked = inst.components.combat.GetAttacked
        inst.components.combat.GetAttacked = function(combat, attacker, damage, weapon, stimuli, ...)
            local book = combat.inst.components.rimuru_abilitybook
            local source = attacker
            if source ~= nil and source.components ~= nil then
                source = (source.components.projectile ~= nil
                        and source.components.projectile.attacker)
                    or (source.components.complexprojectile ~= nil
                        and source.components.complexprojectile.attacker)
                    or source.owner or source
            end
            if book ~= nil and book.awakened_demon_lord
                and source ~= nil and source.components ~= nil
                and source.components.health ~= nil
                and source.components.health.maxhealth < 1000 then
                local now = GetTime()
                if book._awakening_voice_time == nil
                    or now - book._awakening_voice_time >= 5 then
                    book._awakening_voice_time = now
                    book._awakening_voice_index = (book._awakening_voice_index or 0) % 3 + 1
                    local lines = {
                        L("弱小的攻击无法撼动我。"),
                        L("这种程度的力量，毫无影响。"),
                        L("弱者的攻击已被隔绝。"),
                    }
                    if combat.inst.components.talker ~= nil then
                        combat.inst.components.talker:Say(lines[book._awakening_voice_index])
                    end
                end
                return true
            end
            if book ~= nil and stimuli == "electric" then
                if book:IsElectricImmune() then
                    if combat.inst.components.talker ~= nil then combat.inst.components.talker:Say(L("雷电对我无效。")) end
                    return true
                end
                damage = damage * (1 - math.min(1, book.electric_samples / book:GetEffectiveThreshold(MAX_ELECTRIC_SAMPLES)))
            end
            return old_GetAttacked(combat, attacker, damage, weapon, stimuli, ...)
        end
    end
    if inst.components.inventory ~= nil and not inst._rimuru_bio_armor_wrapped then
        inst._rimuru_bio_armor_wrapped = true
        local old_ApplyDamage = inst.components.inventory.ApplyDamage
        inst.components.inventory.ApplyDamage = function(inventory, damage, attacker, weapon, spdamage, ...)
            damage, spdamage = old_ApplyDamage(inventory, damage, attacker, weapon, spdamage, ...)
            local book = inventory.inst.components.rimuru_abilitybook
            local level = book ~= nil and book.bio_armor_level or 0
            if damage ~= nil and damage > 0 and level > 0 then
                local before_bio_armor = damage
                damage = BioArmor.Apply(damage, level)
                if before_bio_armor > 0 and damage <= 0 and book ~= nil then
                    local has_special_damage = false
                    if type(spdamage) == "table" then
                        for _, amount in pairs(spdamage) do
                            if type(amount) == "number" and amount > 0 then
                                has_special_damage = true
                                break
                            end
                        end
                    end
                    local now = GetTime()
                    if not has_special_damage
                        and (book._bio_armor_voice_time == nil
                            or now - book._bio_armor_voice_time >= 5) then
                        book._bio_armor_voice_time = now
                        book._bio_armor_voice_index = (book._bio_armor_voice_index or 0) % 3 + 1
                        local lines = { L("不痛不痒。"), L("没什么感觉。"), L("是在打我吗？") }
                        if inventory.inst.components.talker ~= nil then
                            inventory.inst.components.talker:Say(lines[book._bio_armor_voice_index])
                        end
                    end
                end
            end
            return damage, spdamage
        end
    end
    if inst.components.locomotor ~= nil and not inst._rimuru_slow_immunity_wrapped then
        inst._rimuru_slow_immunity_wrapped = true
        local old_SetExternalSpeedMultiplier = inst.components.locomotor.SetExternalSpeedMultiplier
        inst.components.locomotor.SetExternalSpeedMultiplier = function(locomotor, source, key, multiplier, ...)
            local book = locomotor.inst.components.rimuru_abilitybook
            if book ~= nil and book.bio_armor_level >= 2
                and multiplier ~= nil and multiplier < 1 then
                return
            end
            return old_SetExternalSpeedMultiplier(locomotor, source, key, multiplier, ...)
        end
    end
    self.last_attacked_time = nil

    -- 原版低温伤害阈值固定为 0℃，因此仅拦截阈值范围内的 cold 伤害；
    -- 温度本身仍正常变化，低于新阈值后仍会受到冻伤。
    if inst.components.health ~= nil and not inst._rimuru_cold_damage_wrapped then
        inst._rimuru_cold_damage_wrapped = true
        local old_DoDelta = inst.components.health.DoDelta
        inst.components.health.DoDelta = function(health, amount, overtime, cause, ...)
            local book = health.inst.components.rimuru_abilitybook
            local temperature = health.inst.components.temperature
            if cause == "hot" and amount ~= nil and amount < 0 and book ~= nil
                and HasBurningCampfireNearby(health.inst) then
                book:TryUnlockMagic("black_flame", "night_campfire_overheat")
            end
            if cause == "cold" and book ~= nil and temperature ~= nil
                and temperature.current >= book:GetMinimumSafeTemperature() then
                return 0
            end
            if cause == "hot" and book ~= nil and temperature ~= nil
                and temperature.current <= book:GetMaximumSafeTemperature() then
                return 0
            end
            return old_DoDelta(health, amount, overtime, cause, ...)
        end
    end

    inst:ListenForEvent("attacked", function(_, data)
        self.last_attacked_time = GetTime()
        if self.mimic_form == "deerclops" then
            inst.SoundEmitter:PlaySound("dontstarve/creatures/deerclops/hurt")
        elseif self.mimic_form == "bearger" then
            inst.SoundEmitter:PlaySound("dontstarve/creatures/bearger/hurt")
        elseif self.mimic_form == "moose" then
            inst.SoundEmitter:PlaySound("dontstarve_DLC001/creatures/moose/hurt")
        elseif self.mimic_form == "dragonfly" then
            inst.SoundEmitter:PlaySound("dontstarve_DLC001/creatures/dragonfly/hurt")
        end
        if self:IsFireImmune()
            and data ~= nil and data.stimuli == "fire" then
            self:SayImmunityLine("fire")
        end
    end)
    inst:ListenForEvent("onhitother", function(_, data)
        if data ~= nil and data.target ~= nil then
            self:MarkMimicHostilityForTarget(data.target)
        end
    end)
    inst:ListenForEvent("death", function()
        if self.flight_active then
            self:SetFlightActive(false, true)
        end
        self:SetMimicForm("human")
        if self.inst.components.rimuru_devourer ~= nil then
            self.inst.components.rimuru_devourer:SetSlimeMode(false, true, true)
        end
    end)
    inst:ListenForEvent("respawnfromghost", function()
        if self.flight_active then
            self:SetFlightActive(false, true)
        end
        self:SetMimicForm("human")
        if self.inst.components.rimuru_devourer ~= nil then
            self.inst.components.rimuru_devourer:SetSlimeMode(false, true, true)
        end
        inst:DoTaskInTime(0, function()
            if inst:IsValid() then self:RefreshNightVisionEffect() end
        end)
    end)
    inst:ListenForEvent("playerlightningtargeted", function()
        self:TryUnlockMagic("black_thunder", "lightning_strike")
    end)

    self.regen_task = inst:DoPeriodicTask(1, function()
        self:DoRegenerationTick()
    end)
    self.immunity_task = inst:DoPeriodicTask(.25, function()
        self:SuppressImmunityVisuals()
        local form_def = MIMIC_DEFS.by_id[self.mimic_form]
        if form_def ~= nil and not self:IsMimicHostile(form_def.aggression_key or form_def.id) then
            self:ClearMimicKinAggro(form_def)
        end
    end)

    ThermalLock.Install(inst)
    self:SyncNetState()
    inst:DoTaskInTime(0, function()
        if inst:IsValid() then self:RefreshSkillEffects() end
    end)
end)

local function TargetMatchesKin(target, form_def)
    if target == nil or form_def == nil then
        return false
    end
    if MIMIC_DEFS.by_prefab[target.prefab] == form_def then
        return true
    end
    for _, tag in ipairs(form_def.kin_tags or {}) do
        if target:HasTag(tag) then
            return true
        end
    end
    return false
end

local function GetMimicAggressionKey(form_def)
    return form_def ~= nil and (form_def.aggression_key or form_def.id) or nil
end

function RimuruAbilityBook:IsMimicHostile(key)
    return key ~= nil and (self.mimic_hostility[key] or 0) > GetTime()
end

function RimuruAbilityBook:RemoveMimicAffinityTags()
    for tag in pairs(self._mimic_affinity_tags) do
        self.inst:RemoveTag(tag)
    end
    self._mimic_affinity_tags = {}
    for creature in pairs(self._mimic_avoiders) do
        if creature:IsValid() and creature.components.combat ~= nil then
            creature.components.combat:RemoveShouldAvoidAggro(self.inst)
        end
    end
    self._mimic_avoiders = {}
end

function RimuruAbilityBook:ClearMimicKinAggro(form_def)
    if form_def == nil then
        return
    end
    for _, creature in pairs(Ents) do
        if creature ~= self.inst and creature:IsValid() and creature.Transform ~= nil
            and not creature:IsInLimbo()
            and creature:GetDistanceSqToInst(self.inst) <= 1600
            and TargetMatchesKin(creature, form_def)
            and creature.components.combat ~= nil then
            if not self._mimic_avoiders[creature] then
                creature.components.combat:SetShouldAvoidAggro(self.inst)
                self._mimic_avoiders[creature] = true
            end
            if creature.components.combat:TargetIs(self.inst) then
                creature.components.combat:SetTarget(nil)
                creature:ClearBufferedAction()
            end
        end
    end
end

function RimuruAbilityBook:ApplyMimicAffinity()
    self:RemoveMimicAffinityTags()
    local form_def = MIMIC_DEFS.by_id[self.mimic_form]
    if form_def == nil or self:IsMimicHostile(GetMimicAggressionKey(form_def)) then
        return
    end
    for _, tag in ipairs(form_def.affinity_tags or {}) do
        self.inst:AddTag(tag)
        self._mimic_affinity_tags[tag] = true
    end
    self:ClearMimicKinAggro(form_def)
end

function RimuruAbilityBook:MarkMimicHostility(form_def)
    local key = GetMimicAggressionKey(form_def)
    if key == nil then
        return
    end
    self.mimic_hostility[key] = GetTime() + MIMIC_HOSTILITY_DURATION
    if self._mimic_hostility_tasks[key] ~= nil then
        self._mimic_hostility_tasks[key]:Cancel()
    end
    self._mimic_hostility_tasks[key] = self.inst:DoTaskInTime(MIMIC_HOSTILITY_DURATION, function()
        self._mimic_hostility_tasks[key] = nil
        if self:IsMimicHostile(key) then
            return
        end
        self.mimic_hostility[key] = nil
        local current = MIMIC_DEFS.by_id[self.mimic_form]
        if current ~= nil and GetMimicAggressionKey(current) == key then
            self:ApplyMimicAffinity()
        end
    end)
    local current = MIMIC_DEFS.by_id[self.mimic_form]
    if current ~= nil and GetMimicAggressionKey(current) == key then
        self:RemoveMimicAffinityTags()
    end
    for _, creature in pairs(Ents) do
        if creature ~= self.inst and creature:IsValid()
            and creature.components.combat ~= nil
            and TargetMatchesKin(creature, form_def)
            and creature:GetDistanceSqToInst(self.inst) <= 1600 then
            creature.components.combat:RemoveShouldAvoidAggro(self.inst)
            self._mimic_avoiders[creature] = nil
            if creature.components.combat:CanTarget(self.inst) then
                creature.components.combat:SuggestTarget(self.inst)
            end
        end
    end
end

function RimuruAbilityBook:MarkMimicHostilityForTarget(target)
    local marked = {}
    for _, form_def in ipairs(MIMIC_DEFS.forms) do
        local key = GetMimicAggressionKey(form_def)
        if key ~= nil and not marked[key] and TargetMatchesKin(target, form_def) then
            marked[key] = true
            self:MarkMimicHostility(form_def)
        end
    end
end

function RimuruAbilityBook:GetSavedMimicHostility()
    local saved = {}
    local now = GetTime()
    for key, expires in pairs(self.mimic_hostility) do
        local remaining = expires - now
        if remaining > 0 then
            saved[key] = remaining
        end
    end
    return saved
end

function RimuruAbilityBook:LoadMimicHostility(saved)
    self.mimic_hostility = {}
    for key, task in pairs(self._mimic_hostility_tasks) do
        task:Cancel()
        self._mimic_hostility_tasks[key] = nil
    end
    if type(saved) ~= "table" then
        return
    end
    for key, remaining in pairs(saved) do
        if type(remaining) == "number" and remaining > 0 then
            local duration = math.min(MIMIC_HOSTILITY_DURATION, remaining)
            self.mimic_hostility[key] = GetTime() + duration
            self._mimic_hostility_tasks[key] = self.inst:DoTaskInTime(duration, function()
                self._mimic_hostility_tasks[key] = nil
                self.mimic_hostility[key] = nil
                local current = MIMIC_DEFS.by_id[self.mimic_form]
                if current ~= nil and GetMimicAggressionKey(current) == key then
                    self:ApplyMimicAffinity()
                end
            end)
        end
    end
end

function RimuruAbilityBook:GetEffectiveThreshold(base)
    local multiplier = SkillState.Has(self.inst, "rimuru_skill_sage_2") and .5
        or SkillState.Has(self.inst, "rimuru_skill_sage_1") and .75
        or 1
    return math.max(1, math.ceil(math.max(1, base or 1) * multiplier))
end

function RimuruAbilityBook:IsFireImmune()
    return self.firehound_samples >= self:GetEffectiveThreshold(MAX_TORCH_SAMPLES)
end

function RimuruAbilityBook:IsIceImmune()
    return self.icehound_samples >= self:GetEffectiveThreshold(MAX_ICE_SAMPLES)
end

function RimuruAbilityBook:IsColdImmune()
    return self.cold_tolerance >= MAX_COLD_TOLERANCE
end

function RimuruAbilityBook:IsHeatImmune()
    return self.heat_tolerance >= MAX_HEAT_TOLERANCE
end

function RimuruAbilityBook:GetThermalLimits()
    return MAX_COLD_TOLERANCE, MAX_HEAT_TOLERANCE
end

function RimuruAbilityBook:IsThermalLockActive()
    return self:IsThermalInvariant() and self.thermal_enabled ~= false
end

function RimuruAbilityBook:ToggleThermalLock()
    if not self:IsThermalInvariant() then
        return false, "《告。恒温尚未解锁，请先完成低温与高温耐受解析。》"
    end
    self.thermal_enabled = not (self.thermal_enabled ~= false)
    ThermalLock.Refresh(self.inst)
    self:SuppressImmunityVisuals()
    self:SyncNetState()
    if self.inst.components.talker ~= nil then
        self.inst.components.talker:Say(self.thermal_enabled
            and "《告。恒温已开启，体温将保持21℃。》"
            or "《告。恒温已关闭，体温将随环境变化；已解析的耐受能力仍然有效。》")
    end
    return true
end

function RimuruAbilityBook:IsThermalInvariant()
    return self:IsColdImmune() and self:IsHeatImmune()
end

function RimuruAbilityBook:SyncMovementSpeed()
    local locomotor = self.inst.components.locomotor
    if self.inst._rimuru_move_speed ~= nil and locomotor ~= nil then
        self.inst._rimuru_move_speed:set(math.max(0, locomotor:GetRunSpeed()))
    end
end

function RimuruAbilityBook:GetMinimumSafeTemperature()
    return -math.min(MAX_COLD_TOLERANCE, self.cold_tolerance)
end

function RimuruAbilityBook:GetMaximumSafeTemperature()
    return math.min(TUNING.MAX_ENTITY_TEMP or 90,
        self._base_overheat_temp + self.heat_tolerance)
end

function RimuruAbilityBook:IsColdVisualBlocked()
    local temperature = self.inst.components.temperature
    return temperature ~= nil
        and temperature.current >= self:GetMinimumSafeTemperature()
end

function RimuruAbilityBook:IsHeatVisualBlocked()
    local temperature = self.inst.components.temperature
    return temperature ~= nil and temperature.current <= self:GetMaximumSafeTemperature()
end

function RimuruAbilityBook:SuppressImmunityVisuals()
    -- Temperature damage and the HUD overlays are separate vanilla systems.
    -- Advertise the actually safe range to the local HUD. Do not rewrite the
    -- temperature itself: doing so fought console temperature locks and made
    -- the displayed value oscillate every quarter second.
    if self.inst.SetFreezingEffectBlockModifier ~= nil then
        self.inst:SetFreezingEffectBlockModifier(self.inst, self:IsColdVisualBlocked())
    end
    if self.inst.SetOverheatingEffectBlockModifier ~= nil then
        self.inst:SetOverheatingEffectBlockModifier(self.inst, self:IsHeatVisualBlocked())
    end
    if self.inst._rimuru_freeze_effect_blocked ~= nil then
        self.inst._rimuru_freeze_effect_blocked:set(self:IsColdVisualBlocked())
    end
    if self.inst._rimuru_heat_effect_blocked ~= nil then
        self.inst._rimuru_heat_effect_blocked:set(self:IsHeatVisualBlocked())
    end
    local burnable = self.inst.components.burnable
    if self:IsFireImmune() then
        self.inst:PushEvent("stopfiredamage")
        if self.inst.player_classified ~= nil
            and self.inst.player_classified.istakingfiredamage ~= nil then
            self.inst.player_classified.istakingfiredamage:set(false)
        end
        if burnable ~= nil
            and (burnable:IsBurning() or (burnable.IsSmoldering ~= nil and burnable:IsSmoldering())) then
            burnable:Extinguish(true)
        end
    end
    local freezable = self.inst.components.freezable
    if self:IsIceImmune() and freezable ~= nil then
        if freezable:IsFrozen() then freezable:Unfreeze() end
        if (freezable.coldness or 0) > 0 then
            freezable:AddColdness(-freezable.coldness)
        end
    end
end

function RimuruAbilityBook:IsElectricImmune()
    return self.electric_samples >= self:GetEffectiveThreshold(MAX_ELECTRIC_SAMPLES)
end

function RimuruAbilityBook:GetStomachCapacity()
    return SkillState.Has(self.inst, "rimuru_skill_predator_5") and STOMACH_CAPACITY_PREDATOR_5
        or SkillState.Has(self.inst, "rimuru_skill_stomach_2") and STOMACH_CAPACITY_LEVEL_2
        or SkillState.Has(self.inst, "rimuru_skill_stomach_1") and STOMACH_CAPACITY_LEVEL_1
        or BASE_STOMACH_CAPACITY
end

function RimuruAbilityBook:GetStomachItem()
    return self.inst.components.inventory ~= nil
        and self.inst.components.inventory:FindItem(function(item)
            return item.prefab == "rimuru_stomach_space"
        end)
        or nil
end

function RimuruAbilityBook:RefreshStomachEffects()
    local old_capacity = self.stomach_capacity
    self.stomach_capacity = self:GetStomachCapacity()
    local stomach = self:GetStomachItem()
    if stomach ~= nil and stomach.SetPreservationUnlocked ~= nil then
        stomach:SetPreservationUnlocked(SkillState.Has(self.inst, "rimuru_skill_stomach_3"))
        stomach:SetFresheningUnlocked(SkillState.Has(self.inst, "rimuru_skill_stomach_4"))
        stomach:SetRepairUnlocked(SkillState.Has(self.inst, "rimuru_skill_stomach_5"))
        local container = stomach.components.container
        if old_capacity > self.stomach_capacity and container ~= nil then
            local inventory = self.inst.components.inventory
            for slot = 1, container:GetNumSlots() do
                if slot ~= 31 and (slot > math.min(self.stomach_capacity, 30))
                    and not (self.stomach_capacity >= 50 and slot >= 32 and slot <= 51) then
                    local item = container:RemoveItemBySlot(slot)
                    if item ~= nil then
                        if inventory ~= nil and not inventory:IsFull() then
                            inventory:GiveItem(item)
                        else
                            item.Transform:SetPosition(self.inst.Transform:GetWorldPosition())
                        end
                    end
                end
            end
        end
        if old_capacity ~= self.stomach_capacity and container ~= nil and container:IsOpen() then
            -- A capacity upgrade changes slotposfn on the client. Rebuild the
            -- widgets without making the already-open stomach appear to vanish.
            local openers = {}
            for _, opener in ipairs(container:GetOpeners()) do
                table.insert(openers, opener)
            end
            for _, opener in ipairs(openers) do
                container:Close(opener)
            end
            for _, opener in ipairs(openers) do
                if opener ~= nil and opener:IsValid()
                    and opener.components.inventory ~= nil
                    and opener.components.inventory:FindItem(function(item)
                        return item == stomach
                    end) ~= nil then
                    container:Open(opener)
                end
            end
        end
    end
end

function RimuruAbilityBook:MeetsMagicPrerequisites(id)
    if id == "black_thunder" then
        return SkillState.Has(self.inst, "rimuru_skill_sage_3") and self:IsElectricImmune()
    elseif id == "black_flame" then
        return SkillState.Has(self.inst, "rimuru_skill_sage_3")
            and self:IsFireImmune() and self.heat_tolerance >= MAX_HEAT_TOLERANCE
    elseif id == "water_ice_spear" then
        return SkillState.Has(self.inst, "rimuru_skill_sage_3") and self:IsIceImmune()
            and self.cold_tolerance >= MAX_COLD_TOLERANCE
            and self.water_absorption_unlocked
    elseif id == "seasonal_tornado" then
        return self.seasonal_boss_devoured.deerclops == true
            and self.seasonal_boss_devoured.bearger == true
            and self.seasonal_boss_devoured.moose == true
            and self.seasonal_boss_devoured.dragonfly == true
    elseif id == "megiddo" then
        return self.awakened_demon_lord and self.lightflier_after_wisdom
            and SkillState.Has(self.inst, "rimuru_skill_sage_6")
    elseif id == "rimuru_teleport" then
        return self.awakened_demon_lord and self.klaus_after_void
            and SkillState.Has(self.inst, "rimuru_skill_stomach_6")
    end
    return false
end

function RimuruAbilityBook:UnlockMagic(id, silent)
    local spell = MAGIC_DEFS.by_id[id]
    if spell == nil or self.magic_unlocks[id] or not self:MeetsMagicPrerequisites(id) then
        return false
    end
    self.magic_unlocks[id] = true
    self.black_lightning_unlocked = self.magic_unlocks.black_thunder == true
    self:SyncNetState()
    if not silent and self.inst.components.talker ~= nil then
        self.inst.components.talker:Say(L("《告。解析条件已满足，魔法“") .. spell.name .. L("”已自动解锁。》"), 5)
    end
    return true
end

function RimuruAbilityBook:RefreshAutomaticMagicUnlocks(silent)
    self.magic_unlocks.constant_temperature = self:IsThermalInvariant() or nil
    self:UnlockMagic("black_flame", silent)
    self:UnlockMagic("water_ice_spear", silent)
    self:UnlockMagic("megiddo", silent)
    self:UnlockMagic("rimuru_teleport", silent)
end

function RimuruAbilityBook:TryUnlockMagic(id, trigger)
    local spell = MAGIC_DEFS.by_id[id]
    if spell == nil or spell.trigger == nil or spell.trigger ~= trigger or self.magic_unlocks[id]
        or not self:MeetsMagicPrerequisites(id) then
        return false
    end
    self.magic_unlocks[id] = true
    self.black_lightning_unlocked = self.magic_unlocks.black_thunder == true
    self:SyncNetState()
    if self.inst.components.talker ~= nil then
        self.inst.components.talker:Say(L("《告。魔法“") .. spell.name .. L("”已记录。》"), 5)
    end
    return true
end

function RimuruAbilityBook:UnlockEligibleMimics()
    local newly_unlocked = {}
    self.mimic_unlocked = self.mimic_kills >= self:GetEffectiveThreshold(MIMIC_THRESHOLD)
    if self.mimic_unlocked then
        for sampled_prefab in pairs(self.mimic_species) do
            local form = MIMIC_DEFS.by_prefab[sampled_prefab]
            if form ~= nil and not self.mimic_forms[form.id] then
                self.mimic_forms[form.id] = true
                table.insert(newly_unlocked, form.label)
            end
        end
    end
    self.spider_mimic_unlocked = self.mimic_forms.spider == true
    self.mole_mimic_unlocked = self.mimic_forms.mole == true
    self.rabbit_mimic_unlocked = self.mimic_forms.rabbit == true
    return newly_unlocked
end

function RimuruAbilityBook:RefreshSkillEffects(silent_magic)
    if self.inst.components.rimuru_battleaura ~= nil
        and self.inst.components.rimuru_battleaura.tier > 0 then
        self.magic_unlocks.demon_aura = true
    end
    if SkillState.Has(self.inst, "rimuru_skill_sage_4") then
        self.magic_unlocks.sage_proxy = true
    else
        self.magic_unlocks.sage_proxy = nil
        if self.inst.components.rimuru_battleaura ~= nil then
            self.inst.components.rimuru_battleaura:StopProxy()
        end
    end
    if SkillState.Has(self.inst, "rimuru_skill_sage_5") then
        self.magic_unlocks.thought_acceleration = true
    else
        self.magic_unlocks.thought_acceleration = nil
        if self.inst.components.rimuru_battleaura ~= nil then
            self.inst.components.rimuru_battleaura:StopThoughtAcceleration()
        end
    end
    self.magic_unlocks.area_devour = SkillState.Has(self.inst, "rimuru_skill_predator_4") or nil
    self.magic_unlocks.constant_temperature = self:IsThermalInvariant() or nil
    self.magic_unlocks.name_monster = SkillState.Has(self.inst, "rimuru_skill_oath_1") or nil
    self.magic_unlocks.summon_monster = SkillState.Has(self.inst, "rimuru_skill_oath_1") or nil
    self.magic_unlocks.gluttony_devour = self.awakened_demon_lord
        and SkillState.Has(self.inst, "rimuru_skill_predator_6") or nil
    self.magic_unlocks.void_space = self.awakened_demon_lord
        and SkillState.Has(self.inst, "rimuru_skill_stomach_6") or nil
    self.flight_unlocked = self.flight_samples >= self:GetEffectiveThreshold(FLIGHT_THRESHOLD)
    self.regen_level = self:GetRegenLevel()
    self.water_absorption_unlocked = self.water_samples >= self:GetEffectiveThreshold(WATER_SAMPLE_THRESHOLD)
    if self.water_absorption_unlocked then self.inst:AddTag("stronggrip") end
    DestinyControl.RestoreLuck(self)
    self:UnlockEligibleMimics()
    if self.inst.components.sanity ~= nil then
        self.inst.components.sanity.no_moisture_penalty = self.water_absorption_unlocked
    end
    if self:IsElectricImmune() then
        self.inst:AddTag("electricdamageimmune")
        self._rimuru_added_electricimmune = true
    elseif self._rimuru_added_electricimmune then
        self.inst:RemoveTag("electricdamageimmune")
        self._rimuru_added_electricimmune = nil
    end
    self:ApplyThermalAdaptation()
    self:ApplyMovementAbilities()
    self:RefreshStomachEffects()
    self:RefreshAutomaticMagicUnlocks(silent_magic == true)
    self:SyncNetState()
end

function RimuruAbilityBook:GetMagicCost(base)
    return (base or 0) * (self.awakened_demon_lord
        and SkillState.Has(self.inst, "rimuru_skill_sage_6") and .1 or 1)
end

function RimuruAbilityBook:GetBaseUnarmedDamage()
    return self._base_unarmed_damage * (self.awakened_demon_lord
        and (TUNING.RIMURU_AWAKENED_ATTACK_MULTIPLIER or 10) or 1)
end

function RimuruAbilityBook:GetDestinyState()
    return DestinyControl.GetState(self)
end

function RimuruAbilityBook:ApplyDestinyControl(luck, naughtiness)
    return DestinyControl.Apply(self, luck, naughtiness)
end

function RimuruAbilityBook:RecordDestinyDevour(prefab)
    return DestinyControl.RecordDevour(self, prefab)
end

function RimuruAbilityBook:SyncNetState()
    local destiny = DestinyControl.GetState(self)
    for field, value in pairs({
        lucky_samples = destiny.lucky_samples, krampus_samples = destiny.krampus_samples,
        unlocked = destiny.unlocked, luck = destiny.luck, total_luck = destiny.total_luck,
        naughtiness = destiny.naughtiness, threshold = destiny.threshold,
        available = destiny.available,
    }) do
        local net = self.inst["_rimuru_destiny_" .. field]
        if net ~= nil then net:set(value) end
    end
    self:SyncMovementSpeed()
    if self.inst._rimuru_awakened_demon_lord ~= nil then
        self.inst._rimuru_awakened_demon_lord:set(self.awakened_demon_lord)
    end
    if self.inst._rimuru_flight_samples ~= nil then
        self.inst._rimuru_flight_samples:set(self.flight_samples)
    end
    if self.inst._rimuru_flight_active ~= nil then
        self.inst._rimuru_flight_active:set(self.flight_active)
    end
    if self.inst._rimuru_healing_value ~= nil then
        self.inst._rimuru_healing_value:set(math.floor(self.healing_value))
    end
    if self.inst._rimuru_regen_level ~= nil then
        self.inst._rimuru_regen_level:set(self.regen_level)
    end
    if self.inst._rimuru_stomach_capacity ~= nil then
        self.inst._rimuru_stomach_capacity:set(self.stomach_capacity)
    end
    if self.inst._rimuru_creatures_devoured ~= nil then
        self.inst._rimuru_creatures_devoured:set(self.creatures_devoured)
    end
    if self.inst._rimuru_thermal_active ~= nil then
        self.inst._rimuru_thermal_active:set(self:IsThermalLockActive())
    end
    if self.inst._rimuru_cold_tolerance ~= nil then
        self.inst._rimuru_cold_tolerance:set(self.cold_tolerance)
    end
    if self.inst._rimuru_heat_tolerance ~= nil then
        self.inst._rimuru_heat_tolerance:set(self.heat_tolerance)
    end
    if self.inst._rimuru_freeze_effect_blocked ~= nil then
        self.inst._rimuru_freeze_effect_blocked:set(self:IsColdVisualBlocked())
    end
    if self.inst._rimuru_heat_effect_blocked ~= nil then
        self.inst._rimuru_heat_effect_blocked:set(self:IsHeatVisualBlocked())
    end
    if self.inst._rimuru_fire_effect_blocked ~= nil then
        self.inst._rimuru_fire_effect_blocked:set(self:IsFireImmune())
    end
    if self.inst._rimuru_torch_samples ~= nil then
        self.inst._rimuru_torch_samples:set(self.firehound_samples)
    end
    if self.inst._rimuru_ice_samples ~= nil then
        self.inst._rimuru_ice_samples:set(self.icehound_samples)
    end
    if self.inst._rimuru_rabbit_samples ~= nil then
        self.inst._rimuru_rabbit_samples:set(self.rabbit_samples)
    end
    if self.inst._rimuru_spider_web ~= nil then
        self.inst._rimuru_spider_web:set(self.spider_web_unlocked)
    end
    if self.inst._rimuru_fast_harvest ~= nil then
        self.inst._rimuru_fast_harvest:set(self.fast_harvest_unlocked)
    end
    if self.inst._rimuru_bio_armor_level ~= nil then
        self.inst._rimuru_bio_armor_level:set(self.bio_armor_level)
    end
    if self.inst._rimuru_food_samples ~= nil then self.inst._rimuru_food_samples:set(self.food_samples) end
    if self.inst._rimuru_meat_samples ~= nil then self.inst._rimuru_meat_samples:set(self.meat_samples) end
    if self.inst._rimuru_dish_samples ~= nil then self.inst._rimuru_dish_samples:set(self.dish_samples) end
    if self.inst._rimuru_water_samples ~= nil then self.inst._rimuru_water_samples:set(self.water_samples) end
    if self.inst._rimuru_electric_samples ~= nil then self.inst._rimuru_electric_samples:set(self.electric_samples) end
    if self.inst._rimuru_magic ~= nil then self.inst._rimuru_magic:set(NetStat(self.magic)) end
    if self.inst._rimuru_max_magic ~= nil then self.inst._rimuru_max_magic:set(NetStat(self.max_magic)) end
    if self.inst._rimuru_mimic_kills ~= nil then self.inst._rimuru_mimic_kills:set(self.mimic_kills) end
    if self.inst._rimuru_mimic_unlocked ~= nil then self.inst._rimuru_mimic_unlocked:set(self.mimic_unlocked) end
    if self.inst._rimuru_spider_mimic ~= nil then self.inst._rimuru_spider_mimic:set(self.spider_mimic_unlocked) end
    if self.inst._rimuru_mimic_spider_active ~= nil then self.inst._rimuru_mimic_spider_active:set(self.mimic_form == "spider") end
    if self.inst._rimuru_mole_mimic ~= nil then self.inst._rimuru_mole_mimic:set(self.mole_mimic_unlocked) end
    if self.inst._rimuru_rabbit_mimic ~= nil then self.inst._rimuru_rabbit_mimic:set(self.rabbit_mimic_unlocked) end
    if self.inst._rimuru_mimic_mask ~= nil then
        local mask = 0
        for _, form in ipairs(MIMIC_DEFS.forms) do
            if self.mimic_forms[form.id] then
                mask = mask + form.mask
            end
        end
        self.inst._rimuru_mimic_mask:set(mask)
    end
    if self.inst._rimuru_mimic_form_id ~= nil then
        local form = MIMIC_DEFS.by_id[self.mimic_form]
        self.inst._rimuru_mimic_form_id:set(form ~= nil and form.index or 0)
    end
    if self.inst._rimuru_nightvision_active ~= nil then
        self.inst._rimuru_nightvision_active:set(self.mole_nightvision_active)
    end
    if self.inst._rimuru_magic_unlock_mask ~= nil then
        local mask = 0
        for _, spell in ipairs(MAGIC_DEFS.spells) do
            if self.magic_unlocks[spell.id] then
                mask = mask + spell.mask
            end
        end
        self.inst._rimuru_magic_unlock_mask:set(mask)
    end
    local health = self.inst.components.health
    local hunger = self.inst.components.hunger
    local sanity = self.inst.components.sanity
    if self.inst._rimuru_current_health ~= nil and health ~= nil then
        self.inst._rimuru_current_health:set(NetStat(health.currenthealth))
        self.inst._rimuru_max_health:set(NetStat(health.maxhealth))
    end
    if self.inst._rimuru_current_hunger ~= nil and hunger ~= nil then
        self.inst._rimuru_current_hunger:set(math.max(0, math.floor(hunger.current)))
        self.inst._rimuru_max_hunger:set(math.max(0, math.floor(hunger.max)))
    end
    if self.inst._rimuru_current_sanity ~= nil and sanity ~= nil then
        self.inst._rimuru_current_sanity:set(math.max(0, math.floor(sanity.current)))
        self.inst._rimuru_max_sanity:set(math.max(0, math.floor(sanity.max)))
    end
    if self.inst._rimuru_attack_damage ~= nil then
        local form_def = MIMIC_DEFS.by_id[self.mimic_form]
        local damage = form_def ~= nil and form_def.damage ~= nil
            and form_def.damage() * (form_def.damage_multiplier or 2)
            or self:GetBaseUnarmedDamage()
        if form_def ~= nil and form_def.is_boss then damage = damage + self.magic / 10 end
        self.inst._rimuru_attack_damage:set(math.max(0, math.floor(damage)))
    end
    if self.inst._rimuru_equipment_reduction ~= nil then
        local absorption = 0
        if self.inst.components.inventory ~= nil then
            for _, item in pairs(self.inst.components.inventory.equipslots) do
                if item.components.armor ~= nil then
                    absorption = math.max(absorption, item.components.armor:GetAbsorption() or 0)
                end
            end
        end
        self.inst._rimuru_equipment_reduction:set(math.floor(math.clamp(absorption, 0, 1) * 100))
    end
end

function RimuruAbilityBook:GetRegenLevel()
    return self.dish_samples >= self:GetEffectiveThreshold(REGEN_DISH_THRESHOLD) and 3
        or self.meat_samples >= self:GetEffectiveThreshold(REGEN_MEAT_THRESHOLD) and 2
        or self.food_samples >= self:GetEffectiveThreshold(REGEN_FOOD_THRESHOLD) and 1
        or 0
end

function RimuruAbilityBook:AddFoodSample(is_meat, is_dish)
    if self.regen_level >= 3 then return false end
    local food_threshold = self:GetEffectiveThreshold(REGEN_FOOD_THRESHOLD)
    local meat_threshold = self:GetEffectiveThreshold(REGEN_MEAT_THRESHOLD)
    local dish_threshold = self:GetEffectiveThreshold(REGEN_DISH_THRESHOLD)
    if self.food_samples < food_threshold then
        self.food_samples = math.min(food_threshold, self.food_samples + 1)
    end
    if is_meat and self.meat_samples < meat_threshold then
        self.meat_samples = math.min(meat_threshold, self.meat_samples + 1)
    end
    if is_dish and self.dish_samples < dish_threshold then
        self.dish_samples = math.min(dish_threshold, self.dish_samples + 1)
    end
    local old = self.regen_level
    self.regen_level = self:GetRegenLevel()
    self:SyncNetState()
    return self.regen_level > old
end

function RimuruAbilityBook:AddWaterSample(amount)
    local old = self.water_absorption_unlocked
    if old then return false end
    self.water_samples = math.min(WATER_SAMPLE_THRESHOLD, self.water_samples + math.max(0, amount or 0))
    self.water_absorption_unlocked = self.water_samples >= self:GetEffectiveThreshold(WATER_SAMPLE_THRESHOLD)
    if self.water_absorption_unlocked and self.inst.components.sanity ~= nil then
        self.inst.components.sanity.no_moisture_penalty = true
    end
    self:RefreshAutomaticMagicUnlocks(false)
    if self.water_absorption_unlocked then self.inst:AddTag("stronggrip") end
    self:SyncNetState()
    return not old and self.water_absorption_unlocked
end

function RimuruAbilityBook:AddElectricSample(amount)
    local old = self:IsElectricImmune()
    if old then return false end
    self.electric_samples = math.min(MAX_ELECTRIC_SAMPLES, self.electric_samples + math.max(0, amount or 0))
    if self:IsElectricImmune() then
        self.inst:AddTag("electricdamageimmune")
        self._rimuru_added_electricimmune = true
    end
    self:SyncNetState()
    return not old and self:IsElectricImmune()
end

function RimuruAbilityBook:RefreshNightVisionEffect()
    -- 用角色自身的暖色光源照亮附近世界，不再依赖全屏夜视滤镜。
    if self.inst.Light ~= nil then
        self.inst.Light:Enable(self.mole_nightvision_active
            and TheWorld ~= nil and TheWorld.state.isnight
            and not self.inst:HasTag("playerghost")
            and not (self.inst._rimuru_in_palace ~= nil
                and self.inst._rimuru_in_palace:value()))
    end
end

function RimuruAbilityBook:SetNightVisionActive(enabled, silent)
    enabled = enabled == true
    if enabled and not self.mole_nightvision_unlocked then
        if not silent and self.inst.components.talker ~= nil then
            self.inst.components.talker:Say(L("《报告。尚未解析鼹鼠的夜视能力。》"))
        end
        return false
    end
    self.mole_nightvision_active = enabled
    self:SyncNetState()
    self:RefreshNightVisionEffect()
    if not silent and self.inst.components.talker ~= nil then
        self.inst.components.talker:Say(enabled
            and L("《告。夜视已待命，将在夜晚自动开启。》")
            or L("《告。夜视已关闭。》"))
    end
    return true
end

function RimuruAbilityBook:ToggleNightVision()
    return self:SetNightVisionActive(not self.mole_nightvision_active, false)
end

function RimuruAbilityBook:AddMimicCreature(prefab)
    local newly_unlocked = {}
    self.mimic_kills = self.mimic_kills + 1
    local sampled_form = MIMIC_DEFS.by_prefab[prefab]
    if sampled_form ~= nil then
        self.mimic_species[prefab] = true
    end
    if prefab == "deerclops" or prefab == "bearger" or prefab == "moose" or prefab == "dragonfly" then
        self.seasonal_boss_devoured[prefab] = true
        self:UnlockMagic("seasonal_tornado", false)
    end
    if prefab == "mole" and not self.mole_nightvision_unlocked then
        self.mole_nightvision_unlocked = true
        self:SetNightVisionActive(true, true)
    end
    newly_unlocked = self:UnlockEligibleMimics()
    self:SyncNetState()
    return newly_unlocked
end

function RimuruAbilityBook:IsBossMimic()
    local form_def = MIMIC_DEFS.by_id[self.mimic_form]
    return form_def ~= nil and form_def.is_boss == true
end

function RimuruAbilityBook:PlayMimicFlavorAnimation()
    local form_def = MIMIC_DEFS.by_id[self.mimic_form]
    local sequences = form_def ~= nil and form_def.flavor_sequences or nil
    if sequences == nil or #sequences == 0 or form_def.is_boss then return false end
    local index = math.random(#sequences)
    if self.inst._rimuru_mimic_flavor_index ~= nil then
        self.inst._rimuru_mimic_flavor_index:set(index)
    end
    if self.inst._rimuru_mimic_flavor_seq ~= nil then
        self.inst._rimuru_mimic_flavor_seq:set((self.inst._rimuru_mimic_flavor_seq:value() + 1) % 256)
    end
    return true
end

local BOSS_ATTACK_CANT_TAGS = { "INLIMBO", "playerghost", "FX", "DECOR", "notarget" }
local BEARGER_WORKABLE_TAGS = { "CHOP_workable", "DIG_workable", "HAMMER_workable", "MINE_workable" }

local function SpawnBossFx(prefab, x, z, scale, rotation)
    local fx = SpawnPrefab(prefab)
    if fx ~= nil then
        fx.Transform:SetPosition(x, 0, z)
        if scale ~= nil then fx.Transform:SetScale(scale * 2, scale * 2, scale * 2) end
        if rotation ~= nil then fx.Transform:SetRotation(rotation) end
    end
    return fx
end

local function SpawnBeargerImpact(x, z, radius)
    SpawnBossFx("groundpoundring_fx", x, z, math.sqrt(radius / 12))
    for index = 1, 8 do
        local angle = index * PI / 4
        SpawnBossFx("groundpound_fx", x + math.cos(angle) * radius * .65,
            z + math.sin(angle) * radius * .65, 1)
    end
end

function RimuruAbilityBook:DoBossAreaDamage(primary, radius, damage, stimuli, onhit)
    -- Only used by the ordinary boss attack; keep its existing reach.
    radius = radius * 2
    damage = damage + self.magic / 10
    local x, y, z = primary.Transform:GetWorldPosition()
    for _, target in ipairs(TheSim:FindEntities(x, y, z, radius,
        { "_combat", "_health" }, BOSS_ATTACK_CANT_TAGS)) do
        if target ~= self.inst and target ~= primary
            and target.components.health ~= nil and not target.components.health:IsDead()
            and self.inst.components.combat:CanTarget(target) then
            target.components.combat:GetAttacked(self.inst, damage, nil, stimuli)
            if onhit ~= nil then onhit(target) end
        end
    end
    if onhit ~= nil then onhit(primary) end
end

function RimuruAbilityBook:HandleBossMimicAttack(target)
    if target == nil or not target:IsValid() then return end
    local form = self.mimic_form
    local attack_sounds = {
        deerclops = "dontstarve/creatures/deerclops/attack",
        bearger = "dontstarve_DLC001/creatures/bearger/attack",
        moose = "dontstarve_DLC001/creatures/moose/attack",
        dragonfly = "dontstarve_DLC001/creatures/dragonfly/swipe",
    }
    if attack_sounds[form] ~= nil then self.inst.SoundEmitter:PlaySound(attack_sounds[form]) end
    if form == "deerclops" then
        local tx, _, tz = target.Transform:GetWorldPosition()
        SpawnBossFx("deerclops_icespike_fx", tx, tz, 1.25)
        self:DoBossAreaDamage(target, TUNING.DEERCLOPS_ATTACK_RANGE or 6,
            TUNING.DEERCLOPS_DAMAGE or 75, "cold", function(v)
                if v.components.freezable ~= nil then
                    v.components.freezable:AddColdness(2)
                end
            end)
    elseif form == "bearger" then
        local x, y, z = target.Transform:GetWorldPosition()
        SpawnBossFx("bearger_swipe_fx", x, z, 1.15, self.inst.Transform:GetRotation())
        SpawnBeargerImpact(x, z, 9)
        self:DoBossAreaDamage(target, 4.5, (TUNING.BEARGER_DAMAGE or 100) * .65, nil)
        for _, workable in ipairs(TheSim:FindEntities(x, y, z, 4.5,
            nil, { "INLIMBO", "insect" }, BEARGER_WORKABLE_TAGS)) do
            if workable.components.workable ~= nil
                and workable.components.workable:CanBeWorked()
                and workable.components.workable.action ~= ACTIONS.NET then
                workable.components.workable:Destroy(self.inst)
            end
        end
    elseif form == "moose" then
        if target.components.inventory ~= nil and not target:HasTag("stronggrip") then
            local item = target.components.inventory:GetEquippedItem(EQUIPSLOTS.HANDS)
            if item ~= nil and not item:HasTag("nosteal") then
                target.components.inventory:DropItem(item)
            end
        end
        target:PushEvent("knockback", {
            knocker = self.inst,
            radius = TUNING.MOOSE_ATTACK_RANGE or 5,
            strengthmult = 1,
        })
    elseif form == "dragonfly" then
        local x, _, z = self.inst.Transform:GetWorldPosition()
        SpawnBossFx("attackfire_fx", x, z, 1.3, self.inst.Transform:GetRotation())
        if target.components.burnable ~= nil and not target.components.burnable:IsBurning() then
            target.components.burnable:Ignite(true, self.inst)
        end
    end
end

function RimuruAbilityBook:LockBossCast(duration)
    local locomotor = self.inst.components.locomotor
    if locomotor == nil then return end
    self._boss_cast_token = (self._boss_cast_token or 0) + 1
    local token = self._boss_cast_token
    locomotor:Stop()
    locomotor:SetExternalSpeedMultiplier(self.inst, "rimuru_boss_cast", 0)
    self.inst:DoTaskInTime(duration, function(inst)
        if self._boss_cast_token == token and inst.components.locomotor ~= nil then
            inst.components.locomotor:RemoveExternalSpeedMultiplier(inst, "rimuru_boss_cast")
        end
    end)
end

function RimuruAbilityBook:UseBossMimicSkill()
    local form = self.mimic_form
    local form_def = MIMIC_DEFS.by_id[form]
    if form_def == nil or not form_def.is_boss then
        if self.inst.components.talker ~= nil then
            self.inst.components.talker:Say(L("《告。当前并非Boss拟态。》"))
        end
        return false
    end
    local now = GetTime()
    if self._boss_skill_ready_time ~= nil and now < self._boss_skill_ready_time then
        if self.inst.components.talker ~= nil then
            self.inst.components.talker:Say(string.format(L("《告。第一特技冷却尚余%.1f秒。》"), self._boss_skill_ready_time - now))
        end
        return false
    end
    self._boss_skill_ready_time = now + 8
    self:LockBossCast(.8)
    self.inst.SoundEmitter:PlaySound(form == "deerclops" and "dontstarve/creatures/deerclops/attack"
        or form == "bearger" and "dontstarve_DLC001/creatures/bearger/attack"
        or form == "moose" and "dontstarve_DLC001/creatures/moose/honk"
        or "dontstarve_DLC001/creatures/dragonfly/buttstomp_voice")
    local x, y, z = self.inst.Transform:GetWorldPosition()
    if form == "deerclops" then
        self.inst.SoundEmitter:PlaySound("dontstarve/creatures/deerclops/ice_small")
        SpawnBossFx("deerclops_icespike_fx", x, z, 1.4)
        for index = 1, 8 do
            local angle = index * PI / 4
            SpawnBossFx("deerclops_icespike_fx", x + math.cos(angle) * 6.4,
                z + math.sin(angle) * 6.4, 1.15)
        end
    elseif form == "bearger" then
        self.inst.SoundEmitter:PlaySound("dontstarve_DLC001/creatures/bearger/groundpound")
        SpawnBeargerImpact(x, z, 6.5)
    elseif form == "moose" then
        self.inst.SoundEmitter:PlaySound("dontstarve_DLC001/creatures/moose/swhoosh")
    elseif form == "dragonfly" then
        self.inst.SoundEmitter:PlaySound("dontstarve_DLC001/creatures/dragonfly/buttstomp")
        SpawnBossFx("tauntfire_fx", x, z, 1.3, self.inst.Transform:GetRotation())
        for ring = 1, 3 do
                local radius = 1.5 + (ring - 1) * 2
            SpawnBossFx("firering_fx", x, z, math.max(.6, radius / 5))
            for index = 1, 8 do
                local angle = index * PI / 4
                SpawnBossFx("firesplash_fx", x + math.cos(angle) * radius,
                    z + math.sin(angle) * radius, 1)
            end
        end
    end
    local radius = form == "deerclops" and (TUNING.DEERCLOPS_ATTACK_RANGE or 8)
        or form == "bearger" and 6.5
        or form == "moose" and (TUNING.MOOSE_ATTACK_RANGE or 5.5)
        or 5.5
    local targets = TheSim:FindEntities(x, y, z, radius,
        { "_combat", "_health" }, BOSS_ATTACK_CANT_TAGS)
    for _, target in ipairs(targets) do
        if target ~= self.inst and target.components.health ~= nil
            and not target.components.health:IsDead()
            and self.inst.components.combat:CanTarget(target) then
            if form == "deerclops" then
                target.components.combat:GetAttacked(self.inst, (TUNING.DEERCLOPS_DAMAGE or 75) + self.magic / 10, nil, "cold")
                if target.components.freezable ~= nil then target.components.freezable:AddColdness(3) end
            elseif form == "bearger" then
                target.components.combat:GetAttacked(self.inst, (TUNING.BEARGER_DAMAGE or 100) * 1.25 + self.magic / 10)
            elseif form == "moose" then
                target.components.combat:GetAttacked(self.inst, (TUNING.MOOSE_DAMAGE or 75) * .6 + self.magic / 10)
                if target.components.inventory ~= nil and not target:HasTag("stronggrip") then
                    local item = target.components.inventory:GetEquippedItem(EQUIPSLOTS.HANDS)
                    if item ~= nil and not item:HasTag("nosteal") then target.components.inventory:DropItem(item) end
                end
                target:PushEvent("knockback", { knocker = self.inst, radius = radius, strengthmult = 1.25 })
            elseif form == "dragonfly" then
                target.components.combat:GetAttacked(self.inst, (TUNING.DRAGONFLY_DAMAGE or 75) * .75 + self.magic / 10, nil, "fire")
                if target.components.burnable ~= nil and not target.components.burnable:IsBurning() then
                    target.components.burnable:Ignite(true, self.inst)
                end
            end
        end
    end
    if form == "bearger" then
        for _, workable in ipairs(TheSim:FindEntities(x, y, z, 12,
            nil, { "INLIMBO", "insect" }, BEARGER_WORKABLE_TAGS)) do
            if workable.components.workable ~= nil and workable.components.workable:CanBeWorked()
                and workable.components.workable.action ~= ACTIONS.NET then
                workable.components.workable:Destroy(self.inst)
            end
        end
    end
    if self.inst._rimuru_boss_skill_seq ~= nil then
        self.inst._rimuru_boss_skill_seq:set((self.inst._rimuru_boss_skill_seq:value() + 1) % 256)
    end
    ShakeAllCameras(CAMERASHAKE.FULL, .45, .035, .60, self.inst, 26)
    return true
end

function RimuruAbilityBook:UseBossMimicSecondarySkill()
    local form = self.mimic_form
    local form_def = MIMIC_DEFS.by_id[form]
    if form_def == nil or not form_def.is_boss then
        if self.inst.components.talker ~= nil then
            self.inst.components.talker:Say(L("《告。当前并非Boss拟态。》"))
        end
        return false
    end
    local now = GetTime()
    if self._boss_secondary_ready_time ~= nil and now < self._boss_secondary_ready_time then
        if self.inst.components.talker ~= nil then
            self.inst.components.talker:Say(string.format(L("《告。第二特技冷却尚余%.1f秒。》"),
                self._boss_secondary_ready_time - now))
        end
        return false
    end
    self._boss_secondary_ready_time = now + 10
    self:LockBossCast(form == "deerclops" and 1.1 or .8)
    local x, y, z = self.inst.Transform:GetWorldPosition()
    local angle = self.inst.Transform:GetRotation() * DEGREES
    local dx, dz = math.cos(angle), -math.sin(angle)
    if form == "deerclops" then
        self.inst.SoundEmitter:PlaySound("dontstarve/creatures/deerclops/attack")
        self.inst.SoundEmitter:PlaySound("dontstarve/creatures/deerclops/ice_small")
        -- Vanilla mutated Deerclops laser uses ten .75-unit steps.
        local hit = {}
        for step = 1, 10 do
            local distance = step * .75 + 1.25
            local px, pz = x + dx * distance, z + dz * distance
            SpawnBossFx("deerclops_icespike_fx", px, pz, 1)
            self:DoMagicDamage(px, pz, 1, (TUNING.DEERCLOPS_DAMAGE or 75) * .7, "cold",
                function(target)
                    if target.components.freezable ~= nil then target.components.freezable:AddColdness(2) end
                end, hit)
        end
    elseif form == "bearger" then
        self.inst.SoundEmitter:PlaySound("dontstarve_DLC001/creatures/bearger/attack")
        self.inst.SoundEmitter:PlaySound("dontstarve_DLC001/creatures/bearger/swhoosh")
        local px, pz = x + dx * 2.5, z + dz * 2.5
        SpawnBossFx("bearger_swipe_fx", px, pz, 1.45, self.inst.Transform:GetRotation())
        SpawnBossFx("groundpoundring_fx", px, pz, .55)
        self:DoMagicDamage(px, pz, 2.5, (TUNING.BEARGER_DAMAGE or 100) * 1.35)
    elseif form == "moose" then
        self.inst.SoundEmitter:PlaySound("dontstarve_DLC001/creatures/moose/attack")
        self.inst.SoundEmitter:PlaySound("dontstarve_DLC001/creatures/moose/flap")
        self.inst.SoundEmitter:PlaySound("dontstarve_DLC001/creatures/moose/swhoosh")
        local hit = {}
        for step = 1, 3 do
            local px, pz = x + dx * step * 1.5, z + dz * step * 1.5
            for _, target in ipairs(TheSim:FindEntities(px, y, pz, 1,
                { "_combat", "_health" }, BOSS_ATTACK_CANT_TAGS)) do
                if target ~= self.inst and not hit[target.GUID]
                    and self.inst.components.combat:CanTarget(target) then
                    hit[target.GUID] = true
                    target.components.combat:GetAttacked(self.inst, (TUNING.MOOSE_DAMAGE or 75) * .65 + self.magic / 10)
                    target:PushEvent("knockback", { knocker = self.inst, radius = 4, strengthmult = 1.5 })
                end
            end
        end
    elseif form == "dragonfly" then
        self.inst.SoundEmitter:PlaySound("dontstarve_DLC001/creatures/dragonfly/vomitrumble")
        self.inst.SoundEmitter:PlaySound("dontstarve_DLC001/creatures/dragonfly/vomit")
        SpawnBossFx("vomitfire_fx", x, z, 1.3, self.inst.Transform:GetRotation())
        local hit = {}
        for step = 1, 5 do
            local px, pz = x + dx * step, z + dz * step
            SpawnBossFx("firesplash_fx", px, pz, 1)
            self:DoMagicDamage(px, pz, 1, (TUNING.DRAGONFLY_DAMAGE or 75) * .55, "fire",
                function(target)
                    if target.components.burnable ~= nil and not target.components.burnable:IsBurning() then
                        target.components.burnable:Ignite(true, self.inst)
                    end
                end, hit)
        end
    end
    if self.inst._rimuru_boss_secondary_skill_seq ~= nil then
        self.inst._rimuru_boss_secondary_skill_seq:set((self.inst._rimuru_boss_secondary_skill_seq:value() + 1) % 256)
    end
    ShakeAllCameras(CAMERASHAKE.FULL, .40, .032, .52, self.inst, 26)
    return true
end

-- F uses the boss's native basic attack without requiring a mouse target.
-- When no enemy is in the forward arc the animation/effect still plays, so it
-- behaves like a forced attack rather than silently failing target selection.
function RimuruAbilityBook:UseBossForcedAttack()
    local form_def = MIMIC_DEFS.by_id[self.mimic_form]
    if form_def == nil or not form_def.is_boss then return false end
    local now = GetTime()
    if self._boss_attack_ready_time ~= nil and now < self._boss_attack_ready_time then
        return false
    end
    self._boss_attack_ready_time = now + 1.2
    local x, y, z = self.inst.Transform:GetWorldPosition()
    local angle = self.inst.Transform:GetRotation() * DEGREES
    local cx, cz = x + math.cos(angle) * 3, z - math.sin(angle) * 3
    local nearest, nearest_dsq
    for _, target in ipairs(TheSim:FindEntities(cx, y, cz, 9,
        { "_combat", "_health" }, BOSS_ATTACK_CANT_TAGS)) do
        if target ~= self.inst and target.components.health ~= nil
            and not target.components.health:IsDead()
            and self.inst.components.combat:CanTarget(target) then
            local dsq = self.inst:GetDistanceSqToInst(target)
            if nearest_dsq == nil or dsq < nearest_dsq then
                nearest, nearest_dsq = target, dsq
            end
        end
    end
    if nearest ~= nil then
        self.inst.components.combat:DoAttack(nearest)
    else
        local form = self.mimic_form
        self.inst.SoundEmitter:PlaySound(form == "deerclops" and "dontstarve/creatures/deerclops/attack"
            or form == "bearger" and "dontstarve_DLC001/creatures/bearger/attack"
            or form == "moose" and "dontstarve_DLC001/creatures/moose/attack"
            or "dontstarve_DLC001/creatures/dragonfly/swipe")
        if form == "deerclops" then
            SpawnBossFx("deerclops_icespike_fx", cx, cz, 1.15)
        elseif form == "bearger" then
            SpawnBossFx("bearger_swipe_fx", cx, cz, 1.15, self.inst.Transform:GetRotation())
        elseif form == "moose" then
            SpawnBossFx("groundpoundring_fx", cx, cz, .45)
        else
            SpawnBossFx("attackfire_fx", cx, cz, 1.2, self.inst.Transform:GetRotation())
        end
    end
    if self.inst._rimuru_boss_attack_seq ~= nil then
        self.inst._rimuru_boss_attack_seq:set((self.inst._rimuru_boss_attack_seq:value() + 1) % 256)
    end
    return true
end

function RimuruAbilityBook:UseBossWheelSkill(skill_id)
    if skill_id == "attack" then return self:UseBossForcedAttack() end
    if skill_id == "primary" then return self:UseBossMimicSkill() end
    if skill_id == "secondary" then return self:UseBossMimicSecondarySkill() end
    local extra_index = type(skill_id) == "string" and tonumber(string.match(skill_id, "^extra:(%d+)$")) or nil
    if extra_index ~= nil then return self:UseBossExtraSkill(extra_index) end
    return false
end

function RimuruAbilityBook:UseBossExtraSkill(index)
    local form = self.mimic_form
    local form_def = MIMIC_DEFS.by_id[form]
    local skill = form_def ~= nil and form_def.extra_skills ~= nil and form_def.extra_skills[index] or nil
    if skill == nil or not form_def.is_boss then return false end
    self._boss_extra_ready_time = self._boss_extra_ready_time or {}
    local now = GetTime()
    local ready = self._boss_extra_ready_time[skill.id] or 0
    if now < ready then
        if self.inst.components.talker ~= nil then
            self.inst.components.talker:Say(string.format(L("《告。%s冷却尚余%.1f秒。》"), skill.label, ready - now))
        end
        return false
    end
    self._boss_extra_ready_time[skill.id] = now + 6
    if skill.id ~= "charge" and skill.id ~= "glide" then
        self:LockBossCast(skill.id == "summon_lavae" and 2.3
            or skill.id == "yawn" and 1.8
            or skill.id == "icelance" and 1.5 or .8)
    end
    local x, y, z = self.inst.Transform:GetWorldPosition()
    local angle = self.inst.Transform:GetRotation() * DEGREES
    local dx, dz = math.cos(angle), -math.sin(angle)
    if form == "deerclops" then
        self.inst.SoundEmitter:PlaySound("dontstarve/creatures/deerclops/attack")
        if skill.id == "icelance" then
            local range = TUNING.MUTATED_DEERCLOPS_ICELANCE_RANGE
            local px, pz = x + dx * (range ~= nil and range.max or 14),
                z + dz * (range ~= nil and range.max or 14)
            self.inst.SoundEmitter:PlaySound("rifts3/mutated_deerclops/ice_throw_f13")
            local ping = SpawnPrefab("deerclops_icelance_ping_fx")
            if ping ~= nil then
                ping.Transform:SetPosition(px, 0, pz)
                ping.Transform:SetScale(2, 2, 2)
            end
            self.inst:DoTaskInTime(.9, function(inst)
                if ping ~= nil and ping:IsValid() then
                    if ping.KillFX ~= nil then ping:KillFX() else ping:Remove() end
                end
                inst.SoundEmitter:PlaySound("rifts3/mutated_deerclops/ice_throw_f47")
                SpawnBossFx("deerclops_impact_circle_fx", px, pz, 1.15)
                self:DoMagicDamage(px, pz, 5.5, (TUNING.DEERCLOPS_DAMAGE or 75) * .9, "cold",
                    function(target)
                        if target.components.freezable ~= nil then target.components.freezable:AddColdness(4) end
                    end)
            end)
        else
            ShakeAllCameras(CAMERASHAKE.FULL, .35, .025, .45, self.inst, 24)
        end
    elseif form == "bearger" then
        if skill.id == "yawn" then
            self.inst.SoundEmitter:PlaySound("dontstarve_DLC001/creatures/bearger/yawn")
            for _, target in ipairs(TheSim:FindEntities(x, y, z, TUNING.BEARGER_YAWN_RANGE or 25,
                { "_combat", "_health" }, BOSS_ATTACK_CANT_TAGS)) do
                if target ~= self.inst and self.inst.components.combat:CanTarget(target) then
                    if target.components.grogginess ~= nil then
                        target.components.grogginess:AddGrogginess(5, 8)
                    elseif target.components.sleeper ~= nil then
                        target.components.sleeper:AddSleepiness(5, 8)
                    end
                end
            end
        elseif skill.id == "charge" then
            self.inst.SoundEmitter:PlaySound("dontstarve_DLC001/creatures/bearger/attack")
            self.inst.SoundEmitter:PlaySound("dontstarve_DLC001/creatures/bearger/step_stomp")
            for step = 1, 12 do
                local px, pz = x + dx * step * 2.2, z + dz * step * 2.2
                SpawnBeargerImpact(px, pz, 2.4)
                self:DoMagicDamage(px, pz, 2.5, (TUNING.BEARGER_DAMAGE or 100) * .8)
                for _, workable in ipairs(TheSim:FindEntities(px, y, pz, 2.5,
                    nil, {"INLIMBO","insect"}, BEARGER_WORKABLE_TAGS)) do
                    if workable.components.workable ~= nil and workable.components.workable:CanBeWorked() then
                        workable.components.workable:Destroy(self.inst)
                    end
                end
            end
        else
            self.inst.SoundEmitter:PlaySound("dontstarve_DLC001/creatures/bearger/attack")
            self.inst.SoundEmitter:PlaySound("dontstarve_DLC001/creatures/bearger/swhoosh")
            local px, pz = x + dx * 2.5, z + dz * 2.5
            SpawnBossFx("bearger_swipe_fx", px, pz, 1.35, self.inst.Transform:GetRotation())
            local mult = skill.id == "combo2" and 1.35 or 1
            self:DoMagicDamage(px, pz, 2.5, (TUNING.BEARGER_DAMAGE or 100) * mult)
        end
    elseif form == "moose" then
        self.inst.SoundEmitter:PlaySound(skill.id == "glide"
            and "dontstarve_DLC001/creatures/moose/flap" or "dontstarve_DLC001/creatures/moose/idle")
    elseif form == "dragonfly" then
        if skill.id == "enrage" then
            self.inst.SoundEmitter:PlaySound("dontstarve_DLC001/creatures/dragonfly/taunt")
            self.inst.SoundEmitter:PlaySound("dontstarve_DLC001/creatures/dragonfly/buttstomp")
            SpawnBossFx("firering_fx", x, z, 1.5)
            self:DoMagicDamage(x, z, 5.5, TUNING.DRAGONFLY_DAMAGE or 75, "fire",
                function(target)
                    if target.components.burnable ~= nil and not target.components.burnable:IsBurning() then
                        target.components.burnable:Ignite(true, self.inst)
                    end
                end)
        else
            self.inst.SoundEmitter:PlaySound("dontstarve_DLC001/creatures/dragonfly/vomitrumble")
            for i = 1, 2 do
                local lavae = SpawnPrefab("lavae_pet")
                if lavae ~= nil then
                    lavae.Transform:SetPosition(x + (i == 1 and -2 or 2), 0, z + 1)
                    if lavae.components.follower ~= nil then lavae.components.follower:SetLeader(self.inst) end
                end
            end
        end
    end
    if self.inst._rimuru_boss_extra_index ~= nil then self.inst._rimuru_boss_extra_index:set(index) end
    if self.inst._rimuru_boss_extra_seq ~= nil then
        self.inst._rimuru_boss_extra_seq:set((self.inst._rimuru_boss_extra_seq:value() + 1) % 256)
    end
    return true
end

function RimuruAbilityBook:RefreshBossMimicEffects()
    local form_def = MIMIC_DEFS.by_id[self.mimic_form]
    local locomotor = self.inst.components.locomotor
    if locomotor ~= nil then
        locomotor:RemoveExternalSpeedMultiplier(self.inst, "rimuru_boss_mimic")
        if form_def ~= nil and form_def.is_boss and form_def.native_speed ~= nil then
            local speed = type(form_def.native_speed) == "function" and form_def.native_speed() or form_def.native_speed
            locomotor:SetExternalSpeedMultiplier(self.inst, "rimuru_boss_mimic", speed / self._base_run_speed)
        end
    end
end

function RimuruAbilityBook:SetMimicForm(form)
    local form_def = MIMIC_DEFS.by_id[form]
    local old_form_def = MIMIC_DEFS.by_id[self.mimic_form]
    local unlocked = form_def ~= nil and self.mimic_forms[form] == true
    if form ~= "human" and not (self.mimic_unlocked and unlocked) then
        return false
    end
    if form ~= "human" and self.flight_active and not form_def.can_fly then
        self:SetFlightActive(false, true)
    end
    local devourer = self.inst.components.rimuru_devourer
    if form_def ~= nil and form_def.is_boss
        and (old_form_def == nil or not old_form_def.is_boss)
        and devourer ~= nil then
        if not devourer:StowHandItemForRestrictedForm() then return false end
    end
    self.mimic_form = form
    if old_form_def ~= nil and old_form_def.is_boss
        and (form_def == nil or not form_def.is_boss)
        and devourer ~= nil and not devourer:IsSlimeMode() then
        devourer:RestoreHandItemAfterRestrictedForm()
    end
    if form == "dragonfly" then
        self.inst.SoundEmitter:PlaySound("dontstarve_DLC001/creatures/dragonfly/fly", "rimuru_dragonfly_flying")
    else
        self.inst.SoundEmitter:KillSound("rimuru_dragonfly_flying")
    end
    self:RefreshBossMimicEffects()
    if form_def ~= nil and form_def.is_boss then
        self.inst:StartUpdatingComponent(self)
    elseif not self.flight_active and not self.spider_web_unlocked then
        self.inst:StopUpdatingComponent(self)
    end
    self:ApplyMimicAffinity()
    if self.flight_active then
        if form == "human" then
            SpawnFlightWings(self)
        else
            RemoveFlightWings(self)
        end
    end
    if self.inst.components.combat ~= nil then
        local damage = form_def ~= nil and form_def.damage ~= nil and form_def.damage() or nil
        local multiplier = form_def ~= nil and form_def.damage_multiplier or 2
        local final_damage = damage ~= nil and damage * multiplier
            or self:GetBaseUnarmedDamage()
        if form_def ~= nil and form_def.is_boss then final_damage = final_damage + self.magic / 10 end
        self.inst.components.combat:SetDefaultDamage(final_damage)
        if form_def ~= nil then
            local attack_range = form_def.attack_range or (form_def.is_boss and 4 or 3)
            self.inst.components.combat:SetRange(attack_range, attack_range + 1)
        else
            self.inst.components.combat:SetRange(self._base_attack_range, self._base_hit_range)
        end
    end
    self:SyncNetState()
    return true
end

local MAGIC_CANT_TAGS = { "INLIMBO", "playerghost", "FX", "DECOR", "notarget" }

function RimuruAbilityBook:GetBlackThunderDamage()
    return 360 + self.max_magic
end

function RimuruAbilityBook:GetBlackFlameDamage()
    return 180 + self.max_magic / 2
end

function RimuruAbilityBook:GetWaterIceFreezeTime(target)
    local base = target ~= nil and target.components.freezable ~= nil
        and target.components.freezable.wearofftime or 10
    return base * 1.5 + self.max_magic / 100
end

function RimuruAbilityBook:DoMagicDamage(x, z, radius, damage, stimuli, onhit, seen)
    if self:IsBossMimic() then
        damage = damage + self.magic / 10
    end
    for _, target in ipairs(TheSim:FindEntities(x, 0, z, radius, { "_combat", "_health" }, MAGIC_CANT_TAGS)) do
        if target ~= self.inst and target.components.combat ~= nil
            and target.components.health ~= nil and not target.components.health:IsDead()
            and (seen == nil or not seen[target.GUID])
            and self.inst.components.combat:CanTarget(target) then
            if seen ~= nil then seen[target.GUID] = true end
            target.components.combat:GetAttacked(self.inst, damage, nil, stimuli)
            if onhit ~= nil and target:IsValid() then
                onhit(target)
            end
        end
    end
end

local function IgniteInRadius(source, x, z, radius, seen)
    for _, target in ipairs(TheSim:FindEntities(x, 0, z, radius, nil, MAGIC_CANT_TAGS)) do
        if target ~= source and (seen == nil or not seen[target.GUID])
            and target.components.burnable ~= nil then
            if seen ~= nil then seen[target.GUID] = true end
            if not target.components.burnable:IsBurning() then
                target.components.burnable:Ignite(true, source)
            end
        end
    end
end

local function FreezeInRadius(source, x, z, radius, coldness, seen, freezetimefn)
    for _, target in ipairs(TheSim:FindEntities(x, 0, z, radius, nil, MAGIC_CANT_TAGS)) do
        if target ~= source and (seen == nil or not seen[target.GUID])
            and target.components.freezable ~= nil then
            if seen ~= nil then seen[target.GUID] = true end
            local freeze_time = freezetimefn ~= nil and freezetimefn(target) or nil
            target.components.freezable:AddColdness(coldness or 2, freeze_time)
        end
    end
end

local function ExtinguishInRadius(source, x, z, radius)
    for _, target in ipairs(TheSim:FindEntities(x, 0, z, radius, nil, MAGIC_CANT_TAGS)) do
        if target ~= source and target.components.burnable ~= nil
            and (target.components.burnable:IsBurning()
                or target.components.burnable:IsSmoldering()) then
            target.components.burnable:Extinguish(true)
        end
    end
end

-- Networked projectile presentation with server-authoritative path effects.
-- Twenty updates per second are enough to catch small world objects while
-- keeping all damage, ignition and freezing decisions on the server.
local function LaunchLinearMagic(self, spell_id, start_x, start_z, end_x, end_z, speed, onstep, onimpact)
    local dx, dz = end_x - start_x, end_z - start_z
    local distance = math.sqrt(dx * dx + dz * dz)
    -- Player-requested slower presentation: same target takes twice as long.
    local duration = math.max(.50, distance / math.max(1, speed or 12) * 2)
    local elapsed = 0
    local projectile = SpawnPrefab("rimuru_magic_vfx")
    if projectile ~= nil then
        projectile.Transform:SetPosition(start_x, .35, start_z)
        local visual_scale = (spell_id == "black_flame" or spell_id == "water_ice_spear")
            and 2.25 or 1.50
        projectile.Transform:SetScale(visual_scale, visual_scale, visual_scale)
        -- The authored projectile frames point to screen-right. Billboards do
        -- not visually rotate with Transform rotation, so lay projectile
        -- phases on the world plane before aligning that axis to the path.
        projectile.AnimState:SetOrientation(ANIM_ORIENTATION.OnGround)
        -- 素材统一朝右，按实际施法方向旋转：向上释放就朝上，向下释放
        -- 就朝下。不要再额外叠加固定角度补偿。
        projectile.Transform:SetRotation(self.inst:GetAngleToPoint(end_x, 0, end_z))
        -- v2 uses start / reusable mid-flight / impact phases. Each authored
        -- phase plays at half speed, and the middle four frames loop until hit.
        if projectile.SetSpell ~= nil then projectile:SetSpell(spell_id .. "_cast", false) end
        if projectile.SetPlaybackRate ~= nil then projectile:SetPlaybackRate(.5) end
        if projectile.SetLifetime ~= nil then projectile:SetLifetime(duration + .55) end
        projectile:DoTaskInTime(math.min(.48, duration * .4), function(fx)
            if fx:IsValid() and fx.SetSpell ~= nil then
                fx:SetSpell(spell_id .. "_fly", true)
                if fx.SetPlaybackRate ~= nil then fx:SetPlaybackRate(.5) end
            end
        end)
    end

    local task
    task = self.inst:DoPeriodicTask(.05, function()
        if not self.inst:IsValid() then
            if task ~= nil then task:Cancel() end
            if projectile ~= nil and projectile:IsValid() then projectile:Remove() end
            return
        end
        elapsed = math.min(duration, elapsed + .05)
        local progress = elapsed / duration
        local px, pz = start_x + dx * progress, start_z + dz * progress
        if projectile ~= nil and projectile:IsValid() then
            projectile.Transform:SetPosition(px, .35, pz)
        end
        if onstep ~= nil then onstep(px, pz) end
        if elapsed >= duration then
            if task ~= nil then task:Cancel() end
            if projectile ~= nil and projectile:IsValid() and projectile.SetSpell ~= nil then
                projectile:SetSpell(spell_id .. "_impact", false)
                if projectile.SetPlaybackRate ~= nil then projectile:SetPlaybackRate(.5) end
            end
            if onimpact ~= nil then onimpact(end_x, end_z) end
        end
    end)
end

local function IsLooseAreaItem(ent)
    local item = ent ~= nil and ent:IsValid() and ent.components.inventoryitem or nil
    return item ~= nil and item.canbepickedup and not item:IsHeld()
        and not ent:IsInLimbo() and not ent:HasTag("irreplaceable")
        and not ent:HasTag("_container")
end

function RimuruAbilityBook:DevourArea(target_x, target_z)
    local inst = self.inst
    if not SkillState.Has(inst, "rimuru_skill_predator_4")
        or not inst:HasTag("rimuru_slime") then
        return false, L("区域吞噬仅在史莱姆形态开放。")
    end
    local area_cost = self:GetMagicCost(50)
    if self.magic < area_cost then return false, L("魔素不足。") end
    local stomach = self:GetStomachItem()
    local container = stomach ~= nil and stomach.components.container or nil
    if container == nil then return false, L("请先召回胃袋空间。") end
    local px, py, pz = inst.Transform:GetWorldPosition()
    local dx, dz = (target_x or px) - px, (target_z or pz) - pz
    if dx * dx + dz * dz > 100.01 then
        return false, L("选定位置超出吞噬距离。")
    end
    target_x, target_z = target_x or px, target_z or pz
    self.magic = self.magic - area_cost
    self:SyncNetState()

    -- Record pre-existing loose items before resources generate their loot.
    -- Only items inside the selected circle and new drops are eligible.
    local before = {}
    local targets = TheSim:FindEntities(target_x, 0, target_z, 12,
        nil, { "INLIMBO", "playerghost" })
    for _, ent in ipairs(targets) do
        if IsLooseAreaItem(ent) then
            before[ent] = ent:GetDistanceSqToPoint(target_x, 0, target_z) <= 100
        end
    end
    for _, ent in ipairs(targets) do
        if ent ~= inst and ent:IsValid()
            and ent:GetDistanceSqToPoint(target_x, 0, target_z) <= 100 then
            local pickable = ent.components.pickable
            local crop = ent.components.crop
            local harvestable = ent.components.harvestable
            local workable = ent.components.workable
            if pickable ~= nil and pickable.canbepicked and pickable.caninteractwith then
                pickable:Pick(TheWorld)
            elseif crop ~= nil and crop:IsReadyForHarvest() then
                crop:Harvest(nil)
            elseif harvestable ~= nil and harvestable:CanBeHarvested() then
                harvestable:Harvest(nil)
            elseif workable ~= nil and workable:CanBeWorked()
                and (workable:GetWorkAction() == ACTIONS.CHOP
                    or workable:GetWorkAction() == ACTIONS.MINE) then
                workable:WorkedBy_Internal(inst, workable:GetWorkLeft())
            end
        end
    end
    local function StoreDrops()
        if not inst:IsValid() or stomach == nil or not stomach:IsValid() then return end
        for _, ent in ipairs(TheSim:FindEntities(target_x, 0, target_z, 12,
                { "_inventoryitem" }, { "INLIMBO" })) do
            if IsLooseAreaItem(ent) and (before[ent] == true or before[ent] == nil) then
                if container:GiveItem(ent) then
                    before[ent] = false
                else
                    ent.Transform:SetPosition(target_x, 0, target_z)
                    before[ent] = false
                end
            end
        end
    end
    StoreDrops()
    inst:DoTaskInTime(0, StoreDrops)
    inst:PushEvent("rimuru_devour_visual")
    if inst.components.talker ~= nil then
        inst.components.talker:Say(L("《告。区域吞噬完成，所得资源已送入胃袋。》"))
    end
    return true
end

function RimuruAbilityBook:DevourCreatureArea(target_x, target_z)
    local inst = self.inst
    if not self.awakened_demon_lord
        or not SkillState.Has(inst, "rimuru_skill_predator_6")
        or not inst:HasTag("rimuru_slime") then
        return false, L("暴食之王仅在觉醒后的史莱姆形态开放。")
    end
    local cost = self:GetMagicCost(50)
    if self.magic < cost then return false, L("魔素不足。") end
    local px, _, pz = inst.Transform:GetWorldPosition()
    target_x, target_z = target_x or px, target_z or pz
    local dx, dz = target_x - px, target_z - pz
    if dx * dx + dz * dz > 100.01 then
        return false, L("选定位置超出吞噬距离。")
    end
    self.magic = self.magic - cost
    self:SyncNetState()
    local devourer = inst.components.rimuru_devourer
    local count = 0
    for _, ent in ipairs(TheSim:FindEntities(target_x, 0, target_z, 10,
            { "_combat", "_health" }, { "INLIMBO", "playerghost", "player", "companion" })) do
        if ent ~= inst and ent:IsValid()
            and ent:GetDistanceSqToPoint(target_x, 0, target_z) <= 100
            and (ent.components.follower == nil
                or ent.components.follower.leader == nil)
            and devourer ~= nil and devourer:CanDevourCreature(ent)
            and devourer:Devour(ent, true) then
            count = count + 1
        end
    end
    inst:PushEvent("rimuru_devour_visual")
    if inst.components.talker ~= nil then
        inst.components.talker:Say(string.format(
            L("《告。暴食之王已完成区域吞噬，共收容%d个生物。》"), count))
    end
    return true
end

function RimuruAbilityBook:CastMagic(id, target_x, target_z)
    local spell = MAGIC_DEFS.by_id[id]
    if id == "constant_temperature" then
        return self:ToggleThermalLock()
    end
    if spell == nil or not self.magic_unlocks[id] then
        return false, L("魔法尚未记录。")
    end
    if id == "area_devour" then
        return self:DevourArea(target_x, target_z)
    elseif id == "gluttony_devour" then
        return self:DevourCreatureArea(target_x, target_z)
    elseif id == "void_space" then
        if not self.awakened_demon_lord or not SkillState.Has(self.inst, "rimuru_skill_stomach_6") then
            return false, L("尚未解锁虚数空间。")
        end
        return self.inst.components.rimuru_void_traveller:Enter()
    elseif id == "rimuru_teleport" then
        return self:TeleportToExplored(target_x, target_z)
    end
    if self.mimic_form ~= "human" or self.inst:HasTag("rimuru_slime") then
        return false, L("我必须得在人形态下才能使用魔法。")
    end
    if id == "sage_proxy" then
        return self.inst.components.rimuru_battleaura:ToggleProxy()
    elseif id == "demon_aura" then
        return self.inst.components.rimuru_battleaura:ToggleAura()
    elseif id == "thought_acceleration" then
        return self.inst.components.rimuru_battleaura:ToggleThoughtAcceleration()
    elseif id == "megiddo" then
        return self.inst.components.rimuru_battleaura:ToggleMegiddo()
    end
    if id == "summon_dragon_sword" then
        return self:SummonDragonSword(spell.mana_cost or 0)
    elseif id == "summon_sage_guide" then
        return self:SummonUniqueItem("rimuru_sage_guide", L("大贤者锦囊"),
            spell.mana_cost or 0)
    elseif id == "summon_stomach_space" then
        return self:SummonUniqueItem("rimuru_stomach_space", L("魔王之胃"),
            spell.mana_cost or 0)
    elseif id == "summon_palace" then
        return self:SummonPalace(spell.mana_cost or 0)
    end
    local cost = self:GetMagicCost(spell.mana_cost or 0)
    if self.magic < cost then
        return false, L("魔素不足。")
    end

    local x, _, z = self.inst.Transform:GetWorldPosition()
    local dx, dz = (target_x or x) - x, (target_z or z) - z
    local distance = math.sqrt(dx * dx + dz * dz)
    -- Directional projectile range comes from the shared spell definition so
    -- the client reticule and the server-authoritative clamp cannot diverge.
    local max_distance = spell.range or 50
    if distance > max_distance then
        dx, dz = dx / distance * max_distance, dz / distance * max_distance
        target_x, target_z = x + dx, z + dz
        distance = max_distance
    else
        target_x, target_z = target_x or x, target_z or z
    end

    self.magic = self.magic - cost
    self:SyncNetState()
    local function SpawnMagicVisual(spell_id, px, pz, scale, lifetime, loop, playback_rate)
        local fx = SpawnPrefab("rimuru_magic_vfx")
        if fx ~= nil then
            fx.Transform:SetPosition(px, 0, pz)
            if scale ~= nil then fx.Transform:SetScale(scale, scale, scale) end
            if fx.SetSpell ~= nil then fx:SetSpell(spell_id, loop) end
            if fx.SetPlaybackRate ~= nil then fx:SetPlaybackRate(playback_rate) end
            if fx.SetLifetime ~= nil and lifetime ~= nil then fx:SetLifetime(lifetime) end
        end
        return fx
    end

    if id == "black_thunder" then
        local cloud = SpawnPrefab("rimuru_storm_cloud_fx")
        if cloud ~= nil then cloud.Transform:SetPosition(target_x, 0, target_z) end
        self.inst:DoTaskInTime(.175, function()
            SpawnMagicVisual(id, target_x, target_z, 5.20, 1.50, false, .8)
            self.inst.SoundEmitter:PlaySound(
                "rimuru_black_thunder/rimuru_black_thunder/black_thunder")
        end)
        self.inst:DoTaskInTime(.8925, function()
            local lightning = SpawnPrefab("lightning")
            if lightning ~= nil then
                lightning.Transform:SetPosition(target_x, 0, target_z)
                lightning.AnimState:SetMultColour(.16, .18, .28, 1)
            end
            self.inst.SoundEmitter:PlaySound("dontstarve/rain/thunder_close")
            self:DoMagicDamage(target_x, target_z, 7.875, self:GetBlackThunderDamage(), "electric", function(target)
                local charged = SpawnPrefab("electricchargedfx")
                if charged ~= nil and charged.SetTarget ~= nil then charged:SetTarget(target) end
            end)
        end)
    elseif id == "black_flame" then
        self.inst.SoundEmitter:PlaySound(
            "rimuru_black_flame/rimuru_black_flame/black_flame")
        local burned, damaged = {}, {}
        LaunchLinearMagic(self, id, x, z, target_x, target_z, 33,
            function(px, pz)
                IgniteInRadius(self.inst, px, pz, 3.45, burned)
                self:DoMagicDamage(px, pz, 3.45, self:GetBlackFlameDamage(),
                    "fire", nil, damaged)
            end,
            function(px, pz)
                local impact = SpawnPrefab("fireball_hit_fx")
                if impact ~= nil then
                    impact.Transform:SetPosition(px, 0, pz)
                    impact.Transform:SetScale(1.5, 1.5, 1.5)
                end
                IgniteInRadius(self.inst, px, pz, 3.45, nil)
                self:DoMagicDamage(px, pz, 3.45, self:GetBlackFlameDamage(), "fire", function(target)
                    if target.components.burnable ~= nil and not target.components.burnable:IsBurning() then
                        target.components.burnable:Ignite(true, self.inst)
                    end
                end, damaged)
            end)
    elseif id == "water_ice_spear" then
        self.inst.SoundEmitter:PlaySound(
            "rimuru_water_ice_spear/rimuru_water_ice_spear/water_ice_spear")
        local frozen, damaged = {}, {}
        LaunchLinearMagic(self, id, x, z, target_x, target_z, 42,
            function(px, pz)
                ExtinguishInRadius(self.inst, px, pz, 2.475)
                self:DoMagicDamage(px, pz, 3.3, 100, "cold", nil, damaged)
                FreezeInRadius(self.inst, px, pz, 3.3, 3, frozen, function(target)
                    return self:GetWaterIceFreezeTime(target)
                end)
            end,
            function(px, pz)
                local impact = SpawnPrefab("deerclops_icespike_fx")
                if impact ~= nil then
                    impact.Transform:SetPosition(px, 0, pz)
                    impact.Transform:SetScale(1.5, 1.5, 1.5)
                end
                ExtinguishInRadius(self.inst, px, pz, 7.875)
                self:DoMagicDamage(px, pz, 3.3, 100, "cold", nil, damaged)
                FreezeInRadius(self.inst, px, pz, 3.3, 6, nil, function(target)
                    return self:GetWaterIceFreezeTime(target)
                end)
            end)
    elseif id == "seasonal_tornado" then
        local tornado = SpawnPrefab("rimuru_tornado")
        if tornado ~= nil then
            local spawn_distance = math.min(4, math.max(1.5, distance * .15))
            local nx, nz = distance > 0 and dx / distance or 1, distance > 0 and dz / distance or 0
            tornado.Transform:SetPosition(x + nx * spawn_distance, 0, z + nz * spawn_distance)
            tornado.WINDSTAFF_CASTER = self.inst
            tornado.WINDSTAFF_CASTER_ISPLAYER = true
            tornado.overridepkname = self.inst:GetDisplayName()
            tornado.overridepkpet = true
            if tornado.SetTargetPoint ~= nil then
                tornado:SetTargetPoint(Vector3(target_x, 0, target_z))
            elseif tornado.components.knownlocations ~= nil then
                tornado.components.knownlocations:RememberLocation("target", Vector3(target_x, 0, target_z))
            end
            if tornado.SetDuration ~= nil then tornado:SetDuration((TUNING.TORNADO_LIFETIME or 20) * 3) end
        end
    end
    return true
end

function RimuruAbilityBook:TeleportToExplored(target_x, target_z)
    local traveller = self.inst.components.rimuru_void_traveller
    if traveller ~= nil and traveller.inside then
        return false, L("《告。请先离开虚数空间。》")
    end
    if not self.magic_unlocks.rimuru_teleport then
        return false, L("尚未解析传送。")
    end
    if type(target_x) ~= "number" or type(target_z) ~= "number"
        or target_x ~= target_x or target_z ~= target_z then
        return false, L("传送位置无效。")
    end
    local cost = self:GetMagicCost(200)
    if self.magic < cost then return false, L("魔素不足。") end
    local point = Vector3(target_x, 0, target_z)
    if not TheWorld.Map:IsPassableAtPoint(target_x, 0, target_z)
        or TheWorld.Map:IsGroundTargetBlocked(point)
        or not self.inst:CanSeePointOnMiniMap(target_x, 0, target_z) then
        return false, L("《告。只能传送至当前世界已探索的安全地点。》")
    end
    self.magic = self.magic - cost
    if self.inst.Physics ~= nil then self.inst.Physics:Teleport(target_x, 0, target_z)
    else self.inst.Transform:SetPosition(target_x, 0, target_z) end
    if self.inst.SnapCamera ~= nil then self.inst:SnapCamera() end
    self:SyncNetState()
    if self.inst.components.talker ~= nil then
        self.inst.components.talker:Say(L("《告。传送完成。》"))
    end
    return true
end

function RimuruAbilityBook:SummonUniqueItem(prefab, display_name, cost, main_inventory_only)
    cost = cost or 0
    local userid = self.inst.userid
    local item = nil
    local nearest_unclaimed = nil
    local nearest_distance = math.huge
    for _, ent in pairs(Ents) do
        if ent ~= nil and ent:IsValid() and ent.prefab == prefab then
            local owner = ent.components.inventoryitem ~= nil
                and ent.components.inventoryitem:GetGrandOwner() or nil
            if ent._rimuru_owner_userid == userid or owner == self.inst then
                item = ent
                break
            elseif ent._rimuru_owner_userid == nil and owner == nil then
                local distance = self.inst:GetDistanceSqToInst(ent)
                if distance < nearest_distance then
                    nearest_unclaimed = ent
                    nearest_distance = distance
                end
            end
        end
    end
    item = item or nearest_unclaimed
    local inventory = self.inst.components.inventory
    local in_main_inventory = false
    if main_inventory_only and inventory ~= nil and item ~= nil then
        for _, carried in pairs(inventory.itemslots) do
            if carried == item then in_main_inventory = true break end
        end
    end
    if item ~= nil and item.components.inventoryitem ~= nil
        and item.components.inventoryitem:GetGrandOwner() == self.inst
        and (not main_inventory_only or in_main_inventory) then
        if self.inst.components.talker ~= nil then
            self.inst.components.talker:Say(L("《告。") .. display_name .. L("已在你的持有范围内。》"))
        end
        return true
    end
    cost = self:GetMagicCost(cost)
    if self.magic < cost then return false, L("魔素不足。") end
    if item == nil then item = SpawnPrefab(prefab) end
    if item == nil then return false, display_name .. L("召回失败。") end
    item._rimuru_owner_userid = userid
    if item.components.container ~= nil and item.components.container:IsOpen() then
        item.components.container:Close()
    end
    if item.components.inventoryitem ~= nil then
        item.components.inventoryitem:RemoveFromOwner(true)
    end
    local x, y, z = self.inst.Transform:GetWorldPosition()
    item.Transform:SetPosition(x, y, z)
    local left_on_ground = false
    if inventory ~= nil then
        local slot = nil
        if main_inventory_only then
            for index = 1, inventory.maxslots do
                if inventory.itemslots[index] == nil
                    and inventory:CanTakeItemInSlot(item, index) then
                    slot = index
                    break
                end
            end
        end
        if not main_inventory_only or slot ~= nil then
            inventory:GiveItem(item, slot)
        end
        if main_inventory_only and (slot == nil
            or inventory.itemslots[slot] ~= item) then
            left_on_ground = true
            if item.components.inventoryitem ~= nil then
                item.components.inventoryitem:RemoveFromOwner(true)
            end
            item.Transform:SetPosition(x, y, z)
        end
    end
    if prefab == "rimuru_stomach_space" then
        self:RefreshStomachEffects()
    end
    self.magic = math.max(0, self.magic - cost)
    self:SyncNetState()
    if self.inst.components.talker ~= nil then
        self.inst.components.talker:Say(left_on_ground
            and L("《告。物品栏已满，魔王寝宫已放在脚边。》")
            or L("《告。唯一物品“") .. display_name .. L("”已召回。》"))
    end
    return true
end

function RimuruAbilityBook:SummonDragonSword(cost)
    return self:SummonUniqueItem("rimuru_sword", L("龙魔刀"), cost)
end

function RimuruAbilityBook:SummonPalace(cost)
    local registry = TheWorld.components.rimuru_palace_registry
    if registry == nil then return false, L("魔王寝宫记录不可用。") end
    local packed, placed = nil, nil
    for _, ent in pairs(Ents) do
        if ent:IsValid() then
            if ent.prefab == "rimuru_portable_house_packed" then
                packed = ent
            elseif ent.prefab == "rimuru_portable_house" then
                placed = ent
            end
        end
    end
    if packed == nil and placed == nil and not registry.ever_built then
        return false, L("《告。尚未制作魔王寝宫。》")
    end
    if packed == nil and placed == nil and registry:RemoteHasPalace() then
        return false, L("《告。魔王寝宫位于另一分片，请前往该分片召回。》")
    end
    if packed ~= nil and packed.components.inventoryitem ~= nil then
        local owner = packed.components.inventoryitem:GetGrandOwner()
        if owner == self.inst then
            return self:SummonUniqueItem("rimuru_portable_house_packed",
                L("魔王寝宫"), cost, true)
        elseif owner ~= nil and owner:HasTag("player") then
            return false, L("《告。魔王寝宫正由另一位玩家持有。》")
        end
    end
    if placed ~= nil and registry:HasOccupants() then
        return false, L("《告。寝宫内仍有人，无法召回。》")
    end
    if self.magic < self:GetMagicCost(cost or 0) then
        return false, L("魔素不足。")
    end
    if packed == nil then
        packed = SpawnPrefab("rimuru_portable_house_packed")
        if packed == nil then return false, L("魔王寝宫召回失败。") end
    end
    if placed ~= nil then placed:Remove() end
    packed._rimuru_owner_userid = self.inst.userid
    registry:MarkBuilt()
    return self:SummonUniqueItem("rimuru_portable_house_packed",
        L("魔王寝宫"), cost, true)
end

function RimuruAbilityBook:ChargeItem(item)
    if item == nil or not item:IsValid() or not self.magic_unlocks.black_thunder then
        return false, L("尚未记录黑雷。")
    end
    local amount = 0
    if item.components.finiteuses ~= nil then
        local uses = item.components.finiteuses:GetUses()
        local total = item.components.finiteuses.total or uses
        amount = math.min(math.floor(self.magic
            / self:GetMagicCost(1)), math.max(0, total - uses))
        if amount > 0 then
            item.components.finiteuses:SetUses(uses + amount)
        end
    elseif item.components.fueled ~= nil then
        local fueled = item.components.fueled
        local missing = math.max(0, (fueled.maxfuel or 0) - (fueled.currentfuel or 0))
        amount = math.min(self.magic / self:GetMagicCost(1), missing)
        if amount > 0 then
            fueled:DoDelta(amount, self.inst)
        end
    end
    if amount <= 0 then
        return false, L("该物品无需充能。")
    end
    self.magic = math.max(0, self.magic - self:GetMagicCost(amount))
    self:SyncNetState()
    return true, string.format(L("告。已将 %.1f 点魔素转化为等量能量。"), amount)
end

function RimuruAbilityBook:AddCreatureMagic(max_health, attack_damage)
    local power = math.max(0, max_health or 0) + math.max(0, attack_damage or 0)
    self.max_magic = self.max_magic + AllowedGrowth(self.max_magic, power / 100,
        TUNING.RIMURU_MAX_MAGIC_LIMIT or 10000)
    self.magic = math.min(self.max_magic, self.magic + power / 10)
    self:SyncNetState()
end

function RimuruAbilityBook:AddPredatorHealth(max_health)
    if not SkillState.Has(self.inst, "rimuru_skill_predator_2") or self.inst.components.health == nil then
        return 0
    end
    local amount = AllowedGrowth(TUNING.RIMURU_PLAYTEST_HEALTH + self.predator_health_bonus,
        math.max(0, max_health or 0) / 100, TUNING.RIMURU_MAX_HEALTH_LIMIT or 1000)
    if amount <= 0 then
        return 0
    end
    self.predator_health_bonus = self.predator_health_bonus + amount
    local health = self.inst.components.health
    local current = health.currenthealth
    health:SetMaxHealth(TUNING.RIMURU_PLAYTEST_HEALTH + self.predator_health_bonus)
    health:SetCurrentHealth(math.min(current, health.maxhealth))
    return amount
end

function RimuruAbilityBook:SayImmunityLine(kind)
    local now = GetTime()
    if self._last_immunity_line ~= nil and now - self._last_immunity_line < 60 then
        return
    end
    self._last_immunity_line = now
    if self.inst.components.talker ~= nil then
        self.inst.components.talker:Say(kind == "fire" and L("火焰对我无效。") or L("冰冻对我无效。"))
    end
end

function RimuruAbilityBook:GetRabbitSpeedBonusPercent()
    local threshold = self:GetEffectiveThreshold(MAX_RABBIT_SAMPLES)
    return self.rabbit_samples >= threshold and (MAX_RABBIT_SAMPLES * 5 + 5)
        or self.rabbit_samples * 5
end

function RimuruAbilityBook:ApplyMovementAbilities()
    if self.inst.components.locomotor ~= nil then
        local bonus = self:GetRabbitSpeedBonusPercent()
        -- Separate multipliers preserve rabbit speed and other mod bonuses:
        -- base speed * awakening * rabbit bonus.
        self.inst.components.locomotor:SetExternalSpeedMultiplier(
            self.inst, "rimuru_awakened_demon_lord",
            self.awakened_demon_lord and (TUNING.RIMURU_AWAKENED_SPEED_MULTIPLIER or 2) or 1
        )
        self.inst.components.locomotor:SetExternalSpeedMultiplier(
            self.inst, "rimuru_rabbit_speed", 1 + bonus / 100
        )
        self.inst.components.locomotor:SetTriggersCreep(not self.spider_web_unlocked)
        if self.spider_web_unlocked then
            self.inst:StartUpdatingComponent(self)
        end
    end
end

function RimuruAbilityBook:AddRabbitSample(amount)
    if self.rabbit_samples >= self:GetEffectiveThreshold(MAX_RABBIT_SAMPLES) then
        return false
    end
    local old = self.rabbit_samples
    self.rabbit_samples = math.min(
        MAX_RABBIT_SAMPLES,
        self.rabbit_samples + math.max(0, math.floor(amount or 0))
    )
    self:ApplyMovementAbilities()
    self:SyncNetState()
    return self.rabbit_samples ~= old
end

function RimuruAbilityBook:UnlockSpiderWebWalking()
    if self.spider_web_unlocked then
        return false
    end
    self.spider_web_unlocked = true
    self:ApplyMovementAbilities()
    self:SyncNetState()
    return true
end

function RimuruAbilityBook:UnlockFastHarvest()
    if self.fast_harvest_unlocked then return false end
    self.fast_harvest_unlocked = true
    self.inst:AddTag("fastpicker")
    self:SyncNetState()
    return true
end

function RimuruAbilityBook:SetBiologicalArmorLevel(level)
    level = math.clamp(math.floor(level or 0), 0, 3)
    if level <= self.bio_armor_level then return false end
    self.bio_armor_level = level
    if level >= 2 then
        self.inst:AddTag("rimuru_knockbackimmune")
    end
    self:SyncNetState()
    return true
end

function RimuruAbilityBook:ApplyThermalAdaptation()
    ThermalLock.Refresh(self.inst)
    if self.inst.components.temperature ~= nil then
        self.inst.components.temperature.overheattemp = self._base_overheat_temp + self.heat_tolerance
    end
    if self.inst.components.health ~= nil then
        self.inst.components.health.fire_damage_scale = self._base_fire_damage_scale
            * math.max(0, 1 - self.firehound_samples / self:GetEffectiveThreshold(MAX_TORCH_SAMPLES))
    end
    if self:IsFireImmune() then
        self.inst:AddTag("fireimmune")
        self._rimuru_added_fireimmune = true
        if self.inst.components.burnable ~= nil and self.inst.components.burnable:IsBurning() then
            self.inst.components.burnable:Extinguish()
        end
    elseif self._rimuru_added_fireimmune then
        self.inst:RemoveTag("fireimmune")
        self._rimuru_added_fireimmune = nil
    end
    if self:IsIceImmune() and self.inst.components.freezable ~= nil then
        self.inst:AddTag("rimuru_freezeimmune")
        if self.inst.components.freezable:IsFrozen() then
            self.inst.components.freezable:Unfreeze()
        end
        self.inst.components.freezable:AddColdness(-self.inst.components.freezable.coldness)
    else
        self.inst:RemoveTag("rimuru_freezeimmune")
    end
    self:SuppressImmunityVisuals()
end

function RimuruAbilityBook:AddThermalAdaptation(cold, heat, torch, ice)
    cold = self.cold_tolerance < MAX_COLD_TOLERANCE and cold or 0
    heat = self.heat_tolerance < MAX_HEAT_TOLERANCE and heat or 0
    torch = not self:IsFireImmune() and torch or 0
    ice = not self:IsIceImmune() and ice or 0
    local old_cold = self.cold_tolerance
    local old_heat = self.heat_tolerance
    local old_torch = self.firehound_samples
    local old_ice = self.icehound_samples
    self.cold_tolerance = math.min(MAX_COLD_TOLERANCE, self.cold_tolerance + math.max(0, cold or 0))
    self.heat_tolerance = math.min(MAX_HEAT_TOLERANCE, self.heat_tolerance + math.max(0, heat or 0))
    self.firehound_samples = math.min(MAX_TORCH_SAMPLES, self.firehound_samples + math.max(0, torch or 0))
    self.icehound_samples = math.min(MAX_ICE_SAMPLES, self.icehound_samples + math.max(0, ice or 0))
    self:ApplyThermalAdaptation()
    if self:IsThermalInvariant() and (old_cold < MAX_COLD_TOLERANCE or old_heat < MAX_HEAT_TOLERANCE)
        and self.inst.components.talker ~= nil then
        self.inst.components.talker:Say("《告。利姆鲁大人，寒冷抗性与炎热抗性已完成解析。额外能力“热变动无效”已获得，可在元素魔法中开关恒温。》", 5)
    end
    self:RefreshAutomaticMagicUnlocks(false)
    self:SyncNetState()
    self.inst:PushEvent("rimuru_ability_progress", { ability = "thermal" })
    return self.cold_tolerance ~= old_cold
        or self.heat_tolerance ~= old_heat
        or self.firehound_samples ~= old_torch
        or self.icehound_samples ~= old_ice
end

function RimuruAbilityBook:SetFlightActive(enabled, silent)
    enabled = enabled == true
    local devourer = self.inst.components.rimuru_devourer
    local mimic_def = MIMIC_DEFS.by_id[self.mimic_form]
    if enabled and ((devourer ~= nil and devourer:IsSlimeMode())
        or (mimic_def ~= nil and not mimic_def.can_fly)) then
        if not silent and self.inst.components.talker ~= nil then
            self.inst.components.talker:Say(mimic_def ~= nil
                and L("这个拟态形态无法飞行。")
                or L("我必须得在人形态下才能飞行。"))
        end
        return false
    end
    if enabled and not self.flight_unlocked then
        if not silent and self.inst.components.talker ~= nil then
            self.inst.components.talker:Say(L("《告。能力“飞行”尚未构筑完成。》"))
        end
        return false
    end
    if enabled == self.flight_active then
        return true
    end

    self.flight_active = enabled
    require("rimuru_flight_movement").SetGroundModifiers(self.inst, enabled)
    local locomotor = self.inst.components.locomotor
    local drownable = self.inst.components.drownable
    if enabled then
        self.inst:AddTag("rimuru_flying")
        self.inst:AddTag("flying")
        -- 与伊蕾娜扫帚的实现一致：移除陆地角色碰撞体后，角色才能
        -- 真正越过岸线和海面；allowocean 只负责寻路，不能代替物理层。
        SetFlightPhysics(self.inst, true)
        if self.mimic_form == "human" then
            SpawnFlightWings(self)
        else
            RemoveFlightWings(self)
        end
        local x, _y, z = self.inst.Transform:GetWorldPosition()
        -- Native player prediction assumes a ground-plane physics origin.
        -- Flight appearance comes from its bank; do not lift the actor's body.
        self.inst.Transform:SetPosition(x, FLIGHT_HEIGHT, z)
        require("rimuru_flight_art").Refresh(self.inst, true)
        self.inst.AnimState:PlayAnimation("idle_loop", true)
        self.inst:StartUpdatingComponent(self)
        if locomotor ~= nil then
            locomotor.pathcaps = locomotor.pathcaps or {}
            self._old_allowocean = locomotor.pathcaps.allowocean
            self._old_allow_platform_hopping = locomotor.allow_platform_hopping
            locomotor.pathcaps.allowocean = true
            locomotor:SetAllowPlatformHopping(false)
            locomotor:SetExternalSpeedMultiplier(self.inst, "rimuru_flight", 1.15)
        end
        if drownable ~= nil then
            self._old_drownable_enabled = drownable.enabled
            drownable.enabled = false
        end
        self.inst.AnimState:SetMultColour(1, 1, 1, 1)
    else
        self.inst:RemoveTag("rimuru_flying")
        self.inst:RemoveTag("flying")
        SetFlightPhysics(self.inst, false)
        if not self.spider_web_unlocked then
            self.inst:StopUpdatingComponent(self)
        end
        RemoveFlightWings(self)
        local x, _y, z = self.inst.Transform:GetWorldPosition()
        self.inst.Transform:SetPosition(x, 0, z)
        if locomotor ~= nil then
            locomotor:RemoveExternalSpeedMultiplier(self.inst, "rimuru_flight")
            if locomotor.pathcaps ~= nil then
                locomotor.pathcaps.allowocean = self._old_allowocean
            end
            locomotor:SetAllowPlatformHopping(self._old_allow_platform_hopping ~= false)
        end
        if drownable ~= nil then
            drownable.enabled = self._old_drownable_enabled ~= false
        end
        self.inst.AnimState:SetMultColour(1, 1, 1, 1)
    end
    self:SyncNetState()
    if not silent and self.inst.components.talker ~= nil then
        self.inst.components.talker:Say(enabled
            and L("《告。能力“飞行”已启动。按R可解除。》")
            or L("《告。能力“飞行”已解除。》"))
    end
    return true
end


function RimuruAbilityBook:OnUpdate(_dt)
    self:SyncMovementSpeed()
    if self.spider_web_unlocked and self.inst.components.locomotor ~= nil then
        local x, y, z = self.inst.Transform:GetWorldPosition()
        local onweb = TheWorld.GroundCreep ~= nil and TheWorld.GroundCreep:OnCreep(x, y, z)
        if onweb then
            self.inst.components.locomotor:SetExternalSpeedMultiplier(self.inst, "rimuru_spider_web", SPIDER_WEB_SPEED_MULT)
        else
            self.inst.components.locomotor:RemoveExternalSpeedMultiplier(self.inst, "rimuru_spider_web")
        end
    end
    if self:IsBossMimic() then
        self._boss_shake_elapsed = (self._boss_shake_elapsed or 0) + _dt
        local moving = self.inst.sg ~= nil and self.inst.sg:HasStateTag("moving")
        if not moving and self.inst.Physics ~= nil then
            local vx, _, vz = self.inst.Physics:GetMotorVel()
            moving = vx * vx + vz * vz > .1
        end
        if moving and self._boss_shake_elapsed >= .55 then
            self._boss_shake_elapsed = 0
            ShakeAllCameras(CAMERASHAKE.VERTICAL, .25, .025, .38, self.inst, 24)
            local step = self.mimic_form == "deerclops" and "dontstarve/creatures/deerclops/step"
                or self.mimic_form == "bearger" and "dontstarve_DLC001/creatures/bearger/step_soft"
                or self.mimic_form == "moose" and "dontstarve_DLC001/creatures/moose/step"
                or "dontstarve_DLC001/creatures/dragonfly/blink"
            self.inst.SoundEmitter:PlaySound(step, nil, .45)
        elseif not moving then
            self._boss_shake_elapsed = 0
        end
    end
    -- Restore the original hover altitude without changing horizontal speed.
    if not self.flight_active or self.inst.Physics == nil then
        return
    end
    local vx, _vy, vz = self.inst.Physics:GetMotorVel()
    local _x, y, _z = self.inst.Transform:GetWorldPosition()
    self.inst.Physics:SetMotorVel(vx, (FLIGHT_HEIGHT - y) * 32, vz)
end


function RimuruAbilityBook:OnRemoveFromEntity()
    if self.inst.Light ~= nil then self.inst.Light:Enable(false) end
    self:RemoveMimicAffinityTags()
    RemoveFlightWings(self)
    if self.immunity_task ~= nil then
        self.immunity_task:Cancel()
        self.immunity_task = nil
    end
    if self.inst.components.locomotor ~= nil then
        self.inst.components.locomotor:RemoveExternalSpeedMultiplier(self.inst, "rimuru_boss_mimic")
    end
    self.inst:StopUpdatingComponent(self)
end

function RimuruAbilityBook:ToggleFlight()
    return self:SetFlightActive(not self.flight_active)
end

function RimuruAbilityBook:GetUnlockedAbilityCount()
    local count = 0
    if self.flight_unlocked then
        count = count + 1
    end
    if self.regen_level > 0 then
        count = count + 1
    end
    if self.cold_tolerance > 0 or self.heat_tolerance > 0 then
        count = count + 1
    end
    if self.firehound_samples > 0 or self.icehound_samples > 0 then
        count = count + 1
    end
    if self.water_absorption_unlocked then count = count + 1 end
    if DestinyControl.GetState(self).unlocked then count = count + 1 end
    if self:IsElectricImmune() then count = count + 1 end
    if self.mimic_unlocked then count = count + 1 end
    if self.fast_harvest_unlocked then count = count + 1 end
    if self.bio_armor_level > 0 then count = count + 1 end
    return count
end

function RimuruAbilityBook:AddFlightSample(amount)
    amount = math.max(0, math.floor(amount or 0))
    if amount == 0 or self.flight_unlocked then
        return false
    end

    local was_unlocked = self.flight_unlocked
    local threshold = self:GetEffectiveThreshold(FLIGHT_THRESHOLD)
    self.flight_samples = math.min(FLIGHT_THRESHOLD, self.flight_samples + amount)
    self.flight_unlocked = self.flight_samples >= threshold
    self:SyncNetState()
    self.inst:PushEvent("rimuru_ability_progress", {
        ability = "flight",
        progress = self.flight_samples,
        threshold = threshold,
        unlocked = self.flight_unlocked,
    })
    return not was_unlocked and self.flight_unlocked
end

function RimuruAbilityBook:AddCreatureDevoured(amount)
    amount = math.max(0, math.floor(amount or 0))
    if amount == 0 then
        return false
    end

    self.creatures_devoured = self.creatures_devoured + amount
    self:SyncNetState()
    return false
end

function RimuruAbilityBook:UnlockAwakenedDemonLord()
    if self.awakened_demon_lord then return false end
    self.awakened_demon_lord = true
    if self.mimic_form == "human" and self.inst.components.combat ~= nil then
        self.inst.components.combat:SetDefaultDamage(self:GetBaseUnarmedDamage())
    end
    self:ApplyMovementAbilities()
    self:RefreshSkillEffects()
    if self.inst.userid ~= nil then
        SendRPCToClient(CLIENT_RPC.UpdateAccomplishment, self.inst.userid,
            "rimuru_awakened_demon_lord")
    end
    if self.inst.components.talker ~= nil then
        self.inst.components.talker:Say(L("《告。觉醒魔王已解析，三系第六级进化现已开放。》"))
    end
    return true
end

function RimuruAbilityBook:DoRegenerationTick()
    if self.inst.components.rimuru_battleaura ~= nil then
        self.inst.components.rimuru_battleaura:ManaTick()
    end
    local temperature = self.inst.components.temperature
    local health = self.inst.components.health
    if temperature ~= nil and health ~= nil and not health:IsDead()
        and not self.inst:HasTag("playerghost")
        and ((self.cold_tolerance >= MAX_COLD_TOLERANCE and temperature.current <= 0)
            or (self.heat_tolerance >= MAX_HEAT_TOLERANCE and temperature.current >= 40)) then
        health:DoDelta(health.maxhealth * .01, true, "rimuru_thermal_regeneration")
    end
    local boss_mimic = self:IsBossMimic()
    if boss_mimic then
        self.magic = math.max(0, self.magic - self:GetMagicCost(self.max_magic * .01))
        self._magic_regen_elapsed = 0
        if self.magic <= 0 then
            self:SetMimicForm("human")
            if self.inst.components.talker ~= nil then
                self.inst.components.talker:Say(L("《告。魔素耗尽，Boss拟态已解除。》"))
            end
            boss_mimic = false
        end
    end
    local moisture = self.inst.components.moisture ~= nil and self.inst.components.moisture:GetMoisture() or 0
    if self.water_absorption_unlocked then
        if self.inst.components.sanity ~= nil and moisture > 0 then
            local gain = easing.inSine(moisture, 0, -TUNING.MOISTURE_SANITY_PENALTY_MAX, 100)
            self.inst.components.sanity:DoDelta(gain, true)
        end
        if self.inst.components.locomotor ~= nil then
            self.inst.components.locomotor:SetExternalSpeedMultiplier(self.inst, "rimuru_wet_speed", moisture >= 20 and 1.05 or 1)
        end
        if moisture >= 50 and not boss_mimic then
            self.magic = math.min(self.max_magic, self.magic + 1)
        end
        if moisture >= 80 then
            self._water_health_elapsed = self._water_health_elapsed + 1
            if self._water_health_elapsed >= 10 and self.inst.components.health ~= nil then
                self._water_health_elapsed = 0
                self.inst.components.health:DoDelta(self.inst.components.health.maxhealth * .05, true, "rimuru_water_absorption")
            end
        else
            self._water_health_elapsed = 0
        end
    end
    local well_fed = self.inst.components.hunger ~= nil and self.inst.components.hunger:GetPercent() > .5
    local clear_minded = self.inst.components.sanity ~= nil and self.inst.components.sanity:GetPercent() > .5
    if not boss_mimic and well_fed and clear_minded then
        self._magic_regen_elapsed = self._magic_regen_elapsed + 1
        if self._magic_regen_elapsed >= 5 then
            self._magic_regen_elapsed = 0
            self.magic = math.min(self.max_magic, self.magic + self.max_magic * .10)
        end
    else
        self._magic_regen_elapsed = 0
    end
    self:SyncNetState()
    if self.regen_level <= 0
        or self.inst:HasTag("playerghost")
        or self.inst.components.health == nil
        or self.inst.components.health:IsDead()
        or self.inst.components.hunger == nil
        or self.inst.components.hunger:GetPercent() <= 0 then
        return
    end

    if self.last_attacked_time ~= nil and GetTime() - self.last_attacked_time < REGEN_DELAY_AFTER_HIT then
        return
    end

    self._regen_elapsed = self._regen_elapsed + 1
    local interval = self.regen_level == 1 and 10 or self.regen_level == 2 and 3 or 1
    if self._regen_elapsed >= interval then
        self._regen_elapsed = 0
        self.inst.components.health:DoDelta(self.inst.components.health.maxhealth * .05, true, "rimuru_regeneration")
    end
end

function RimuruAbilityBook:OnSave()
    return {
        destiny_lucky_samples = self.destiny_lucky_samples,
        destiny_krampus_samples = self.destiny_krampus_samples,
        destiny_luck = self.destiny_luck,
        version = self.version,
        flight_samples = self.flight_samples,
        flight_unlocked = self.flight_unlocked,
        flight_active = self.flight_active,
        healing_value = self.healing_value,
        regen_level = self.regen_level,
        food_samples = self.food_samples,
        meat_samples = self.meat_samples,
        dish_samples = self.dish_samples,
        creatures_devoured = self.creatures_devoured,
        awakened_demon_lord = self.awakened_demon_lord,
        lightflier_after_wisdom = self.lightflier_after_wisdom,
        klaus_after_void = self.klaus_after_void,
        stomach_capacity = self:GetStomachCapacity(),
        predator_health_bonus = self.predator_health_bonus,
        current_health = self.inst.components.health ~= nil
            and self.inst.components.health.currenthealth or nil,
        stomach_granted = self.stomach_granted,
        guide_granted = self.guide_granted,
        thermal_enabled = self.thermal_enabled ~= false,
        cold_tolerance = self.cold_tolerance,
        heat_tolerance = self.heat_tolerance,
        firehound_samples = self.firehound_samples,
        icehound_samples = self.icehound_samples,
        rabbit_samples = self.rabbit_samples,
        spider_web_unlocked = self.spider_web_unlocked,
        fast_harvest_unlocked = self.fast_harvest_unlocked,
        bio_armor_level = self.bio_armor_level,
        water_samples = self.water_samples,
        water_absorption_unlocked = self.water_absorption_unlocked,
        electric_samples = self.electric_samples,
        black_lightning_unlocked = self.black_lightning_unlocked,
        magic_unlocks = self.magic_unlocks,
        seasonal_boss_devoured = self.seasonal_boss_devoured,
        mimic_hostility = self:GetSavedMimicHostility(),
        magic = self.magic,
        max_magic = self.max_magic,
        mimic_kills = self.mimic_kills,
        mimic_unlocked = self.mimic_unlocked,
        spider_mimic_unlocked = self.spider_mimic_unlocked,
        mole_mimic_unlocked = self.mole_mimic_unlocked,
        rabbit_mimic_unlocked = self.rabbit_mimic_unlocked,
        mimic_species = self.mimic_species,
        mimic_forms = self.mimic_forms,
        mole_nightvision_unlocked = self.mole_nightvision_unlocked,
        mole_nightvision_active = self.mole_nightvision_active,
        mimic_form = self.mimic_form,
    }
end

function RimuruAbilityBook:RestorePredatorHealth(saved_current)
    local health = self.inst.components.health
    if health == nil then return end
    local current = saved_current or health.currenthealth
    health:SetMaxHealth(TUNING.RIMURU_PLAYTEST_HEALTH + self.predator_health_bonus)
    health:SetCurrentHealth(math.min(current, health.maxhealth))
    self.inst._rimuru_pending_saved_health = nil
    self:SyncNetState()
end

function RimuruAbilityBook:OnLoad(data)
    DestinyControl.Load(self, data)
    if data == nil then
        return
    end

    self.flight_samples = math.clamp(data.flight_samples or 0, 0, FLIGHT_THRESHOLD)
    self.flight_unlocked = data.flight_unlocked == true
        or self.flight_samples >= self:GetEffectiveThreshold(FLIGHT_THRESHOLD)
    local restore_flight = data.flight_active == true and self.flight_unlocked
    self.healing_value = math.max(0, data.healing_value or 0)
    self.food_samples = math.max(0, data.food_samples or 0)
    self.meat_samples = math.max(0, data.meat_samples or 0)
    self.dish_samples = math.max(0, data.dish_samples or 0)
    self.regen_level = self:GetRegenLevel()
    self.creatures_devoured = math.max(0, math.floor(data.creatures_devoured or 0))
    self.awakened_demon_lord = data.awakened_demon_lord == true
        or (type(data.mimic_species) == "table" and data.mimic_species.daywalker == true)
    self.lightflier_after_wisdom = data.lightflier_after_wisdom == true
    self.klaus_after_void = data.klaus_after_void == true
    if self.awakened_demon_lord and self.inst.userid ~= nil then
        SendRPCToClient(CLIENT_RPC.UpdateAccomplishment, self.inst.userid,
            "rimuru_awakened_demon_lord")
    end
    -- 0.17.0 and earlier derived capacity from creature count.  The redesigned
    -- tree owns capacity completely, so old capacity data is intentionally ignored.
    self.stomach_capacity = self:GetStomachCapacity()
    self.predator_health_bonus = math.max(0, data.predator_health_bonus or 0)
    self.stomach_granted = data.stomach_granted == true
    self.guide_granted = data.guide_granted == true
    self.thermal_enabled = data.thermal_enabled ~= false
    self.cold_tolerance = math.clamp(data.cold_tolerance or 0, 0, MAX_COLD_TOLERANCE)
    self.heat_tolerance = math.clamp(data.heat_tolerance or 0, 0, MAX_HEAT_TOLERANCE)
    self.torch_samples = 0
    self.ice_samples = 0
    self.firehound_samples = math.clamp(data.firehound_samples or 0, 0, MAX_TORCH_SAMPLES)
    self.icehound_samples = math.clamp(data.icehound_samples or 0, 0, MAX_ICE_SAMPLES)
    self.rabbit_samples = math.clamp(data.rabbit_samples or 0, 0, MAX_RABBIT_SAMPLES)
    self.spider_web_unlocked = data.spider_web_unlocked == true
    self.fast_harvest_unlocked = data.fast_harvest_unlocked == true
    self.bio_armor_level = math.clamp(math.floor(data.bio_armor_level or 0), 0, 3)
    if self.fast_harvest_unlocked then self.inst:AddTag("fastpicker") end
    if self.bio_armor_level >= 2 then self.inst:AddTag("rimuru_knockbackimmune") end
    self.water_samples = math.clamp(data.water_samples or 0, 0, WATER_SAMPLE_THRESHOLD)
    self.water_absorption_unlocked = data.water_absorption_unlocked == true
        or self.water_samples >= self:GetEffectiveThreshold(WATER_SAMPLE_THRESHOLD)
    self.electric_samples = math.clamp(data.electric_samples or 0, 0, MAX_ELECTRIC_SAMPLES)
    self.magic_unlocks = type(data.magic_unlocks) == "table" and data.magic_unlocks or {}
    self.seasonal_boss_devoured = type(data.seasonal_boss_devoured) == "table"
        and data.seasonal_boss_devoured or {}
    self.magic_unlocks.summon_dragon_sword = true
    self.magic_unlocks.summon_sage_guide = true
    self.magic_unlocks.summon_stomach_space = true
    self.magic_unlocks.summon_palace = true
    self.magic_unlocks.legacy_cave_palace = nil
    if TUNING.RIMURU_LOCAL_TEST_MAGIC then
        self.magic_unlocks.black_thunder = true
        self.magic_unlocks.black_flame = true
        self.magic_unlocks.water_ice_spear = true
    end
    if data.black_lightning_unlocked == true then
        self.magic_unlocks.black_thunder = true
    end
    self.black_lightning_unlocked = self.magic_unlocks.black_thunder == true
    -- Naming sacrifices the ceiling permanently; older saves still default to 100.
    self.max_magic = math.max(1, data.max_magic or MAX_MAGIC)
    self.magic = math.clamp(data.magic or MAX_MAGIC, 0, self.max_magic)
    self.mimic_kills = math.max(0, data.mimic_kills or 0)
    self.mimic_unlocked = data.mimic_unlocked == true
        or self.mimic_kills >= self:GetEffectiveThreshold(MIMIC_THRESHOLD)
    self.spider_mimic_unlocked = data.spider_mimic_unlocked == true
    self.mole_mimic_unlocked = data.mole_mimic_unlocked == true
    self.rabbit_mimic_unlocked = data.rabbit_mimic_unlocked == true
    self.mimic_species = type(data.mimic_species) == "table" and data.mimic_species or {}
    self.mimic_forms = type(data.mimic_forms) == "table" and data.mimic_forms or {}
    -- 旧存档已记录过对应Boss时，迁移为四季吞噬记录。
    for _, prefab in ipairs({ "deerclops", "bearger", "moose", "dragonfly" }) do
        if self.mimic_species[prefab] then self.seasonal_boss_devoured[prefab] = true end
    end
    self:LoadMimicHostility(data.mimic_hostility)
    -- Migrate saves made before the safe-form registry was introduced.
    if self.spider_mimic_unlocked then
        self.mimic_forms.spider = true
        self.mimic_species.spider = true
    end
    if self.mole_mimic_unlocked then
        self.mimic_forms.mole = true
        self.mimic_species.mole = true
    end
    if self.rabbit_mimic_unlocked then
        self.mimic_forms.rabbit = true
        self.mimic_species.rabbit = true
    end
    self.mole_nightvision_unlocked = data.mole_nightvision_unlocked == true
    -- 旧存档没有 active 字段，保持此前“解锁即开启”的行为；新存档则
    -- 尊重玩家最后一次手动开关状态。
    self.mole_nightvision_active = self.mole_nightvision_unlocked
        and data.mole_nightvision_active ~= false
    local saved_form = data.mimic_form
    self.mimic_form = saved_form ~= nil
        and MIMIC_DEFS.by_id[saved_form] ~= nil
        and self.mimic_forms[saved_form]
        and saved_form
        or "human"
    self:SetNightVisionActive(self.mole_nightvision_active, true)
    if self.inst.components.combat ~= nil then
        local form_def = MIMIC_DEFS.by_id[self.mimic_form]
        local damage = form_def ~= nil and form_def.damage ~= nil and form_def.damage() or nil
        local multiplier = form_def ~= nil and form_def.damage_multiplier or 2
        self.inst.components.combat:SetDefaultDamage(damage ~= nil and damage * multiplier
            or self:GetBaseUnarmedDamage())
    end
    self:RefreshBossMimicEffects()
    self:RefreshSkillEffects(true)
    self:UnlockMagic("seasonal_tornado", true)
    self:ApplyMimicAffinity()
    self.inst:DoTaskInTime(0, function()
        if self.inst:IsValid() and self.inst.components.health ~= nil then
            self:RestorePredatorHealth(data.current_health
                or self.inst._rimuru_pending_saved_health)
        end
    end)
    if restore_flight then
        self.inst:DoTaskInTime(0, function()
            if self.inst:IsValid() then
                self:SetFlightActive(true, true)
            end
        end)
    end
end

return RimuruAbilityBook
