local SkillState = require "rimuru_skill_state"
local L = require "rimuru_locale"
local RimuruDevourer = Class(function(self, inst)
    self.inst = inst
    self.is_slime = false
    self.previous_hand_item = nil
    self.previous_hand_prefab = nil
end)

local function GetSwordStomach(self)
    local book = self.inst.components.rimuru_abilitybook
    local stomach = book ~= nil and book:GetStomachItem() or nil
    return stomach ~= nil and stomach.components.container or nil
end

local function FindPreviousHandItem(self)
    local item = self.previous_hand_item
    if item ~= nil and item:IsValid() then return item end
    local stomach = GetSwordStomach(self)
    if stomach ~= nil then
        item = stomach:GetItemInSlot(31)
        if item ~= nil and (self.previous_hand_prefab == nil
            or item.prefab == self.previous_hand_prefab) then
            return item
        end
    end
    local inventory = self.inst.components.inventory
    return inventory ~= nil and self.previous_hand_prefab ~= nil
        and inventory:FindItem(function(v) return v.prefab == self.previous_hand_prefab end)
        or nil
end

function RimuruDevourer:StowHandItemForRestrictedForm()
    local inventory = self.inst.components.inventory
    if inventory == nil then return false end
    local hand_item = inventory:GetEquippedItem(EQUIPSLOTS.HANDS)
    if hand_item == nil then return true end

    -- A full inventory's GiveItem can drop an unequipped tool on the ground.
    -- Pick a real destination before taking it out of the hand slot.
    local slot = inventory:GetNextAvailableSlot(hand_item)
    local stomach = GetSwordStomach(self)
    local stomach_slot = slot == nil and stomach ~= nil
        and stomach:GetSpecificSlotForItem(hand_item) or nil
    local use_active = slot == nil and stomach_slot == nil
        and inventory.activeitem == nil
        and hand_item.components.inventoryitem ~= nil
        and hand_item.components.inventoryitem.cangoincontainer
    if slot == nil and stomach_slot == nil and not use_active then
        self:Announce(L("《无法转换。背包与胃袋已满，请先腾出位置收起手持物品。》"))
        return false
    end

    hand_item = inventory:Unequip(EQUIPSLOTS.HANDS)
    if hand_item == nil then return false end
    local stored
    if stomach_slot ~= nil then
        stored = stomach:GiveItem(hand_item, stomach_slot) == true
    else
        stored = inventory:GiveItem(hand_item) ~= nil
            and hand_item.components.inventoryitem:IsHeld()
    end
    if not stored or not hand_item:IsValid()
        or not hand_item.components.inventoryitem:IsHeld() then
        if hand_item:IsValid() then inventory:Equip(hand_item) end
        return false
    end
    self.previous_hand_item = hand_item
    self.previous_hand_prefab = hand_item.prefab
    return true
end

function RimuruDevourer:RestoreHandItemAfterRestrictedForm()
    local inventory = self.inst.components.inventory
    local hand_item = FindPreviousHandItem(self)
    if inventory ~= nil and hand_item ~= nil and hand_item:IsValid() then
        local stomach = GetSwordStomach(self)
        if stomach ~= nil and stomach:GetItemInSlot(31) == hand_item then
            stomach:RemoveItemBySlot(31)
        end
        inventory:Equip(hand_item)
    end
    self.previous_hand_item = nil
    self.previous_hand_prefab = nil
    return hand_item ~= nil
end

local FLIGHT_THRESHOLD = TUNING.RIMURU_FLIGHT_THRESHOLD or 5
local REGEN_FOOD_THRESHOLD = TUNING.RIMURU_REGEN_FOOD_THRESHOLD or 5
local REGEN_MEAT_THRESHOLD = TUNING.RIMURU_REGEN_MEAT_THRESHOLD or 20
local REGEN_DISH_THRESHOLD = TUNING.RIMURU_REGEN_DISH_THRESHOLD or 50
local WATER_THRESHOLD = TUNING.RIMURU_WATER_THRESHOLD or 10
local ELECTRIC_THRESHOLD = TUNING.RIMURU_ELECTRIC_THRESHOLD or 10
local ICEHOUND_THRESHOLD = TUNING.RIMURU_ICEHOUND_THRESHOLD or 10
local FIREHOUND_THRESHOLD = TUNING.RIMURU_FIREHOUND_THRESHOLD or 10
local RABBIT_THRESHOLD = TUNING.RIMURU_RABBIT_THRESHOLD or 5

local function IsFlyingSample(target)
    -- 原版真正悬空的生物统一使用 flying；鸟类落地时不带 flying，
    -- 但其物种本身显然具备飞行能力，因此同时接受 bird。
    -- 其他模组只要遵守同一标签约定，也会自动被识别。
    return target ~= nil and (target:HasTag("flying") or target:HasTag("bird"))
end

local function IsRegenerationFood(target, edible)
    if target == nil or edible == nil then return false end
    local foodtype = edible.foodtype
    if FOODTYPE.ELEMENTAL ~= nil and foodtype == FOODTYPE.ELEMENTAL then
        return false
    end
    return target:HasTag("preparedfood")
        or foodtype == FOODTYPE.MEAT
        or foodtype == FOODTYPE.VEGGIE
        or foodtype == FOODTYPE.GOODIES
        or (FOODTYPE.ROUGHAGE ~= nil and foodtype == FOODTYPE.ROUGHAGE)
end

local FLOWER_NUTRITION = {
    petals = { hunger = 3, sanity = 5 },
    petals_evil = { hunger = 3, sanity = 5 },
}

local THERMAL_SOURCES = {
    ice = { cold = 1, name = L("冰块") },
    icecream = { cold = 2, name = L("冰淇淋") },
    blueamulet = { cold = 5, name = L("寒冰护符") },
    icehat = { cold = 5, name = L("冰块帽") },
    heatrock = { cold = 5, heat = 5, name = L("暖石") },
    torch = { heat = 1, name = L("火把") },
    charcoal = { heat = 1, name = L("木炭") },
    firestaff = { heat = 5, torch = 1, name = L("火焰法杖") },
    redamulet = { heat = 4, torch = 1, name = L("生命护符") },
    dragon_scales = { heat = 5, torch = 1, name = L("鳞片") },
    lavae_egg = { heat = 5, torch = 1, name = L("岩浆虫卵") },
    winterhat = { cold = 2, name = L("冬帽") },
    beefalohat = { cold = 3, name = L("牛帽") },
    earmuffshat = { cold = 2, name = L("兔耳罩") },
    trunkvest_winter = { cold = 4, name = L("厚皮背心") },
    puffyvest = { cold = 5, name = L("羽绒背心") },
    walrushat = { cold = 3, name = L("贝雷帽") },
    icestaff = { cold = 5, ice = 1, name = L("冰魔杖") },
    bluegem = { cold = 3, ice = 1, name = L("蓝宝石") },
}

local ELECTRIC_ITEMS = {
    goatmilk=true, lightninggoathorn=true, voltgoatjelly=true, transistor=true,
    yellowgem=true, moonstorm_spark=true, wagpunkbits_kit=true,
    winona_battery_low=true, winona_battery_high=true, lightning_rod=true,
}
local ELEMENTAL_STRUCTURES = { lightning_rod=true, winona_battery_low=true, winona_battery_high=true }
local ICE_CREATURES = { icehound=true, deerclops=true, mutateddeerclops=true, walrus=true }
local FIRE_CREATURES = { firehound=true, dragonfly=true, lavae=true, mutatedbearger=true }
local ELECTRIC_CREATURES = { lightninggoat=true, chargedlightninggoat=true }

local function ApplyDelta(component, amount, cause)
    if component ~= nil and amount ~= nil and amount ~= 0 then
        component:DoDelta(amount, true, cause)
    end
end

local REASON_MESSAGES = {
    NOT_SLIME = L("《无法执行。捕食者需在史莱姆形态下发动。》"),
    INVALID_TARGET = L("《无法执行。未检测到可解析目标。》"),
    INVALID_HEALTH = L("《无法执行。目标生命结构无法安全捕食。》"),
    HEALTH_TOO_HIGH = L("《无法执行。目标生命反应仍高于捕食许可范围。》"),
    OUT_OF_RANGE = L("《无法执行。目标已离开捕食范围。》"),
    CREATURE_NOT_SUPPORTED = L("《报告。当前目标的生物解析式尚未建立。》"),
    BOSS_SKILL_REQUIRED = L("《无法执行。需要捕食者Ⅲ才能吞噬Boss。》"),
    ITEM_HELD = L("《无法执行。目标物品正被其他个体持有。》"),
    CONTAINER_NOT_EMPTY = L("《无法执行。目标内部仍存在未解析对象。》"),
    ITEM_NOT_SUPPORTED = L("《无法执行。该对象不具备可吞噬的物质结构。》"),
}

function RimuruDevourer:CanTransform()
    return not self.inst:HasTag("playerghost")
        and not self.inst:HasTag("wereplayer")
        and (self.inst.components.health == nil or not self.inst.components.health:IsDead())
        and (self.inst.components.rider == nil or not self.inst.components.rider:IsRiding())
        and (self.inst.sg == nil or not self.inst.sg:HasStateTag("busy"))
end

function RimuruDevourer:SetSlimeMode(enabled, force, silent)
    enabled = enabled == true
    local abilitybook = self.inst.components.rimuru_abilitybook
    if enabled and abilitybook ~= nil and abilitybook.flight_active then
        if not silent then
            self:Announce(L("《无法执行。必须先解除飞行并落地，才能变成史莱姆。》"))
        end
        return false
    end
    if not force and enabled ~= self.is_slime and not self:CanTransform() then
        self:Announce(L("《无法执行。当前状态不满足形态转换条件。》"))
        return false
    end

    -- Boss and slime forms share one safe hand-item path. Return from a boss
    -- first, then stow the restored weapon for slime, otherwise the boss exit
    -- would immediately re-equip it while the human build is being hidden.
    if enabled and not self.is_slime then
        if abilitybook ~= nil and abilitybook.mimic_form ~= "human" then
            abilitybook:SetMimicForm("human")
        end
        if not self:StowHandItemForRestrictedForm() then return false end
    end

    self.is_slime = enabled
    if self.inst._rimuru_slime ~= nil then
        self.inst._rimuru_slime:set(enabled)
    end

    if enabled then
        self.inst:AddTag("rimuru_slime")
        if not silent then
            self:Announce(L("《告。史莱姆形态转换完成。》"))
        end
    else
        self.inst:RemoveTag("rimuru_slime")
        self:RestoreHandItemAfterRestrictedForm()
        if not silent then
            self:Announce(L("《告。人类型态复原完成。》"))
        end
    end

    self.inst:PushEvent("rimuru_slime_mode_changed", { enabled = enabled })
    return true
end

function RimuruDevourer:ToggleSlimeMode()
    return self:SetSlimeMode(not self.is_slime)
end

function RimuruDevourer:IsSlimeMode()
    return self.is_slime
end

function RimuruDevourer:Announce(message, duration)
    if self.inst.components.talker ~= nil then
        self.inst.components.talker:Say(message, duration)
    end
end

function RimuruDevourer:CanDevourCreature(target)
    if not self.is_slime then
        return false, "NOT_SLIME"
    end
    if target == nil or not target:IsValid() or target == self.inst or target:HasTag("player") then
        return false, "INVALID_TARGET"
    end
    if target.components.health == nil or target.components.health:IsDead() or target.components.health:IsInvincible() then
        return false, "INVALID_HEALTH"
    end
    if target:HasTag("epic") and not SkillState.Has(self.inst, "rimuru_skill_predator_3") then
        return false, "BOSS_SKILL_REQUIRED"
    end

    local health = target.components.health
    local execute_percent = TUNING.RIMURU_DEVOUR_EXECUTE_PERCENT or 0.15
    local execute_health = TUNING.RIMURU_DEVOUR_EXECUTE_HEALTH or 100
    if SkillState.Has(self.inst, "rimuru_skill_predator_1") then
        execute_percent = math.min(1, execute_percent + 0.10)
        execute_health = execute_health + 50
    end
    if SkillState.Has(self.inst, "rimuru_skill_predator_6") then
        execute_percent = .30
        execute_health = 500
    end
    if health:GetPercent() > execute_percent and health.currenthealth > execute_health then
        return false, "HEALTH_TOO_HIGH"
    end
    return true
end

function RimuruDevourer:CanDevourItem(target)
    if not self.is_slime then
        return false, "NOT_SLIME"
    end
    if target == nil or not target:IsValid()
        or (target.components.inventoryitem == nil and not ELEMENTAL_STRUCTURES[target.prefab]) then
        return false, "ITEM_NOT_SUPPORTED"
    end
    if target.components.inventoryitem ~= nil and target.components.inventoryitem:IsHeld() then
        return false, "ITEM_HELD"
    end
    if target.components.container ~= nil and not target.components.container:IsEmpty() then
        return false, "CONTAINER_NOT_EMPTY"
    end
    return true
end

local function CompletedAnalysis(abilities, target, wet)
    local reports = {}
    if abilities == nil then return reports end
    local prefab, thermal = target.prefab, THERMAL_SOURCES[target.prefab]
    local function add(condition, name, acquired)
        if condition then table.insert(reports, "“" .. name .. "”" .. (acquired and "已获得" or "已满级")) end
    end
    add(thermal ~= nil and (thermal.cold or 0) > 0 and abilities:IsColdImmune(), "低温耐受")
    add(thermal ~= nil and (thermal.heat or 0) > 0 and abilities:IsHeatImmune(), "高温耐受")
    add((ICE_CREATURES[prefab] or thermal ~= nil and (thermal.ice or 0) > 0) and abilities:IsIceImmune(), "冰冻免疫", true)
    add((FIRE_CREATURES[prefab] or thermal ~= nil and (thermal.torch or 0) > 0) and abilities:IsFireImmune(), "燃烧免疫", true)
    add((ELECTRIC_CREATURES[prefab] or ELECTRIC_ITEMS[prefab]) and abilities:IsElectricImmune(), "电流耐性", true)
    add((wet or target:HasTag("fish") or target:HasTag("oceanfish")) and abilities.water_absorption_unlocked, "水分吸收", true)
    add(prefab == "mole" and abilities.mole_nightvision_unlocked, "夜视", true)
    add(prefab == "spider" and abilities.spider_web_unlocked, "蛛网行走", true)
    add(prefab == "pigman" and abilities.fast_harvest_unlocked, "快速采集", true)
    add(prefab == "rabbit" and abilities.rabbit_samples >= abilities:GetEffectiveThreshold(RABBIT_THRESHOLD), "疾速")
    local armor = prefab == "spider_hider" and 1 or prefab == "slurtle" and 2 or prefab == "rocky" and 3 or nil
    add(armor ~= nil and abilities.bio_armor_level >= armor, armor == 1 and "外骨骼" or armor == 2 and "魔能装甲" or "魔王斗铠", true)
    add(IsFlyingSample(target) and abilities.flight_unlocked, "飞行", true)
    add(IsRegenerationFood(target, target.components.edible) and abilities.regen_level >= 3, "超速再生")
    add(prefab == "daywalker" and abilities.awakened_demon_lord, "觉醒魔王", true)
    return reports
end

function RimuruDevourer:Devour(target, area_cast)
    if target == nil or not target:IsValid() then
        self:Announce(REASON_MESSAGES.INVALID_TARGET)
        return false
    end
    -- 与动作距离保持一致；平方距离 36 即 6 个世界单位。
    if not area_cast and self.inst:GetDistanceSqToInst(target) > 36 then
        self:Announce(REASON_MESSAGES.OUT_OF_RANGE)
        return false
    end
    if target:HasTag("being_devoured") then
        return false
    end

    local is_creature = target.components.health ~= nil and target.components.combat ~= nil
    local allowed, reason
    if is_creature then
        allowed, reason = self:CanDevourCreature(target)
    else
        allowed, reason = self:CanDevourItem(target)
    end
    if not allowed then
        self:Announce(REASON_MESSAGES[reason] or REASON_MESSAGES.INVALID_TARGET)
        return false
    end

    target:AddTag("being_devoured")
    self.inst.SoundEmitter:PlaySound("rimuru_devour/rimuru_devour/devour")

    local abilities = self.inst.components.rimuru_abilitybook
    if is_creature then
        self:Announce(L("《告。目标已收容，正在执行解析鉴定。》"))
        local creature_reports = CompletedAnalysis(abilities, target, false)
        if abilities ~= nil then
            local aura = self.inst.components.rimuru_battleaura
            local aura_name = aura ~= nil and aura:RecordDevour(target) or nil
            if aura_name ~= nil then
                table.insert(creature_reports, L("获得“") .. aura_name .. (TUNING.RIMURU_LANGUAGE == "en" and "" or "”"))
            end
            local creature_health = target.components.health.maxhealth or 0
            local creature_damage = target.components.combat.defaultdamage or 0
            abilities:AddCreatureDevoured(1)
            if target.prefab == "daywalker" and abilities:UnlockAwakenedDemonLord() then
                table.insert(creature_reports, L("觉醒魔王已解析，三系第六级进化开放"))
            end
            if target.prefab == "lightflier"
                and abilities.awakened_demon_lord
                and SkillState.Has(self.inst, "rimuru_skill_sage_6") then
                abilities.lightflier_after_wisdom = true
                if abilities:UnlockMagic("megiddo") then
                    table.insert(creature_reports, L("魔法“神之怒”已记录"))
                end
            end
            if target.prefab == "klaus"
                and abilities.awakened_demon_lord
                and SkillState.Has(self.inst, "rimuru_skill_stomach_6") then
                abilities.klaus_after_void = true
                if abilities:UnlockMagic("rimuru_teleport") then
                    table.insert(creature_reports, L("魔法“传送”已记录"))
                end
            end
            local had_nightvision = abilities.mole_nightvision_unlocked
            local had_tornado = abilities.magic_unlocks.seasonal_tornado == true
            local new_mimics = abilities:AddMimicCreature(target.prefab)
            for _, label in ipairs(new_mimics) do
                table.insert(creature_reports, L("获得“") .. label .. L("拟态”"))
            end
            if not had_tornado and abilities.magic_unlocks.seasonal_tornado then
                table.insert(creature_reports, L("四季Boss解析完成，获得魔法“龙卷风”"))
            end
            abilities:AddCreatureMagic(creature_health, creature_damage)
            table.insert(creature_reports, string.format(
                L("魔素上限+%.1f，魔素恢复%.1f"),
                (creature_health + creature_damage) / 100,
                (creature_health + creature_damage) / 10
            ))
            local health_bonus = abilities:AddPredatorHealth(creature_health)
            if health_bonus > 0 then
                table.insert(creature_reports, string.format(L("最大生命+%.2f"), health_bonus))
            end
            if target.prefab == "mole" and not had_nightvision and abilities.mole_nightvision_unlocked then
                table.insert(creature_reports, L("获得“夜视”能力"))
            end
            if target:HasTag("fish") or target:HasTag("oceanfish") then
                if not abilities.water_absorption_unlocked then
                    local unlocked = abilities:AddWaterSample(1)
                    table.insert(creature_reports, unlocked and L("获得“水分吸收”") or
                        string.format(L("水分吸收解析%d/%d"), math.min(abilities.water_samples,
                            abilities:GetEffectiveThreshold(WATER_THRESHOLD)),
                            abilities:GetEffectiveThreshold(WATER_THRESHOLD)))
                end
            end
            if ICE_CREATURES[target.prefab] and not abilities:IsIceImmune() then
                abilities:AddThermalAdaptation(0, 0, 0, 1)
                local threshold = abilities:GetEffectiveThreshold(ICEHOUND_THRESHOLD)
                table.insert(creature_reports, abilities:IsIceImmune()
                    and L("获得“冰冻免疫”") or string.format(L("冰冻免疫解析%d/%d"),
                        math.min(abilities.icehound_samples, threshold), threshold))
            elseif FIRE_CREATURES[target.prefab] and not abilities:IsFireImmune() then
                abilities:AddThermalAdaptation(0, 0, 1, 0)
                local threshold = abilities:GetEffectiveThreshold(FIREHOUND_THRESHOLD)
                table.insert(creature_reports, abilities:IsFireImmune()
                    and L("获得“燃烧免疫”") or string.format(L("燃烧免疫解析%d/%d"),
                        math.min(abilities.firehound_samples, threshold), threshold))
            elseif ELECTRIC_CREATURES[target.prefab] and not abilities:IsElectricImmune() then
                local immune = abilities:AddElectricSample(1)
                table.insert(creature_reports, immune and L("获得“电流耐性”") or
                    string.format(L("电流耐性解析%d/%d"), math.min(abilities.electric_samples,
                        abilities:GetEffectiveThreshold(ELECTRIC_THRESHOLD)),
                        abilities:GetEffectiveThreshold(ELECTRIC_THRESHOLD)))
            end
            if target.prefab == "spider" then
                if abilities:UnlockSpiderWebWalking() then
                    table.insert(creature_reports, L("获得“蛛网行走”"))
                end
            elseif target.prefab == "rabbit" then
                local increased = abilities:AddRabbitSample(1)
                if increased then
                    local threshold = abilities:GetEffectiveThreshold(RABBIT_THRESHOLD)
                    table.insert(creature_reports, abilities.rabbit_samples >= threshold
                        and L("获得“疾速”")
                        or string.format(L("疾速解析%d/%d"), math.min(abilities.rabbit_samples, threshold), threshold))
                end
            end
            if target.prefab == "pigman" and abilities:UnlockFastHarvest() then
                table.insert(creature_reports, L("获得“快速采集”"))
            end
            local armor_level = target.prefab == "spider_hider" and 1
                or target.prefab == "slurtle" and 2
                or target.prefab == "rocky" and 3
                or nil
            if armor_level ~= nil and abilities:SetBiologicalArmorLevel(armor_level) then
                local armor_name = armor_level == 1 and L("外骨骼")
                    or armor_level == 2 and L("魔能装甲")
                    or L("魔王斗铠")
                table.insert(creature_reports, L("生物装甲升级为“") .. armor_name .. (TUNING.RIMURU_LANGUAGE == "en" and "" or "”"))
            end
            if IsFlyingSample(target) and not abilities.flight_unlocked then
                local unlocked = abilities:AddFlightSample(1)
                if unlocked then
                    table.insert(creature_reports, L("能力“飞行”构筑完成"))
                else
                    table.insert(creature_reports, string.format(
                        L("飞行特性解析进度%d/%d"),
                        math.min(abilities.flight_samples, abilities:GetEffectiveThreshold(FLIGHT_THRESHOLD)),
                        abilities:GetEffectiveThreshold(FLIGHT_THRESHOLD)
                    ))
                end
            end
        end
        local ability_count = abilities ~= nil and abilities:GetUnlockedAbilityCount() or 0
        local health_percent = 0.10 + ability_count * 0.05
        local hunger_gain = 50 + ability_count * 10
        if self.inst.components.health ~= nil then
            ApplyDelta(
                self.inst.components.health,
                self.inst.components.health.maxhealth * health_percent,
                "rimuru_devour_creature"
            )
        end
        ApplyDelta(self.inst.components.hunger, hunger_gain, "rimuru_devour_creature")
        if #creature_reports > 0 then
            self:Announce(L("《解析完成。") .. table.concat(creature_reports,
                TUNING.RIMURU_LANGUAGE == "en" and "; " or "；") ..
                (TUNING.RIMURU_LANGUAGE == "en" and "." or "。》"), 5)
        end
        local swallowed_prefab = target.prefab
        require("rimuru_devour_progression").Finish(target)
        if abilities ~= nil then
            local destiny_unlocked = abilities:RecordDestinyDevour(swallowed_prefab)
            if destiny_unlocked then self:Announce(L("《告。命运掌控已解析。》")) end
        end
        return true
    end

    local completed_reports = CompletedAnalysis(abilities, target, target.GetIsWet ~= nil and target:GetIsWet())
    local target_prefab = target.prefab
    local edible = target.components.edible
    local was_wet = target.GetIsWet ~= nil and target:GetIsWet()
    local is_fish = target:HasTag("fish") or target:HasTag("oceanfish")
    local is_meat_food = target:HasTag("meat") or (edible ~= nil and edible.foodtype == FOODTYPE.MEAT)
    local is_prepared_dish = target:HasTag("preparedfood")
    local is_regeneration_food = IsRegenerationFood(target, edible)
    local healing = edible ~= nil and (edible:GetHealth(self.inst) or 0) or 0
    local hunger = edible ~= nil and (edible:GetHunger(self.inst) or 0) or 0
    -- 魔王之胃解析并隔离食物中的负面精神影响；吞噬仍可获得正理智。
    local sanity = math.max(0, edible ~= nil and (edible:GetSanity(self.inst) or 0) or 0)
    if target:HasTag("meat") or (edible ~= nil and edible.foodtype == FOODTYPE.MEAT) then
        hunger = hunger * 1.5
    end
    local flower = FLOWER_NUTRITION[target.prefab]
    if flower ~= nil then
        hunger = hunger + flower.hunger
        sanity = sanity + flower.sanity
    end

    ApplyDelta(self.inst.components.health, healing, "rimuru_devour_item")
    ApplyDelta(self.inst.components.hunger, hunger, "rimuru_devour_item")
    ApplyDelta(self.inst.components.sanity, sanity, "rimuru_devour_item")
    local consumed = target
    if target.components.stackable ~= nil and target.components.stackable:StackSize() > 1 then
        consumed = target.components.stackable:Get()
    end
    if consumed ~= nil and consumed:IsValid() then
        consumed:Remove()
    end
    -- 堆叠时被移除的是拆出的单件，原堆叠实体仍然存在。清除临时锁，
    -- 让玩家可以继续逐个吞噬同一叠物品。
    if target:IsValid() then
        target:RemoveTag("being_devoured")
    end

    local analyzed = false
    local reports = completed_reports
    if abilities ~= nil and (was_wet or is_fish) and not abilities.water_absorption_unlocked then
        local unlocked = abilities:AddWaterSample(1)
        analyzed = true
        table.insert(reports, unlocked and L("获得“水分吸收”") or
            string.format(L("水分吸收解析%d/%d"), math.min(abilities.water_samples,
                abilities:GetEffectiveThreshold(WATER_THRESHOLD)),
                abilities:GetEffectiveThreshold(WATER_THRESHOLD)))
    end
    if abilities ~= nil and ELECTRIC_ITEMS[target_prefab] and not abilities:IsElectricImmune() then
        local immune = abilities:AddElectricSample(1)
        analyzed = true
        table.insert(reports, immune and L("获得“电流耐性”") or
            string.format(L("电流耐性解析%d/%d"), math.min(abilities.electric_samples,
                abilities:GetEffectiveThreshold(ELECTRIC_THRESHOLD)),
                abilities:GetEffectiveThreshold(ELECTRIC_THRESHOLD)))
    end
    local thermal = THERMAL_SOURCES[target_prefab]
    if abilities ~= nil and thermal ~= nil then
        local cold_limit, heat_limit = abilities:GetThermalLimits()
        local need_cold = (thermal.cold or 0) > 0 and not abilities:IsColdImmune()
        local need_heat = (thermal.heat or 0) > 0 and not abilities:IsHeatImmune()
        local need_fire = (thermal.torch or 0) > 0 and not abilities:IsFireImmune()
        local need_ice = (thermal.ice or 0) > 0 and not abilities:IsIceImmune()
        local needed = need_cold or need_heat or need_fire or need_ice
        if needed and abilities:AddThermalAdaptation(
            thermal.cold, thermal.heat, thermal.torch, thermal.ice) then
            analyzed = true
            local thermal_reports = {}
            if need_cold then
                table.insert(thermal_reports, abilities:IsColdImmune() and "低温耐受已满级"
                    or string.format(L("低温耐受%d/%d"), abilities.cold_tolerance, cold_limit))
            end
            if need_heat then
                table.insert(thermal_reports, abilities:IsHeatImmune() and "高温耐受已满级"
                    or string.format(L("高温耐受%d/%d"), abilities.heat_tolerance, heat_limit))
            end
            if need_fire then
                local threshold = abilities:GetEffectiveThreshold(FIREHOUND_THRESHOLD)
                table.insert(thermal_reports, abilities:IsFireImmune() and L("获得“燃烧免疫”")
                    or string.format(L("燃烧免疫解析%d/%d"),
                        math.min(abilities.firehound_samples, threshold), threshold))
            end
            if need_ice then
                local threshold = abilities:GetEffectiveThreshold(ICEHOUND_THRESHOLD)
                table.insert(thermal_reports, abilities:IsIceImmune() and L("获得“冰冻免疫”")
                    or string.format(L("冰冻免疫解析%d/%d"),
                        math.min(abilities.icehound_samples, threshold), threshold))
            end
            for _, report in ipairs(thermal_reports) do table.insert(reports, report) end
        end
    end

    -- 再生解析只接受真正具有 edible 组件的食物。即使治疗值为零或
    -- 负数，每份食物仍提供1点基础样本；燧石、木头等不再参与。
    if abilities ~= nil and is_regeneration_food and abilities.regen_level < 3 then
        local food_threshold = abilities:GetEffectiveThreshold(REGEN_FOOD_THRESHOLD)
        local meat_threshold = abilities:GetEffectiveThreshold(REGEN_MEAT_THRESHOLD)
        local dish_threshold = abilities:GetEffectiveThreshold(REGEN_DISH_THRESHOLD)
        local need_food = abilities.regen_level < 1 and abilities.food_samples < food_threshold
        local need_meat = abilities.regen_level < 2 and is_meat_food
            and abilities.meat_samples < meat_threshold
        local need_dish = abilities.regen_level < 3 and is_prepared_dish
            and abilities.dish_samples < dish_threshold
        if need_food or need_meat or need_dish then
        local leveled = abilities:AddFoodSample(is_meat_food, is_prepared_dish)
        analyzed = true
        if leveled then
            table.insert(reports, string.format(
                L("自我再生等级提升至%d"),
                abilities.regen_level
            ))
        else
            local pending = {}
            if need_food then table.insert(pending, string.format(L("食物%d/%d"),
                math.min(abilities.food_samples, food_threshold), food_threshold)) end
            if need_meat then table.insert(pending, string.format(L("肉食%d/%d"),
                math.min(abilities.meat_samples, meat_threshold), meat_threshold)) end
            if need_dish then table.insert(pending, string.format(L("料理%d/%d"),
                math.min(abilities.dish_samples, dish_threshold), dish_threshold)) end
            if #pending > 0 then
                table.insert(reports, L("再生样本：") .. table.concat(pending,
                    TUNING.RIMURU_LANGUAGE == "en" and ", " or "、"))
            end
        end
        end
    end
    if #reports > 0 then
        self:Announce(L("《解析完成。") .. table.concat(reports,
            TUNING.RIMURU_LANGUAGE == "en" and "; " or "；") ..
            (TUNING.RIMURU_LANGUAGE == "en" and "." or "。》"), 5)
    end
    return true
end

function RimuruDevourer:OnSave()
    return {
        is_slime = self.is_slime,
        previous_hand_prefab = self.previous_hand_prefab,
    }
end

function RimuruDevourer:OnLoad(data)
    self.previous_hand_prefab = data ~= nil and data.previous_hand_prefab or nil
    local restore_slime = data ~= nil and data.is_slime == true
        and not self.inst:HasTag("playerghost")
        and (self.inst.components.health == nil or not self.inst.components.health:IsDead())
    self:SetSlimeMode(restore_slime, true, true)
end

return RimuruDevourer
