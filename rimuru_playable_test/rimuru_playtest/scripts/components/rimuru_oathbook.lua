local Rules = require "rimuru_oath_defs"
local SkillState = require "rimuru_skill_state"
local L = require "rimuru_locale"
local Stats = require "rimuru_oath_stats"

local function SceneDialogue(creature, owner, event)
    if TheWorld ~= nil and TheWorld.ismastersim == true then
        return require("rimuru_oath_dialogue").Emit(creature, owner, event)
    end
    return false
end

local RimuruOathBook = Class(function(self, inst)
    self.inst = inst
    self.roster = {}
    self.active = {}
    self.next_id = 1
    self.sacrificed_magic = 0
    self.pending_naming = nil
    if inst.DoPeriodicTask ~= nil then
        inst:DoPeriodicTask(5, function() self:AdvanceStoredHealing() end)
    end
end)

local function WorldDays()
    local state = TheWorld ~= nil and TheWorld.state or nil
    if state == nil or type(state.cycles) ~= "number" then return nil end
    return state.cycles + (type(state.time) == "number" and state.time or 0)
end

local function Rank(owner)
    for rank = 5, 1, -1 do
        if SkillState.Has(owner, "rimuru_skill_oath_" .. rank) then return rank end
    end
    return 0
end

local function IsBoss(target)
    -- Native beefalo are largecreature for physics, but ordinary oath mounts.
    if target.prefab=="beefalo" then return false end
    return target:HasTag("epic") or target:HasTag("largecreature")
        or target:HasTag("giant")
end

local function HasOtherOwner(target)
    local follower = target.components.follower
    if follower ~= nil and follower.leader ~= nil then return true end
    local inventoryitem = target.components.inventoryitem
    if inventoryitem ~= nil and inventoryitem.owner ~= nil then return true end
    local domesticatable = target.components.domesticatable
    if domesticatable ~= nil and domesticatable:IsDomesticated() then return true end
    return target:HasTag("player") or target:HasTag("companion")
        and domesticatable == nil
end

local function IsCreature(target)
    if target == nil or not target:IsValid() or target.components.health == nil
        or target.components.health:IsDead() or target.components.locomotor == nil
        or target.prefab == nil or target:HasTag("INLIMBO")
        or target:HasTag("structure") or target:HasTag("wall")
        or target:HasTag("plant") or target:HasTag("player") then
        return false
    end
    return true
end

local function GetEntry(self, id)
    for _, entry in ipairs(self.roster) do
        if entry.id == id then return entry end
    end
end

local function RemoveEntry(self, id)
    for index, entry in ipairs(self.roster) do
        if entry.id == id then
            table.remove(self.roster, index)
            return entry
        end
    end
end

local function Snapshot(target)
    local record = target:GetSaveRecord()
    if record == nil or record.prefab ~= target.prefab then return nil end
    record.id = nil -- A restored creature receives a fresh GUID.
    record.x, record.y, record.z = nil, nil, nil
    record.puid, record.rx, record.ry, record.rz = nil, nil, nil, nil
    return record
end

local function SaveBag(creature, entry, destroy)
    local bag = creature._rimuru_oath_satchel
    if bag == nil or not bag:IsValid() then return nil end
    local data, references = bag.components.container:OnSave()
    entry.bag = data
    if destroy then
        bag.components.container:DestroyContents()
        bag:Remove()
        creature._rimuru_oath_satchel = nil
    end
    return references
end

function RimuruOathBook:GetRank()
    return Rank(self.inst)
end

function RimuruOathBook:SyncNetState()
    local active = 0
    for _, creature in pairs(self.active) do
        if creature ~= nil and creature:IsValid() then active = active + 1 end
    end
    self.inst._rimuru_oath_roster_count:set(#self.roster)
    self.inst._rimuru_oath_active_count:set(active)
    self.inst._rimuru_oath_sacrifice:set(math.min(65535,
        math.floor(self.sacrificed_magic + .5)))
end

-- The mouse can hover a client-only health bar or an effect instead of the
-- creature underneath it. Resolve the actual creature on the server, using
-- the world click position when the hovered GUID is not a creature.
function RimuruOathBook:ResolveNamingTarget(guid, x, z)
    local hovered = type(guid) == "number" and Ents[guid] or nil
    if IsCreature(hovered) then return hovered end
    if type(x) ~= "number" or type(z) ~= "number"
        or x ~= x or z ~= z or math.abs(x) > 100000 or math.abs(z) > 100000 then
        return nil
    end
    local nearest, best_distance_sq = nil, 3.5 * 3.5
    for _, candidate in ipairs(TheSim:FindEntities(x, 0, z, 3.5)) do
        if IsCreature(candidate) and candidate.Transform ~= nil then
            local cx, _, cz = candidate.Transform:GetWorldPosition()
            local distance_sq = (cx - x) * (cx - x) + (cz - z) * (cz - z)
            if distance_sq < best_distance_sq then
                nearest, best_distance_sq = candidate, distance_sq
            end
        end
    end
    return nearest
end

function RimuruOathBook:CanPrepareName(target)
    local rank = Rank(self.inst)
    local limit = Rules.GetLimits(rank)
    if limit == nil then return false, L("《告。尚未习得魔物命名。》") end
    if #self.roster >= limit.roster then return false, L("《告。誓约名册已满。》") end
    if not IsCreature(target) or target == self.inst then
        return false, L("《告。没有找到可命名的生物，请点选生物身体。》")
    end
    if target.components.rideable~=nil and target.components.rideable:IsBeingRidden() then
        return false, L("《告。请先下坐骑，再为它命名。》")
    end
    if HasOtherOwner(target) or target._rimuru_oath_naming_by ~= nil
        and target._rimuru_oath_naming_by ~= self.inst then
        return false, L("《告。这个目标无法立下誓约。》")
    end
    if IsBoss(target) and rank < 4 then
        return false, L("《告。巨兽誓约需要第四级。》")
    end
    if not self.inst:IsNear(target, 10) then
        return false, L("《告。目标距离过远。》")
    end
    local book = self.inst.components.rimuru_abilitybook
    local cost = Rules.NamingCost(target.components.health.maxhealth)
    if book == nil or cost == nil or book.max_magic - cost < 1 then
        return false, L("《告。魔素上限不足，无法命名。》")
    end
    return true, cost
end

function RimuruOathBook:CanName(target, name, color)
    local allowed, cost = self:CanPrepareName(target)
    if not allowed then return false, cost end
    if Rules.CleanName(name) == nil or Rules.COLORS[color] == nil then
        return false, L("《告。名字或颜色无效。》")
    end
    return true, cost
end

function RimuruOathBook:EndNaming()
    local pending = self.pending_naming
    if pending == nil then return end
    self.pending_naming = nil
    if pending.timeout ~= nil then pending.timeout:Cancel() end
    local target = pending.target
    if target ~= nil and target:IsValid() then
        target._rimuru_oath_naming_by = nil
        if target.components.combat ~= nil then
            target.components.combat.canattack = pending.canattack
        end
        if pending.brain_was_running and target.brain ~= nil
            and target.components.health ~= nil
            and not target.components.health:IsDead() then
            target:RestartBrain("rimuru_oath_naming")
        end
        if pending.ondeath ~= nil then
            target:RemoveEventCallback("death", pending.ondeath)
        end
    end
end

function RimuruOathBook:BeginNaming(target)
    self:EndNaming()
    local allowed, cost = self:CanPrepareName(target)
    if not allowed then return false, cost end
    local pending = { target = target }
    self.pending_naming = pending
    target._rimuru_oath_naming_by = self.inst
    if target.components.combat ~= nil then
        pending.canattack = target.components.combat.canattack
        target.components.combat.canattack = false
        target.components.combat:DropTarget()
    end
    if target.components.locomotor ~= nil then target.components.locomotor:Stop() end
    pending.brain_was_running = target.brain ~= nil and not target.brain.stopped
    if pending.brain_was_running then target:StopBrain("rimuru_oath_naming") end
    pending.ondeath = function() self:EndNaming() end
    target:ListenForEvent("death", pending.ondeath)
    pending.timeout = self.inst:DoTaskInTime(120, function() self:EndNaming() end)
    return true, cost
end

function RimuruOathBook:OnRemoveFromEntity()
    self:EndNaming()
end

function RimuruOathBook:Name(target, name, color)
    local allowed, cost = self:CanName(target, name, color)
    if not allowed then return false, cost end
    local record = Snapshot(target)
    if record == nil then return false, L("《告。目标的状态无法安全收容。》") end
    if target.prefab=="beefalo" then
        require("rimuru_oath_beefalo").Apply(target)
        record=Snapshot(target)
        if record==nil then return false, L("《告。目标的状态无法安全收容。》") end
    end
    local book = self.inst.components.rimuru_abilitybook
    local id = self.next_id
    self.next_id = id + 1
    local entry = {
        id = id, prefab = target.prefab, name = Rules.CleanName(name),
        color = color, boss = IsBoss(target), cost = cost,
        maxhealth = target.components.health.maxhealth,
        record = record, command = "follow",
        last_heal_day = WorldDays(),
    }
    local captured = Stats.Capture(target)
    entry.base_health = captured.base_health
    entry.base_damage = captured.base_damage
    entry.base_speed = captured.base_speed
    Stats.NormalizeEntry(entry)
    table.insert(self.roster, entry)
    book.max_magic = book.max_magic - cost
    book.magic = math.min(book.magic, book.max_magic)
    self.sacrificed_magic = self.sacrificed_magic + cost
    book:SyncNetState()
    target:Remove()
    self:SyncNetState()
    return true
end

function RimuruOathBook:Summon(id)
    local entry = GetEntry(self, id)
    if entry == nil then return false, L("《告。誓约记录不存在。》") end
    if entry.site_id ~= nil then return false, L("《告。魔物正在工作，请先取消工作。》") end
    self:AdvanceStoredHealing()
    if self.active[id] ~= nil then return false, L("《告。魔物已经在身边。》") end
    local book = self.inst.components.rimuru_abilitybook
    if self.inst:HasTag("rimuru_slime")
        or book ~= nil and book.mimic_form ~= "human" then
        return false, L("《告。召唤魔物需要人形态。》")
    end
    local bosses, normal = 0, 0
    for active_id, creature in pairs(self.active) do
        if creature ~= nil and creature:IsValid() then
            local active_entry = GetEntry(self, active_id)
            if active_entry ~= nil and active_entry.boss then bosses = bosses + 1
            else normal = normal + 1 end
        end
    end
    for _, assigned in ipairs(self.roster) do
        if assigned.site_id ~= nil then normal = normal + 1 end
    end
    if not Rules.CanSummon(Rank(self.inst), bosses, normal, entry.boss) then
        return false, L("《告。同时召唤的数量已达上限。》")
    end
    if type(entry.cost) ~= "number" or entry.cost < 1 then
        return false, L("《告。誓约记录已损坏，无法召唤。》")
    end
    local cost = book ~= nil and book:GetMagicCost(entry.cost / 10) or nil
    if book == nil or book.magic < cost then
        return false, L("《告。魔素不足。》")
    end
    local x, _, z = self.inst.Transform:GetWorldPosition()
    local offset = FindWalkableOffset(Vector3(x, 0, z), math.random() * TWOPI,
        2, 8, true, false)
    if offset == nil then return false, L("《告。附近没有可召唤的位置。》") end
    local record = entry.record
    Stats.NormalizeEntry(entry)
    record.x, record.y, record.z = x + offset.x, 0, z + offset.z
    if record.prefab == "dragonfly" then
        require("rimuru_oath_dragonfly").PrepareRecord(record)
    end
    local creature = SpawnSaveRecord(record)
    record.x, record.y, record.z = nil, nil, nil
    if creature == nil then return false, L("《告。魔物无法复原。》") end
    if creature.prefab=="beefalo" then require("rimuru_oath_beefalo").Apply(creature) end
    Stats.NormalizeEntry(entry, creature)
    Stats.Apply(creature, entry)
    creature.persists = false
    creature:AddTag("companion")
    creature:AddTag("rimuru_oath_companion")
    creature._rimuru_oath_owner = self.inst
    creature._rimuru_oath_id = id
    creature._rimuru_oath_welcome_day = entry.welcome_day
    local bag = SpawnPrefab("rimuru_oath_satchel")
    if bag == nil then
        creature:Remove()
        return false, L("《告。魔物背包未能生成。》")
    end
    bag.entity:SetParent(creature.entity)
    creature._rimuru_oath_satchel = bag
    if entry.bag ~= nil then
        bag.components.container:OnLoad(entry.bag, self.loaded_newents)
    end
    if creature.components.named == nil then creature:AddComponent("named") end
    creature.components.named:SetName(entry.name)
    if creature.components.follower == nil then creature:AddComponent("follower") end
    creature.components.follower.neverexpire = true
    if TheWorld ~= nil and TheWorld.ismastersim == true then
        require("rimuru_oath_dialogue").Bind(creature, self.inst)
    end
    creature.components.follower:SetLeader(self.inst)
    creature:AddComponent("rimuru_oathbound")
    creature.components.rimuru_oathbound:SetOwner(self.inst)
    local saved_order = entry.command or "follow"
    if saved_order == "attack" then saved_order = "follow" end
    if saved_order == "gather" then
        saved_order = (entry.prefab == "hound" or entry.prefab == "firehound"
            or entry.prefab == "icehound") and "hunt" or "collect"
    end
    if not Rules.CanOrder(entry.prefab, saved_order) then saved_order = "follow" end
    entry.command = saved_order
    creature.components.rimuru_oathbound:SetOrder(saved_order, true)
    local label = SpawnPrefab("rimuru_oath_name_fx")
    if label ~= nil then
        label.entity:SetParent(creature.entity)
        label:SetOathName(entry.name, entry.color)
        creature._rimuru_oath_label = label
    end
    self.active[id] = creature
    entry.last_heal_day = WorldDays()
    self:SyncNetState()
    book.magic = book.magic - cost
    book:SyncNetState()
    creature:ListenForEvent("death", function()
        if self.active[id] == creature then
            if creature._rimuru_oath_satchel ~= nil then
                creature._rimuru_oath_satchel.components.container:DropEverything(
                    creature:GetPosition())
                creature._rimuru_oath_satchel:Remove()
                creature._rimuru_oath_satchel = nil
            end
            self.active[id] = nil
            RemoveEntry(self, id)
            self:SyncNetState()
            if self.inst:IsValid() and self.inst.components.talker ~= nil then
                self.inst.components.talker:Say(L("《告。誓约魔物战死，记录已消失。》"))
            end
        end
    end)
    creature:ListenForEvent("onremove", function()
        if self.active[id] == creature then self.active[id] = nil end
        self:SyncNetState()
    end)
    SceneDialogue(creature, self.inst, "summon")
    return true
end

function RimuruOathBook:Recall(id)
    local creature = self.active[id]
    local entry = GetEntry(self, id)
    if creature == nil or entry == nil then return false, L("《告。魔物不在此处分片。》") end
    if not creature:IsValid() or creature.components.health == nil
        or creature.components.health:IsDead() then
        self.active[id] = nil
        RemoveEntry(self, id)
        self:SyncNetState()
        return false, L("《告。誓约魔物已经死亡。》")
    end
    if creature.prefab=="beefalo" then require("rimuru_oath_beefalo").Dismount(creature) end
    local record = Snapshot(creature)
    if record == nil then return false, L("《告。当前无法安全收回魔物。》") end
    local health = creature.components.health
    local healing_retreat = type(health.currenthealth) == "number" and type(health.maxhealth) == "number"
        and health.currenthealth <= health.maxhealth * .1
    if healing_retreat then
        SceneDialogue(creature, self.inst, "heal")
    end
    entry.welcome_day = creature._rimuru_oath_welcome_day or entry.welcome_day
    entry.record = record
    entry.last_heal_day = WorldDays()
    SaveBag(creature, entry, true)
    self.active[id] = nil
    creature:Remove()
    self:SyncNetState()
    if healing_retreat and TheWorld ~= nil and TheWorld.ismastersim == true then
        require("rimuru_oath_dialogue").ReportHealing(creature, self.inst, entry.name)
    end
    return true
end

function RimuruOathBook:AssignLumber(id, site)
    local entry = GetEntry(self,id)
    if entry == nil or entry.site_id ~= nil or site == nil
        or not site:IsOwner(self.inst) or site:MemberCount() >= 5 then
        return false,L("《告。无法入驻此场地。》")
    end
    if not site:Supports(entry.prefab) then
        return false,L("《告。这只魔物无法执行该命令。》")
    end
    local bosses,normal=0,0
    for _, candidate in ipairs(self.roster) do
        if candidate.id ~= id and (self.active[candidate.id] ~= nil or candidate.site_id ~= nil) then
            if candidate.boss then bosses=bosses+1 else normal=normal+1 end
        end
    end
    if not Rules.CanSummon(Rank(self.inst),bosses,normal,false) then
        return false,L("《告。同时召唤的数量已达上限。》")
    end
    self:AdvanceStoredHealing()
    if self.active[id] ~= nil then
        local ok,reason=self:Recall(id)
        if not ok then return false,reason end
    end
    if entry.record == nil or entry.record.data == nil or entry.record.data.health == nil then
        return false,L("《告。誓约记录已损坏，无法召唤。》")
    end
    if not site:AddMember(entry) then return false,L("《告。无法入驻此场地。》") end
    entry.site_kind=site.production_kind or "lumber"
    entry.site_id=site.site_id
    entry.site_shard=tostring(TheShard:GetShardId())
    entry.record,entry.bag=nil,nil
    self:SyncNetState()
    return true
end

function RimuruOathBook:RecallAll()
    for id in pairs(self.active) do self:Recall(id) end
end

function RimuruOathBook:Command(id, order)
    local entry = GetEntry(self, id)
    local creature = self.active[id]
    if entry == nil or creature == nil or not creature:IsValid()
        or creature.components.rimuru_oathbound == nil then
        return false, L("《告。请先召唤这只魔物。》")
    end
    if not Rules.CanOrder(entry.prefab, order) or order == "recall" then
        return false, L("《告。这只魔物无法执行该命令。》")
    end
    if not creature.components.rimuru_oathbound:SetOrder(order) then
        return false, L("《告。未知的指挥命令。》")
    end
    entry.command = order
    return true
end

function RimuruOathBook:GetSatchel(id)
    local creature = self.active[id]
    local bag = creature ~= nil and creature:IsValid()
        and creature._rimuru_oath_satchel or nil
    return bag ~= nil and bag:IsValid() and bag.components.container or nil
end

local ROSTER_FILTERS = { all=true, idle=true, stay=true, production=true,
    lumber=true, mining=true, gathering=true, apiary=true, hunting=true }

function RimuruOathBook:GetRoster(filter)
    filter = ROSTER_FILTERS[filter] and filter or "all"
    self:AdvanceStoredHealing()
    local result = {}
    for _, entry in ipairs(self.roster) do
        local creature = self.active[entry.id]
        local active = creature ~= nil and creature:IsValid()
        local saved = entry.record ~= nil and entry.record.data ~= nil
            and entry.record.data.health or nil
        local health = active and creature.components.health ~= nil
            and creature.components.health.currenthealth or saved ~= nil and saved.health or nil
        local healing = not active and entry.site_id == nil and type(health) == "number"
            and type(entry.maxhealth) == "number" and health < entry.maxhealth
        local sitekind = entry.site_id ~= nil and (entry.site_kind
            or tostring(entry.site_id):match(":([%a]+):") or "lumber") or nil
        local status = entry.site_id ~= nil and "production"
            or active and entry.command == "stay" and "stay"
            or active and "following" or healing and "healing" or "stored"
        if filter == "all" or filter == status
            or filter == "idle" and status ~= "production" and status ~= "stay"
            or status == "production" and filter == sitekind then
            table.insert(result, {
                id=entry.id, name=entry.name, prefab=entry.prefab, color=entry.color,
                boss=entry.boss, active=active, health=health, maxhealth=entry.maxhealth,
                status=status, sitekind=sitekind, healing=healing,
            })
        end
    end
    return result
end

function RimuruOathBook:AdvanceStoredHealing(now)
    now = now or WorldDays()
    if type(now) ~= "number" then return end
    for _, entry in ipairs(self.roster) do
        if self.active[entry.id] == nil and entry.site_id == nil then
            local last = entry.last_heal_day
            local saved = entry.record ~= nil and entry.record.data ~= nil
                and entry.record.data.health or nil
            if type(last) == "number" and now > last
                and saved ~= nil and type(saved.health) == "number"
                and type(entry.maxhealth) == "number" then
                saved.health = math.min(entry.maxhealth,
                    saved.health + (now - last) * entry.maxhealth * .3)
            end
            entry.last_heal_day = now
        end
    end
end

function RimuruOathBook:OnSave()
    self:AdvanceStoredHealing()
    local references = {}
    for id, creature in pairs(self.active) do
        if creature ~= nil and creature:IsValid() then
            local entry = GetEntry(self, id)
            if entry ~= nil then
                entry.welcome_day = creature._rimuru_oath_welcome_day or entry.welcome_day
                entry.record = Snapshot(creature) or entry.record
                entry.last_heal_day = WorldDays()
                local bagrefs = SaveBag(creature, entry, false)
                if bagrefs ~= nil then
                    for _, ref in ipairs(bagrefs) do references[#references + 1] = ref end
                end
            end
        end
    end
    local saved = { roster = self.roster, next_id = self.next_id,
        sacrificed_magic = self.sacrificed_magic }
    if #references > 0 then return saved, references end
    return saved
end

function RimuruOathBook:OnLoad(data, newents)
    self.roster = data ~= nil and type(data.roster) == "table" and data.roster or {}
    self.next_id = data ~= nil and tonumber(data.next_id) or 1
    self.sacrificed_magic = data ~= nil and tonumber(data.sacrificed_magic) or 0
    self.active = {}
    self:AdvanceStoredHealing()
    self.loaded_newents = newents
    self.inst:DoTaskInTime(0, function()
        if self.inst:IsValid() then self:SyncNetState() end
    end)
end

return RimuruOathBook
