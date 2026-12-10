local Rules = require "rimuru_oath_defs"
local L = require "rimuru_locale"
local WORKER = { pigman = true, merm = true, bunnyman = true,
    mermguard = true, pigguard = true }
local BEE = { bee = true, butterfly = true }
local HOUND = { hound = true, firehound = true, icehound = true }

local function Dialogue(self)
    if TheWorld ~= nil and TheWorld.ismastersim == true
        and self.inst._rimuru_oath_id ~= nil then return require "rimuru_oath_dialogue" end
end

local function Speak(self, event, threat)
    local dialogue = Dialogue(self)
    if dialogue == nil then return end
    if threat ~= nil then
        if not threat:IsValid() or threat == self.owner or threat == self.inst
            or threat._rimuru_oath_owner ~= nil or threat:HasTag("player")
            or threat.components.health == nil or threat.components.health:IsDead() then return end
        local combat = self.inst.components.combat
        if combat ~= nil and combat.IsAlly ~= nil and combat:IsAlly(threat) then return end
        if self.order_anchor ~= nil and threat.GetDistanceSqToPoint ~= nil
            and threat:GetDistanceSqToPoint(self.order_anchor) > self:GetOrderRadius() ^ 2 then return end
    end
    return dialogue.Emit(self.inst, self.owner, event)
end

local RimuruOathBound = Class(function(self, inst)
    self.inst = inst
    self.owner = nil
    self.order = "follow"
    self.stay_position = nil
    self.order_anchor = nil
    self.no_target_since = nil
    self.last_work = 0
    local function OnSelfAttacked(_, data)
        self.defense_target = data ~= nil and data.attacker or nil
        self.defense_until = GetTime() + 4
        if self.defense_target ~= nil then Speak(self, "selfdefense", self.defense_target) end
    end
    inst:ListenForEvent("attacked", OnSelfAttacked)
    -- Native Combat emits blocked, not attacked, when damage is absorbed.
    inst:ListenForEvent("blocked", OnSelfAttacked)
    inst:ListenForEvent("doattack", function(_, data)
        if data ~= nil and data.target ~= nil then Speak(self, "attack", data.target) end
    end)
    inst:DoPeriodicTask(.5, function() self:Update() end)
end)

local function BringNear(inst, point)
    if point ~= nil and inst.components.locomotor ~= nil then
        inst.components.locomotor:GoToPoint(point)
    end
end

local function IsWorkTarget(inst, owner, target, order)
    if target == nil or not target:IsValid() or target == inst
        or target == owner or target:HasTag("INLIMBO") then return false end
    local prefab = inst.prefab
    if BEE[prefab] and order == "honey" then
        return target.components.harvestable ~= nil
            and target.components.harvestable:CanBeHarvested()
            and (target:HasTag("beebox") or target.prefab == "beebox")
    end
    if HOUND[prefab] and order == "hunt" then
        local owncombat = inst.components.combat
        local preycombat = target.components.combat
        return target.components.health ~= nil
                and not target.components.health:IsDead()
                and target.components.health.maxhealth < inst.components.health.maxhealth
                and owncombat ~= nil
                and (preycombat ~= nil and preycombat.defaultdamage or 0)
                    < (owncombat.defaultdamage or 0)
                and not target:HasTag("player")
                and not target:HasTag("companion")
                and not target:HasTag("structure")
                and not target:HasTag("epic")
                and target._rimuru_oath_owner == nil
    end
    if WORKER[prefab] then
        if order == "chop" or order == "mine" then
            return target.components.workable ~= nil
                and target.components.workable.action
                    == (order == "chop" and ACTIONS.CHOP or ACTIONS.MINE)
        elseif order == "collect" then
            return target.components.pickable ~= nil
                    and target.components.pickable.canbepicked
                or target.components.farmplanttendable ~= nil
                    and target.components.farmplanttendable.tendable
        end
    end
    return false
end

function RimuruOathBound:GetOrderRadius()
    return 25
end

function RimuruOathBound:FindWork()
    local owner = self.owner
    local point = self.order_anchor or self.inst:GetPosition()
    local nearby = TheSim:FindEntities(point.x, point.y or 0, point.z,
        self:GetOrderRadius(), nil,
        { "INLIMBO", "FX" })
    local chosen, distance = nil, math.huge
    for _, target in ipairs(nearby) do
        if IsWorkTarget(self.inst, owner, target, self.order) then
            local d = self.inst:GetDistanceSqToInst(target)
            if d < distance then chosen, distance = target, d end
        end
    end
    return chosen
end

local function Work(self, target)
    local inst, owner = self.inst, self.owner
    if HOUND[inst.prefab] and self.order == "hunt" then
        self:WatchDrops(target)
        if not inst:IsNear(target, 1.8) then
            BringNear(inst, target:GetPosition())
        elseif inst.components.combat ~= nil then
            inst.components.combat:SetTarget(target)
            inst.components.combat:TryAttack(target)
        end
        return
    end
    if not inst:IsNear(target, 2.5) then
        BringNear(inst, target:GetPosition())
        return
    end
    if GetTime() - self.last_work < 2 then return end
    if not self:CanContinueWork() then return end
    self.last_work = GetTime()
    self:WatchDrops(target)
    if BEE[inst.prefab] and self.order == "honey" then
        target.components.harvestable:Harvest(owner)
    elseif WORKER[inst.prefab] then
        if target.components.farmplanttendable ~= nil
            and target.components.farmplanttendable.tendable then
            if inst.sg ~= nil then
                inst._rimuru_oath_tend_target = target
                inst.sg:GoToState("rimuru_oath_tend")
            end
        else
            local action = target.components.pickable ~= nil
                    and target.components.pickable.canbepicked and ACTIONS.PICK
                or target.components.workable ~= nil
                    and target.components.workable.action or nil
            if action ~= nil and inst.PushBufferedAction ~= nil
                and (inst.GetBufferedAction == nil
                    or inst:GetBufferedAction() == nil) then
                inst:PushBufferedAction(BufferedAction(inst, target, action))
            end
        end
    end
end

local function GroundItems(x, z)
    local items = {}
    for _, item in ipairs(TheSim:FindEntities(x, 0, z, 4,
        { "_inventoryitem" }, { "INLIMBO" })) do
        if item.components.inventoryitem ~= nil
            and item.components.inventoryitem.owner == nil then
            items[item.GUID] = item
        end
    end
    return items
end

function RimuruOathBound:WatchDrops(target)
    if target == nil or not target:IsValid() then return end
    if self.order == "hunt" and self.loot_target == target then return end
    if self.order == "hunt" then
        self.loot_target = target
        local spawned = {}
        local killed_by_hound = false
        local function Transfer(item)
            if item ~= nil and self.inst:IsValid() and self.owner ~= nil
                and self.owner:IsValid() then
                self.inst:DoTaskInTime(0, function()
                    if self.inst:IsValid() then self:CollectOwnDrops({ item }) end
                end)
            end
        end
        local on_spawned = function(_, data)
            local item = data ~= nil and data.loot or nil
            if item ~= nil then
                if killed_by_hound then Transfer(item)
                else spawned[#spawned + 1] = item end
            end
        end
        local on_death = function(_, data)
            if self.loot_target == target then self.loot_target = nil end
            killed_by_hound = data ~= nil and data.afflicter == self.inst
            if killed_by_hound then
                for _, item in ipairs(spawned) do Transfer(item) end
            end
        end
        self.inst:ListenForEvent("loot_prefab_spawned", on_spawned, target)
        self.inst:ListenForEvent("death", on_death, target)
        self.inst:DoTaskInTime(20, function()
            if self.inst:IsValid() then
                self.inst:RemoveEventCallback("loot_prefab_spawned", on_spawned, target)
                self.inst:RemoveEventCallback("death", on_death, target)
                if self.loot_target == target then self.loot_target = nil end
            end
        end)
        return
    end
    local x, _, z = target.Transform:GetWorldPosition()
    local before = GroundItems(x, z)
    local spawned = {}
    local on_spawned = function(_, data)
        if data ~= nil and data.loot ~= nil then
            spawned[data.loot.GUID] = data.loot
        end
    end
    self.inst:ListenForEvent("loot_prefab_spawned", on_spawned, target)
    local function collect()
        if not self.inst:IsValid() or self.owner == nil or not self.owner:IsValid() then
            return
        end
        local newitems = {}
        for _, item in pairs(spawned) do
            newitems[#newitems + 1] = item
        end
        for guid, item in pairs(GroundItems(x, z)) do
            if before[guid] == nil and spawned[guid] == nil then
                newitems[#newitems + 1] = item
            end
        end
        self.inst:RemoveEventCallback("loot_prefab_spawned", on_spawned, target)
        self:CollectOwnDrops(newitems)
    end
    self.inst:DoTaskInTime(1.2, collect)
    self.inst:DoTaskInTime(20, function()
        if self.inst:IsValid() then
            self.inst:RemoveEventCallback("loot_prefab_spawned", on_spawned, target)
        end
    end)
end

function RimuruOathBound:CanContinueWork()
    if not self.storage_blocked then self:FlushFullBag() end
    if not self.storage_blocked then return true end
    local bag = self.inst._rimuru_oath_satchel
    if bag ~= nil and bag:IsValid() then
        for slot = 1, bag.components.container:GetNumSlots() do
            if bag.components.container.slots[slot] == nil then
                self.storage_blocked = false
                Speak(self, "work")
                return true
            end
        end
    end
    local vault = self.owner ~= nil and self.owner.components.rimuru_oath_vault
    if vault ~= nil and vault:HasEmptySlot() then
        self.storage_blocked = false
        Speak(self, "work")
        return true
    end
    return false
end

function RimuruOathBound:FlushFullBag()
    local bag = self.inst._rimuru_oath_satchel
    local vault = self.owner ~= nil and self.owner.components.rimuru_oath_vault
    if bag == nil or not bag:IsValid() or vault == nil then return end
    local container = bag.components.container
    for slot = 1, container:GetNumSlots() do
        if container.slots[slot] == nil then return end
    end
    for slot = 1, container:GetNumSlots() do
        local item = container.slots[slot]
        if item ~= nil then vault:StoreItem(item) end
    end
    for slot = 1, container:GetNumSlots() do
        if container.slots[slot] == nil then return end
    end
    if not self.storage_blocked then Speak(self, "full") end
    self.storage_blocked = true
end

function RimuruOathBound:CollectOwnDrops(items)
    local bag = self.inst._rimuru_oath_satchel
    local vault = self.owner ~= nil and self.owner.components.rimuru_oath_vault
    if bag == nil or not bag:IsValid() then return 0 end
    local count = 0
    for _, item in ipairs(items or {}) do
        if item ~= nil and item:IsValid() and item.components.inventoryitem ~= nil
            and (item.components.inventoryitem.owner == nil
                or item.components.inventoryitem.owner == self.inst) then
            local was_in_creature = item.components.inventoryitem.owner == self.inst
            if was_in_creature then
                item.components.inventoryitem:RemoveFromOwner(true)
            end
            if bag.components.container:GiveItem(item, nil, nil, false)
                or vault ~= nil and vault:StoreItem(item) then
                count = count + 1
                self:FlushFullBag()
            else
                if was_in_creature and item:IsValid()
                    and item.components.inventoryitem.owner == nil
                    and self.inst.components.inventory ~= nil then
                    self.inst.components.inventory:GiveItem(item, nil,
                        self.inst:GetPosition())
                end
                if not self.storage_blocked then Speak(self, "full") end
                self.storage_blocked = true
                if self.owner.components.talker ~= nil
                    and (self.last_full_notice == nil or GetTime() - self.last_full_notice > 10) then
                    self.last_full_notice = GetTime()
                    self.owner.components.talker:Say(L("《告。虚空宝箱与魔物背包已满，已停止采集。》"))
                end
            end
        end
    end
    return count
end

function RimuruOathBound:SetOwner(owner)
    if self.owner ~= nil and self._owner_dialogue_callbacks ~= nil then
        for event, callback in pairs(self._owner_dialogue_callbacks) do
            self.inst:RemoveEventCallback(event, callback, self.owner)
        end
    end
    self._owner_dialogue_callbacks = {}
    self.owner = owner
    if self.inst.prefab == "dragonfly" then
        require("rimuru_oath_dragonfly").Apply(self.inst)
    end
    local dialogue = Dialogue(self)
    if dialogue ~= nil then dialogue.Bind(self.inst, owner) end
    local function ListenOwner(event, callback)
        self._owner_dialogue_callbacks[event] = callback
        self.inst:ListenForEvent(event, callback, owner)
    end
    local combat = self.inst.components.combat
    if combat ~= nil and self._original_can_target == nil then
        self._original_can_target = combat.CanTarget
        combat.CanTarget = function(component, target, ...)
            if not self:AllowsCombatTarget(target) then return false end
            return self._original_can_target(component, target, ...)
        end
    end
    if owner ~= nil then
        if not self._picksomething_bound then
        self._picksomething_bound = true
        self.inst:ListenForEvent("picksomething", function(_, data)
            if data ~= nil and type(data.loot) == "table" then
                self.inst:DoTaskInTime(0, function()
                    if self.inst:IsValid() then self:CollectOwnDrops(data.loot) end
                end)
            end
        end)
        end
        local function OnOwnerAttacked(_owner, data)
            self.defense_target = data ~= nil and data.attacker or nil
            self.defense_until = GetTime() + 4
            if self.defense_target ~= nil then Speak(self, "protect", self.defense_target) end
        end
        ListenOwner("attacked", OnOwnerAttacked)
        ListenOwner("blocked", OnOwnerAttacked)
        ListenOwner("onattackother", function(_owner, data)
            self.defense_target = data ~= nil and data.target or nil
            self.defense_until = GetTime() + 4
            if self.defense_target ~= nil then Speak(self, "attack", self.defense_target) end
        end)
        if WORKER[self.inst.prefab] then
            ListenOwner("working", function(_, data)
                local target = data ~= nil and data.target or nil
                local action = target ~= nil and target.components.workable ~= nil
                    and target.components.workable.action or nil
                if self.order == "follow" and target ~= nil and target:IsValid()
                    and (action == ACTIONS.CHOP or action == ACTIONS.MINE) then
                    if self.follow_work_target ~= target then Speak(self, "work") end
                    self.follow_work_target = target
                    self.follow_work_until = GetTime() + 4
                end
            end)
        end
    end
end

function RimuruOathBound:GetDefenseTarget()
    local owner = self.owner
    local function InPost(target)
        if self.order == "follow" or self.order_anchor == nil then return true end
        local x, _, z
        if target.Transform ~= nil then
            x, _, z = target.Transform:GetWorldPosition()
        elseif target.GetPosition ~= nil then
            local position = target:GetPosition()
            x, z = position.x, position.z
        end
        if x == nil or z == nil then return false end
        local dx, dz = x - self.order_anchor.x, z - self.order_anchor.z
        return dx * dx + dz * dz <= self:GetOrderRadius() ^ 2
    end
    local function ValidThreat(target)
        return target ~= nil and target:IsValid() and target ~= owner and target ~= self.inst
            and target._rimuru_oath_owner ~= owner
            and target.components.health ~= nil
            and not target.components.health:IsDead() and InPost(target)
    end
    -- A fresh hit takes priority over a stale combat.target, which may still
    -- point to something the owner fought before assigning this post.
    local target = self.defense_until ~= nil and GetTime() < self.defense_until
        and self.defense_target or nil
    if not ValidThreat(target) then
        target = owner ~= nil and owner.components.combat ~= nil
            and owner.components.combat.target or nil
    end
    if not ValidThreat(target) then target = nil end
    if target == nil then
        local point = self.order_anchor or self.inst:GetPosition()
        for _, threat in ipairs(TheSim:FindEntities(point.x, point.y or 0,
            point.z, self:GetOrderRadius(), { "_combat" }, { "INLIMBO", "player" })) do
            local victim = threat.components.combat ~= nil
                and threat.components.combat.target or nil
            -- Target intent also protects before a hit (including dodged or
            -- immune hits). Fixed guards retain their existing structure duty.
            local defending_structure = self.order == "stay" and victim ~= nil
                and victim:IsValid() and victim:HasTag("structure")
            if (victim == owner or victim == self.inst or defending_structure)
                and ValidThreat(threat) then
                target = threat
                break
            end
        end
    end
    return ValidThreat(target) and target or nil
end

function RimuruOathBound:AllowsCombatTarget(target)
    if target == nil or target == self.owner
        or target._rimuru_oath_owner == self.owner then return false end
    if target == self:GetDefenseTarget() then return true end
    if self.order == "hunt" and self.order_anchor ~= nil then
        local x, _, z
        if target.Transform ~= nil then
            x, _, z = target.Transform:GetWorldPosition()
        elseif target.GetPosition ~= nil then
            local point = target:GetPosition()
            x, z = point.x, point.z
        end
        if x == nil or z == nil then return false end
        local dx, dz = x - self.order_anchor.x, z - self.order_anchor.z
        if dx * dx + dz * dz > 25 * 25 then return false end
    end
    return self.order == "hunt" and HOUND[self.inst.prefab]
        and IsWorkTarget(self.inst, self.owner, target, "hunt")
        and target.components.health ~= nil
end

function RimuruOathBound:SetOrder(order, silent)
    if not Rules.CanOrder(self.inst.prefab, order) or order == "recall" then
        return false
    end
    local changed = self.order ~= order
    self.order = order
    self.pending_dialogue = nil
    self.order_anchor = order ~= "follow" and self.inst:GetPosition() or nil
    self.stay_position = order == "stay" and self.order_anchor or nil
    self.no_target_since = nil
    self.follow_work_target = nil
    self.follow_work_until = nil
    -- Vanilla follower leashing ports a sleeping creature back to its player
    -- leader. Keep the owner link, but disable that port while on a fixed post.
    local follower = self.inst.components.follower
    if follower ~= nil then
        if order == "follow" and follower.EnableLeashing ~= nil then
            follower:EnableLeashing()
        elseif order ~= "follow" and follower.DisableLeashing ~= nil then
            follower:DisableLeashing()
        end
    end
    -- Named workers use one controller even while following: native worker
    -- brains otherwise interrupt mining/chopping with wandering and food tasks.
    -- Other species retain native follow behaviour outside fixed orders.
    if self.inst.prefab == "dragonfly" or WORKER[self.inst.prefab] or HOUND[self.inst.prefab]
        or BEE[self.inst.prefab] then
        if order == "follow" and not WORKER[self.inst.prefab] and self.inst.prefab ~= "dragonfly" then
            if self.inst.RestartBrain ~= nil then self.inst:RestartBrain("rimuru_oath_follow") end
        elseif self.inst.StopBrain ~= nil then
            self.inst:StopBrain("rimuru_oath_order")
        end
    end
    if changed and not silent then
        local event = order == "follow" and "follow" or order == "stay" and "stay" or "work"
        self.pending_dialogue = not Speak(self, event) and event or nil
    end
    return true
end

function RimuruOathBound:Update()
    local inst, owner = self.inst, self.owner
    if owner == nil or not owner:IsValid() or not inst:IsValid()
        or inst.components.health == nil or inst.components.health:IsDead() then return end
    -- A mounted beefalo is moved and attacks through its rider's stategraph.
    if inst.components.rideable~=nil and inst.components.rideable:IsBeingRidden() then return end
    -- DST disables the brain/stategraph when the entity sleeps outside active
    -- simulation. Do not scan, queue work, or advance the empty-post timer.
    if inst.IsAsleep ~= nil and inst:IsAsleep() then return end
    local dialogue = Dialogue(self)
    if dialogue ~= nil then dialogue.UpdateGreeting(inst, owner) end
    if self.pending_dialogue ~= nil and Speak(self, self.pending_dialogue) then
        self.pending_dialogue = nil
    end
    local combat = inst.components.combat
    if combat ~= nil and combat.target == owner then combat:SetTarget(nil) end
    if self.order_anchor ~= nil
        and inst:GetDistanceSqToPoint(self.order_anchor) > self:GetOrderRadius() ^ 2 then
        local queued = inst.GetBufferedAction ~= nil and inst:GetBufferedAction() or nil
        if queued ~= nil and inst.ClearBufferedAction ~= nil then
            inst:ClearBufferedAction()
        end
        if combat ~= nil and combat.target ~= nil then combat:SetTarget(nil) end
        BringNear(inst, self.order_anchor)
        return
    end
    local defense = self:GetDefenseTarget()
    if defense ~= nil and combat ~= nil then
        local victim = defense.components.combat ~= nil and defense.components.combat.target or nil
        if victim == owner or victim == inst then
            Speak(self, victim == owner and "protect" or "selfdefense", defense)
        end
        self.no_target_since = nil
        local queued = inst.GetBufferedAction ~= nil and inst:GetBufferedAction() or nil
        if queued ~= nil and (queued.action == ACTIONS.CHOP
                or queued.action == ACTIONS.MINE
                or queued.action == ACTIONS.PICK) then
            inst:ClearBufferedAction()
        end
        if inst.sg ~= nil and inst.sg.currentstate ~= nil
            and (inst.sg.currentstate.name == "rimuru_oath_work"
                or inst.sg.currentstate.name == "rimuru_oath_tend"
                or inst.sg.currentstate.name == "chop") then
            inst._rimuru_oath_tend_target = nil
            inst.sg:GoToState("idle")
        end
        combat:SetTarget(defense)
        if not inst:IsNear(defense, 1.8) then
            BringNear(inst, defense:GetPosition())
        else
            combat:TryAttack(defense)
        end
        return
    end
    if combat ~= nil and combat.target ~= nil
        and not self:AllowsCombatTarget(combat.target) then
        local queued = inst.GetBufferedAction ~= nil and inst:GetBufferedAction() or nil
        if queued ~= nil and queued.action == ACTIONS.ATTACK
            and queued.target == combat.target and inst.ClearBufferedAction ~= nil then
            inst:ClearBufferedAction()
        end
        combat:SetTarget(nil)
    end
    if self.order == "stay" then
        if self.stay_position ~= nil and inst:GetDistanceSqToPoint(self.stay_position) > 9 then
            BringNear(inst, self.stay_position)
        elseif inst.components.locomotor ~= nil then
            inst.components.locomotor:Stop()
        end
    elseif self.order == "chop" or self.order == "mine"
        or self.order == "collect" or self.order == "hunt"
        or self.order == "honey" then
        local target = self:FindWork()
        if target ~= nil then
            self.no_target_since = nil
            Work(self, target)
        elseif self.order == "chop" or self.order == "mine"
            or self.order == "collect" then
            if self.storage_blocked then
                self.no_target_since = nil
            elseif self.no_target_since == nil then
                self.no_target_since = GetTime()
            elseif GetTime() - self.no_target_since >= 5 then
                local oathbook = owner.components.rimuru_oathbook
                if oathbook ~= nil and inst._rimuru_oath_id ~= nil then
                    oathbook:Recall(inst._rimuru_oath_id)
                end
                return
            end
        end
        if self.order_anchor ~= nil and target == nil
            and inst:GetDistanceSqToPoint(self.order_anchor) > 9 then
            BringNear(inst, self.order_anchor)
        end
    elseif self.order == "follow" then
        local target = self.follow_work_target
        if WORKER[inst.prefab] and target ~= nil
            and target:IsValid() and target.components.workable ~= nil
            and target.components.workable.workleft > 0
            and owner:IsNear(target, 8) and inst:IsNear(owner, 12) then
            Work(self, target)
        else
            self.follow_work_target = nil
            if WORKER[inst.prefab] or inst.prefab == "dragonfly" then
                local queued = inst.GetBufferedAction ~= nil and inst:GetBufferedAction() or nil
                if queued ~= nil and (queued.action == ACTIONS.CHOP or queued.action == ACTIONS.MINE)
                    and inst.ClearBufferedAction ~= nil then inst:ClearBufferedAction() end
                local busy = inst.sg ~= nil and inst.sg.HasStateTag ~= nil and inst.sg:HasStateTag("busy")
                if not busy and inst:GetDistanceSqToInst(owner) > 20 then
                    self._following_owner = true
                    BringNear(inst, owner:GetPosition())
                elseif not busy and self._following_owner and inst:GetDistanceSqToInst(owner) <= 9 then
                    self._following_owner = nil
                    if inst.components.locomotor ~= nil then inst.components.locomotor:Stop() end
                end
            elseif inst:GetDistanceSqToInst(owner) > 20 then
                BringNear(inst, owner:GetPosition())
            end
        end
    end
end

return RimuruOathBound
