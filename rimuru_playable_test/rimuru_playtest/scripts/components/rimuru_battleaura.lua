local SkillState = require "rimuru_skill_state"
local L = require "rimuru_locale"
local AURA_RADIUS = 15
local THOUGHT_RADIUS = 13
local PROXY_RADIUS = 13
local PROXY_MANA_COST = 25
local FEAR_LINGER = 3
local SEARCH_TAGS = { "_combat", "_health" }
local EXCLUDE_TAGS = { "INLIMBO", "playerghost", "companion", "notarget" }

local RimuruBattleAura = Class(function(self, inst)
    self.inst = inst
    self.tier = 0
    self.active = false
    self.proxy = false
    self.thought_active = false
    self.megiddo_active = false
    self.affected = {}
    self.speed_key = "rimuru_demon_aura_" .. tostring(inst.GUID)
    self.thought_affected = {}
    self._proxy_target = nil
    self._proxy_task = inst:DoPeriodicTask(.25, function() self:ProxyTick() end)
    self._aura_task = inst:DoPeriodicTask(.25, function() self:AuraTick() end)
    self._thought_task = inst:DoPeriodicTask(.25, function() self:ThoughtTick() end)
    self._megiddo_task = inst:DoPeriodicTask(.5, function() self:MegiddoTick() end)
end)

local function IsAlive(ent)
    return ent ~= nil and ent:IsValid() and ent.components.health ~= nil
        and not ent.components.health:IsDead()
end

local function ShowScareEffect(target)
    local fx = SpawnPrefab("battlesong_instant_panic_fx")
    if fx ~= nil then fx.Transform:SetPosition(target.Transform:GetWorldPosition()) end
    local textfx = SpawnPrefab("rimuru_fear_text_fx")
    if textfx ~= nil then
        textfx.entity:SetParent(target.entity)
        textfx.Transform:SetPosition(0, 2.8, 0)
    end
    return textfx
end

local function CanFear(inst, ent)
    return IsAlive(ent) and ent ~= inst and not ent:HasTag("player")
        and not ent:HasTag("companion") and not ent:HasTag("epic")
        and not ent:HasTag("boss")
        and not ent:HasTag("largecreature")
        and ent.components.health.maxhealth < 1000
        and ent.components.locomotor ~= nil
        and not inst.components.combat:IsAlly(ent)
end

local function FleeFrom(ent, inst)
    if ent.components.combat ~= nil and ent.components.combat.target == inst then
        ent.components.combat:SetTarget(nil)
    end
    if ent.components.hauntable ~= nil and ent.components.hauntable.panicable then
        ent.components.hauntable:Panic(.5)
    end
    local x, y, z = inst.Transform:GetWorldPosition()
    ent.components.locomotor:RunInDirection((ent:GetAngleToPoint(x, y, z) + 180) % 360)
end

local function RecomputeAttackPeriod(target)
    local combat = target.components.combat
    if combat == nil then return end
    local aura = target._rimuru_aura_shared
    local thought = target._rimuru_thought_shared
    local base = aura ~= nil and aura.period or thought ~= nil and thought.period
    if base == nil then return end
    local mature = false
    if aura ~= nil then
        for owner, effect in pairs(aura.owners) do
            if owner.inst:IsValid() and owner.active and effect.tier >= 2 then
                mature = true
            end
        end
    end
    local thought_period_multiplier = 1
    if thought ~= nil then
        for owner in pairs(thought.owners) do
            if owner.inst:IsValid() and owner.thought_active then
                local book = owner.inst.components.rimuru_abilitybook
                thought_period_multiplier = math.max(thought_period_multiplier,
                    book ~= nil and book.awakened_demon_lord
                        and SkillState.Has(owner.inst, "rimuru_skill_sage_6") and 10 or 2)
            end
        end
    end
    combat:SetAttackPeriod(base * (mature and 2 or 1)
        * thought_period_multiplier)
end

local function IsEnemy(inst, ent)
    return IsAlive(ent) and ent ~= inst and not ent:HasTag("player")
        and ent.components.combat ~= nil
        and not inst.components.combat:IsAlly(ent)
        and (ent.components.combat.target == inst
            or inst.components.combat.target == ent
            or ent:HasTag("hostile"))
end

local function RecomputeCombatAura(target)
    local shared = target._rimuru_aura_shared
    if shared == nil or target.components.combat == nil then return end
    local active, mature = false, false
    for aura, effect in pairs(shared.owners) do
        if aura.inst:IsValid() and aura.active then
            active = true
            mature = mature or effect.tier >= 2
        else
            shared.owners[aura] = nil
        end
    end
    local combat = target.components.combat
    RecomputeAttackPeriod(target)
    combat.canattack = shared.canattack
    if not active then target._rimuru_aura_shared = nil end
end

function RimuruBattleAura:SetTier(tier)
    if tier <= self.tier then return false end
    self.tier = tier
    if self.inst._rimuru_aura_tier ~= nil then self.inst._rimuru_aura_tier:set(tier) end
    local book = self.inst.components.rimuru_abilitybook
    if book ~= nil then
        book.magic_unlocks.demon_aura = true
        book:SyncNetState()
    end
    return true
end

function RimuruBattleAura:RecordDevour(target)
    local tier = target.prefab == "deerclops" and 3
        or target:HasTag("shadowcreature") and 2
        or target.prefab == "molebat" and 1 or 0
    if tier > 0 and self:SetTier(tier) then
        return ({ L("魔王霸气雏形"), L("魔王霸气成熟"), L("魔王霸气") })[tier]
    end
end

function RimuruBattleAura:StopProxy(reason)
    if not self.proxy then return end
    self.proxy = false
    self._proxy_target = nil
    self._move_target = nil
    self.inst.components.locomotor:Stop()
    self.inst:ClearBufferedAction()
    if self.inst._rimuru_proxy_active ~= nil then
        self.inst._rimuru_proxy_active:set(false)
    end
    if reason == "mana" and self.inst.components.talker ~= nil then
        self.inst.components.talker:Say(L("《告。魔素不足，已解除自动战斗。》"))
    end
end

function RimuruBattleAura:ToggleProxy()
    if self.proxy then self:StopProxy(); return true end
    local book = self.inst.components.rimuru_abilitybook
    if book == nil or not SkillState.Has(self.inst, "rimuru_skill_sage_4") then
        return false, L("尚未掌握大贤者Ⅳ。")
    end
    if book.magic < book:GetMagicCost(PROXY_MANA_COST) then return false, L("魔素不足。") end
    if book.mimic_form ~= "human" or self.inst:HasTag("rimuru_slime") then
        return false, L("代理战斗仅可在人形态使用。")
    end
    local x, y, z = self.inst.Transform:GetWorldPosition()
    local found = false
    for _, ent in ipairs(TheSim:FindEntities(x, y, z, PROXY_RADIUS, SEARCH_TAGS, EXCLUDE_TAGS)) do
        if IsEnemy(self.inst, ent) and ent.components.combat.target == self.inst then
            found = true; break
        end
    end
    if not found then return false, L("附近没有对我怀有仇恨的敌人。") end
    self.proxy = true
    if self.inst._rimuru_proxy_active ~= nil then self.inst._rimuru_proxy_active:set(true) end
    if self.inst.components.talker ~= nil then
        self.inst.components.talker:Say(L("《告。已进入自动战斗模式。》"))
    end
    return true
end

function RimuruBattleAura:ProxyTick()
    if not self.proxy then return end
    local inst = self.inst
    if not IsAlive(inst) or inst:HasTag("playerghost") then self:StopProxy(); return end
    local book = inst.components.rimuru_abilitybook
    if book == nil or not SkillState.Has(inst, "rimuru_skill_sage_4") then
        self:StopProxy(); return
    end
    if book.magic < book:GetMagicCost(PROXY_MANA_COST) then
        self:StopProxy("mana"); return
    end
    local x, y, z = inst.Transform:GetWorldPosition()
    local nearest, dist2
    for _, ent in ipairs(TheSim:FindEntities(x, y, z, PROXY_RADIUS, SEARCH_TAGS, EXCLUDE_TAGS)) do
        if IsEnemy(inst, ent) and ent.components.combat.target == inst then
            local d = inst:GetDistanceSqToInst(ent)
            if nearest == nil or d < dist2 then nearest, dist2 = ent, d end
        end
    end
    if nearest == nil then self:StopProxy(); return end
    self._proxy_target = nearest
    local combat = inst.components.combat
    local action = inst:GetBufferedAction()
    if action ~= nil and action.action == ACTIONS.ATTACK and action.target ~= nearest then
        inst:ClearBufferedAction()
        action = nil
    end
    if action == nil and not combat:InCooldown()
        and (inst.sg == nil or not inst.sg:HasStateTag("attack")) then
        -- Wilson's player stategraph handles the standard ATTACK buffered
        -- action, not Combat:TryAttack's "doattack" event used by creature AI.
        inst.components.locomotor:PushAction(BufferedAction(inst, nearest, ACTIONS.ATTACK), true)
        if inst._rimuru_proxy_attack_seq ~= nil then
            inst._rimuru_proxy_attack_seq:set((inst._rimuru_proxy_attack_seq:value() + 1) % 256)
        end
    end
end

function RimuruBattleAura:ToggleAura()
    if self.active then self:StopAura(); return true end
    local book = self.inst.components.rimuru_abilitybook
    if self.tier == 0 then return false, L("尚未解析魔王霸气。") end
    if book == nil or book.magic < book:GetMagicCost(10) then
        return false, L("魔素不足。")
    end
    self.active = true
    if self.inst.SoundEmitter ~= nil then
        self.inst.SoundEmitter:PlaySound("rimuru_demon_aura/rimuru_demon_aura/demon_aura",
            "rimuru_demon_aura")
    end
    local burst = SpawnPrefab("abigaillevelupfx")
    if burst ~= nil then
        burst.Transform:SetPosition(self.inst.Transform:GetWorldPosition())
        burst.AnimState:SetMultColour(.48, .12, .72, 1)
    end
    if self.inst.components.talker ~= nil then
        self.inst.components.talker:Say(L("《告。魔王霸气已开启。》"))
    end
    if self.inst._rimuru_aura_active ~= nil then self.inst._rimuru_aura_active:set(true) end
    self.inst:PushEvent("rimuru_aura_visual_dirty")
    return true
end

function RimuruBattleAura:ClearTarget(target, linger)
    local state = self.affected[target]
    if state == nil then return end
    if target:IsValid() then
        if target.components.combat ~= nil then
            target.components.combat.externaldamagemultipliers:RemoveModifier(self.inst, "rimuru_demon_aura")
            local shared = target._rimuru_aura_shared
            if shared ~= nil then
                shared.owners[self] = nil
                RecomputeCombatAura(target)
            end
        end
        if linger and state.fearfx ~= nil then
            state.linger_until = GetTime() + FEAR_LINGER
            return
        end
        if target.components.locomotor ~= nil then
            target.components.locomotor:RemoveExternalSpeedMultiplier(target, self.speed_key)
        end
    end
    if state.fearfx ~= nil and state.fearfx:IsValid() then state.fearfx:Remove() end
    self.affected[target] = nil
end

function RimuruBattleAura:StopAura()
    self.active = false
    if self.inst.SoundEmitter ~= nil then self.inst.SoundEmitter:KillSound("rimuru_demon_aura") end
    if self.inst._rimuru_aura_active ~= nil then self.inst._rimuru_aura_active:set(false) end
    self.inst:PushEvent("rimuru_aura_visual_dirty")
    for target in pairs(self.affected) do self:ClearTarget(target) end
end

function RimuruBattleAura:AuraTick()
    if not self.active then return end
    local inst = self.inst
    if not IsAlive(inst) or inst:HasTag("playerghost") then self:StopAura(); return end
    local x, y, z = inst.Transform:GetWorldPosition()
    local current = {}
    for _, ent in ipairs(TheSim:FindEntities(x, y, z, AURA_RADIUS,
            { "_health" }, EXCLUDE_TAGS)) do
        local fear = self.tier == 3 and CanFear(inst, ent)
        if IsAlive(ent) and (fear or IsEnemy(inst, ent) or self.affected[ent] ~= nil) then
            current[ent] = true
            local state = self.affected[ent]
            if state == nil then
                state = {}
                self.affected[ent] = state
            end
            state.linger_until = nil
            if fear and (state.fearfx == nil or not state.fearfx:IsValid()) then
                state.fearfx = ShowScareEffect(ent)
            end
            if ent.components.locomotor ~= nil then
                ent.components.locomotor:SetExternalSpeedMultiplier(ent, self.speed_key,
                    fear and .2 or self.tier == 1 and .7 or .5)
            end
            if self.tier >= 2 and ent.components.combat ~= nil then
                ent.components.combat.externaldamagemultipliers:SetModifier(inst, .5, "rimuru_demon_aura")
            end
            if ent.components.combat ~= nil then
                local shared = ent._rimuru_aura_shared
                if shared == nil then
                    shared = { period = ent._rimuru_thought_shared ~= nil
                            and ent._rimuru_thought_shared.period
                            or ent.components.combat.min_attack_period,
                        canattack = ent.components.combat.canattack, owners = {} }
                    ent._rimuru_aura_shared = shared
                end
                shared.owners[self] = { tier = self.tier }
                RecomputeCombatAura(ent)
            end
            if fear then FleeFrom(ent, inst) end
        end
    end
    for ent, state in pairs(self.affected) do
        if not current[ent] then
            if state.linger_until == nil then
                self:ClearTarget(ent, self.tier == 3 and state.fearfx ~= nil and IsAlive(ent))
            elseif not IsAlive(ent) or GetTime() >= state.linger_until then
                self:ClearTarget(ent)
            else
                FleeFrom(ent, inst)
            end
        end
    end
end

function RimuruBattleAura:ToggleThoughtAcceleration()
    if self.thought_active then self:StopThoughtAcceleration(); return true end
    local book = self.inst.components.rimuru_abilitybook
    if not SkillState.Has(self.inst, "rimuru_skill_sage_5") then
        return false, L("尚未掌握大贤者Ⅴ。")
    end
    if book == nil or book.magic < book:GetMagicCost(20) then
        return false, L("魔素不足。")
    end
    self.thought_active = true
    if self.inst._rimuru_thought_active ~= nil then self.inst._rimuru_thought_active:set(true) end
    if self.inst.components.talker ~= nil then
        self.inst.components.talker:Say(SkillState.Has(self.inst, "rimuru_skill_sage_6")
            and L("《告。超速思考已启动。》")
            or L("《告。思考加速已启动；周围的行动速度正在下降。》"))
    end
    return true
end

function RimuruBattleAura:StopMegiddo(reason)
    if not self.megiddo_active then return end
    self.megiddo_active = false
    if self.inst._rimuru_megiddo_active ~= nil then
        self.inst._rimuru_megiddo_active:set(false)
    end
    if reason == "mana" and self.inst.components.talker ~= nil then
        self.inst.components.talker:Say(L("《告。魔素不足，神之怒已停止。》"))
    end
end

function RimuruBattleAura:ToggleMegiddo()
    if self.megiddo_active then self:StopMegiddo(); return true end
    local book = self.inst.components.rimuru_abilitybook
    if book == nil or not book.magic_unlocks.megiddo then
        return false, L("尚未解析神之怒。")
    end
    if TheWorld:HasTag("cave") or TheWorld.state.isnight then
        return false, L("《告。此处无法汇聚太阳光。》")
    end
    if book.magic < book:GetMagicCost(TheWorld.state.isdusk and 20 or 10) then
        return false, L("魔素不足。")
    end
    self.megiddo_active = true
    if self.inst._rimuru_megiddo_active ~= nil then
        self.inst._rimuru_megiddo_active:set(true)
    end
    if self.inst.components.talker ~= nil then
        self.inst.components.talker:Say(L("《告。神之怒，已展开。》"))
    end
    return true
end

function RimuruBattleAura:MegiddoTick()
    if not self.megiddo_active then return end
    local inst = self.inst
    if not IsAlive(inst) or inst:HasTag("playerghost")
        or TheWorld:HasTag("cave") or TheWorld.state.isnight then
        self:StopMegiddo(); return
    end
    local book = inst.components.rimuru_abilitybook
    if book == nil or not book.magic_unlocks.megiddo then
        self:StopMegiddo(); return
    end
    local x, y, z = inst.Transform:GetWorldPosition()
    local targets = TheSim:FindEntities(x, y, z, 20, SEARCH_TAGS, EXCLUDE_TAGS)
    local fired = false
    local dusk = TheWorld.state.isdusk
    local cost = book:GetMagicCost(dusk and 20 or 10)
    local damage = (100 + book.max_magic / 10) * (dusk and .5 or 1)
    for _, target in ipairs(targets) do
        if IsEnemy(inst, target) then
            local beams = (target:HasTag("epic") or target:HasTag("largecreature")) and 3 or 1
            for _ = 1, beams do
                if book.magic < cost then
                    self:StopMegiddo("mana")
                    book:SyncNetState()
                    return
                end
                book.magic = book.magic - cost
                local tx, _, tz = target.Transform:GetWorldPosition()
                local fx = SpawnPrefab("rimuru_megiddo_beam_fx")
                if fx ~= nil then
                    fx.Transform:SetPosition(tx, 0, tz)
                    fx:SetVariant(math.random(0, 10))
                end
                inst.SoundEmitter:PlaySound("rimuru_megiddo/rimuru_megiddo/megiddo")
                target.components.combat:GetAttacked(inst, damage, nil, "magic")
                fired = true
            end
        end
    end
    book:SyncNetState()
    if not fired then self:StopMegiddo() end
end

function RimuruBattleAura:ClearThoughtTarget(target)
    if not self.thought_affected[target] then return end
    if target:IsValid() then
        if target.components.locomotor ~= nil then
            target.components.locomotor:RemoveExternalSpeedMultiplier(target, "rimuru_thought_acceleration")
        end
        local shared = target._rimuru_thought_shared
        if shared ~= nil then
            shared.owners[self] = nil
            RecomputeAttackPeriod(target)
            if next(shared.owners) == nil then target._rimuru_thought_shared = nil end
        end
    end
    self.thought_affected[target] = nil
end

function RimuruBattleAura:StopThoughtAcceleration()
    if not self.thought_active then return end
    self.thought_active = false
    if self.inst._rimuru_thought_active ~= nil then self.inst._rimuru_thought_active:set(false) end
    for target in pairs(self.thought_affected) do self:ClearThoughtTarget(target) end
end

function RimuruBattleAura:ThoughtTick()
    if not self.thought_active then return end
    local inst = self.inst
    if not IsAlive(inst) or inst:HasTag("playerghost") then
        self:StopThoughtAcceleration(); return
    end
    local x, y, z = inst.Transform:GetWorldPosition()
    local current = {}
    for _, target in ipairs(TheSim:FindEntities(x, y, z, THOUGHT_RADIUS,
            nil, { "INLIMBO", "playerghost" })) do
        if target ~= inst and IsAlive(target) and target.components.locomotor ~= nil then
            current[target] = true
            self.thought_affected[target] = true
            local book = inst.components.rimuru_abilitybook
            local multiplier = book ~= nil and book.awakened_demon_lord
                and SkillState.Has(inst, "rimuru_skill_sage_6") and .1 or .5
            target.components.locomotor:SetExternalSpeedMultiplier(target,
                "rimuru_thought_acceleration", multiplier)
            if target.components.combat ~= nil then
                local shared = target._rimuru_thought_shared
                if shared == nil then
                    shared = { period = target._rimuru_aura_shared ~= nil
                        and target._rimuru_aura_shared.period
                        or target.components.combat.min_attack_period, owners = {} }
                    target._rimuru_thought_shared = shared
                end
                shared.owners[self] = true
                RecomputeAttackPeriod(target)
            end
        end
    end
    for target in pairs(self.thought_affected) do
        if not current[target] then self:ClearThoughtTarget(target) end
    end
end

function RimuruBattleAura:ManaTick()
    local book = self.inst.components.rimuru_abilitybook
    if book == nil then return end
    local cost = book:GetMagicCost((self.active and 10 or 0)
        + (self.proxy and PROXY_MANA_COST or 0)
        + (self.thought_active and 20 or 0))
    if cost > 0 then
        if book.magic < cost then
            self:StopAura()
            self:StopProxy("mana")
            self:StopThoughtAcceleration()
        else
            book.magic = book.magic - cost
            book:SyncNetState()
        end
    end
end

function RimuruBattleAura:OnSave()
    return { tier = self.tier }
end

function RimuruBattleAura:OnLoad(data)
    self:SetTier(data ~= nil and math.min(3, math.max(0, data.tier or 0)) or 0)
end

return RimuruBattleAura
