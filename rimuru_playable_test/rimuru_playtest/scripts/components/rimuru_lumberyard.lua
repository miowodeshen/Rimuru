local Rules = require "rimuru_lumber_rules"
local L = require "rimuru_locale"

local function Now()
    return TheWorld.state.cycles + (TheWorld.state.time or 0)
end
local function Snapshot(ent)
    local record = ent:GetSaveRecord()
    record.id,record.x,record.y,record.z,record.puid = nil,nil,nil,nil,nil
    return record
end
local Yard = Class(function(self, inst)
    self.inst=inst
    self.owner_id=nil
    self.site_id=nil
    self.display_name=nil
    self.kind="none"
    self.members={}
    self.live={}
    self.boundary={}
    self.resources={}
    self.sleeping=true
    self.last_resource_day=-1
    self.boundary_built=false
    self.resource_records={}
    self.boundary_records={}
    self.limits=nil
    self.templates=nil
    self.production_kind="lumber"
    self.facilities={}
    self.facility_records={}
end)

function Yard:GetDefinition() return require("rimuru_production_defs").Get(self.production_kind) end
function Yard:Supports(prefab) return self:GetDefinition().workers[prefab]==true end
function Yard:GetBatch(member,index)
    local Defs=require "rimuru_production_defs"
    return Defs.Batch(self.production_kind,index or (member.batch or 0)+1,
        Defs.Random(member.seed or member.id or 1,index or (member.batch or 0)+1),TheWorld.state.iswinter)
end
function Yard:TrialBatch(bag,member,index,age)
    local products=self:GetBatch(member,index)
    local templates=self.templates
    if age~=nil and age>0 then
        products=Rules.Copy(products);templates=Rules.Copy(templates)
        local adjusted={}
        for name,count in pairs(products) do
            local holder={items={[1]=Rules.Copy(templates[name])}}
            Rules.AgeBag(holder,age)
            local aged=holder.items[1]
            adjusted[aged.prefab]=(adjusted[aged.prefab] or 0)+count
            templates[aged.prefab]=aged
        end
        products=adjusted
    end
    return Rules.AddBatch(bag,self.limits,templates,products)
end
function Yard:CanWorkWithBag(bag,member)
    if self.production_kind=="mining" then
        return Rules.AddBatch(bag,self.limits,self.templates,{rocks=3,flint=2,nitre=2,goldnugget=2})~=nil
    elseif self.production_kind=="gathering" then
        return Rules.AddBatch(bag,self.limits,self.templates,{cutgrass=1,twigs=1,berries=1})~=nil
    end
    return self:TrialBatch(bag,member)~=nil
end

function Yard:IsOwner(player)
    return player ~= nil and player.userid == self.owner_id
        and player.prefab == "rimuru_playtest"
end
function Yard:GetOwner()
    for _, player in ipairs(AllPlayers) do
        if self:IsOwner(player) and not player:HasTag("playerghost") then return player end
    end
end
function Yard:IsLocked() return next(self.members) ~= nil end
function Yard:MemberCount()
    local count=0
    for _ in pairs(self.members) do count=count+1 end
    return count
end
function Yard:Initialize(owner, kind)
    self.owner_id, self.kind = owner.userid, kind
    TheWorld.components.rimuru_production_registry:Register(self)
    self.layout_seed=Rules.LayoutSeed(self.site_id)
    self:EnsureTemplates()
    self:RestoreBoundary()
    self:Sync()
end
function Yard:EnsureTemplates()
    if self.templates ~= nil then return end
    self.templates, self.limits = {}, {}
    for _, name in ipairs(self:GetDefinition().products) do
        local item = assert(SpawnPrefab(name))
        self.limits[name] = item.components.stackable.maxsize
        self.templates[name] = Snapshot(item)
        item:Remove()
    end
end
function Yard:ProtectBoundary(ent)
    ent.persists=false
    ent._rimuru_production_site=self.inst
    if ent.components.health ~= nil then
        local old = ent.components.health.redirect
        ent.components.health.redirect=function(target,amount,...)
            if self:IsLocked() then return true end
            return old ~= nil and old(target,amount,...) or false
        end
    end
    if ent.components.workable ~= nil then
        local old=ent.components.workable.WorkedBy_Internal
        ent.components.workable.WorkedBy_Internal=function(component,worker,...)
            if self:IsLocked() then return end
            return old(component,worker,...)
        end
    end
    if ent.components.burnable ~= nil then ent:RemoveComponent("burnable") end
    if ent.components.propagator ~= nil then ent:RemoveComponent("propagator") end
end
function Yard:RestoreBoundary()
    -- Preserve old paid-for walls as ordinary independent world structures.
    -- They can now be dismantled even while a member works at the yard.
    for _,record in ipairs(self.boundary_records) do
        local ent=SpawnSaveRecord(record)
        if ent ~= nil then ent.persists=true end
    end
    self.boundary_records={}
    self.kind="none"
    self.boundary_built=true
end
function Yard:SaveLive(id, remove)
    local creature=self.live[id]
    local member=self.members[id]
    if creature == nil or not creature:IsValid() or member == nil then return end
    member.record=Snapshot(creature)
    member.bag_day=Now()
    member.health=creature.components.health.currenthealth
    member.welcome_day=creature._rimuru_oath_welcome_day or member.welcome_day
    local bag=creature._rimuru_oath_satchel
    if bag ~= nil and bag:IsValid() then
        member.bag=bag.components.container:OnSave()
        if remove then
            bag.components.container:DestroyContents()
            bag:Remove()
            creature._rimuru_oath_satchel=nil
        end
    end
    if remove then
        self.live[id]=nil
        member._dialogue_work_state="paused"
        creature:Remove()
    end
end
function Yard:AdvanceHealing()
    local now=Now()
    for _, member in pairs(self.members) do
        if member.recovering then
            Rules.Heal(member,now)
            if member.record.data ~= nil and member.record.data.health ~= nil then
                member.record.data.health.health=member.health
            end
            if member.health >= member.maxhealth then
                member.recovering=false
                member.last=now -- recovery time must never count as production
            end
        end
    end
end
function Yard:Recover(id)
    local member=self.members[id]
    if member == nil or member.recovering then return end
    local worker=self.live[id]
    if worker~=nil and worker:IsValid() then
        require("rimuru_oath_dialogue").Emit(worker,self:GetOwner(),"heal")
    end
    member.recovering=true
    member.heal_day=Now()
    self:SaveLive(id,true)
    if worker~=nil and not worker:IsValid() then
        require("rimuru_oath_dialogue").ReportHealing(worker,self:GetOwner(),member.name)
    end
    member.health=1
    member.record.data.health.health=1
    member.last=Now()
    member.progress=0
    self:Sync()
end
-- Assigned bags belong to the site; worker movement must not change access range.
function Yard:ConfigureBag(bag)
    bag.entity:SetParent(self.inst.entity)
    bag.Transform:SetPosition(0,0,0)
    local container=bag.components.container
    local function CanAccess(doer)
        return doer ~= nil and doer:IsValid() and self.inst:IsValid()
            and self:IsOwner(doer) and not doer:HasTag("playerghost")
            and doer:GetDistanceSqToInst(self.inst)<=36
    end
    local open,update=container.Open,container.OnUpdate
    container.Open=function(component,doer,...)
        if CanAccess(doer) then return open(component,doer,...) end
    end
    container.OnUpdate=function(component,dt)
        if component.opencount==0 then return update(component,dt) end
        for doer in pairs(component.openlist) do
            if not CanAccess(doer) then component:Close(doer) end
        end
    end
end
function Yard:OpenMemberBag(player,id)
    if not self:IsOwner(player) then return false,L("《告。此场地只属于原账号。》") end
    self:AdvanceHealing()
    local member=self.members[id]
    if member==nil then return false,L("《告。场地记录不存在。》") end
    if member.recovering then return false,L("《告。它尚未恢复，请让它好好休息。》") end
    self:SetActive(true)
    if self.live[id]==nil then self:SpawnMember(id) end
    local worker=self.live[id]
    if worker==nil or worker._rimuru_oath_satchel==nil then
        return false,L("《告。背包暂时无法打开，请稍后重试。》")
    end
    local container=worker._rimuru_oath_satchel.components.container
    container:Open(player)
    return container:IsOpenedBy(player),L("《告。请靠近自己的伐木场，并点击场内。》")
end
function Yard:SpawnMember(id)
    local member=self.members[id]
    if self.live[id]~=nil and not self.live[id]:IsValid() then self.live[id]=nil end
    if member == nil or member.recovering or self.live[id] ~= nil then return end
    local x,_,z=self.inst.Transform:GetWorldPosition()
    local record=Rules.Copy(member.record)
    record.x,record.y,record.z=x,0,z-2.6
    local ok,creature=pcall(SpawnSaveRecord,record)
    if not ok or creature == nil then member.failed=true; return end
    local Stats=require "rimuru_oath_stats"
    Stats.NormalizeEntry(member,creature)
    Stats.Apply(creature,member)
    creature.components.health:SetCurrentHealth(member.health)
    local bag=SpawnPrefab("rimuru_oath_satchel")
    if bag == nil then creature:Remove(); member.failed=true; return end
    local restored={}
    local loaded=pcall(function()
        for slot,saved in pairs(member.bag ~= nil and member.bag.items or {}) do
            local item=SpawnSaveRecord(Rules.Copy(saved))
            assert(item ~= nil and item.prefab==saved.prefab,"bag item restore failed")
            restored[#restored+1]=item
            bag.components.container:GiveItem(item,slot,nil,false)
            assert(bag.components.container.slots[slot]==item,"bag item insertion failed")
        end
    end)
    if not loaded then
        for _,item in ipairs(restored) do if item:IsValid() then item:Remove() end end
        bag.components.container:DestroyContents(); bag:Remove(); creature:Remove()
        member.failed=true; return
    end
    self:ConfigureBag(bag)
    creature._rimuru_oath_satchel=bag
    creature.persists=false
    creature._rimuru_oath_site=self.inst
    creature._rimuru_oath_userid=self.owner_id
    creature._rimuru_oath_id=id
    creature._rimuru_oath_owner=self:GetOwner()
    creature._rimuru_oath_welcome_day=member.welcome_day
    creature:AddTag("companion")
    creature:AddTag("rimuru_oath_companion")
    if creature.components.named == nil then creature:AddComponent("named") end
    creature.components.named:SetName(member.name)
    require("rimuru_oath_dialogue").Bind(creature,creature._rimuru_oath_owner)
    if creature.components.follower ~= nil then
        creature.components.follower:SetLeader(nil)
        creature.components.follower:DisableLeashing()
    end
    creature:StopBrain("rimuru_production")
    if creature.components.sleeper~=nil then
        -- Assigned work is controlled by the site clock, not wild nocturnal AI.
        creature.components.sleeper:SetSleepTest(function() return false end)
        creature.components.sleeper:WakeUp()
    end
    creature.components.health:SetMinHealth(1)
    self.live[id]=creature
    member.failed=nil
    if self.production_kind=="hunting" then
        creature:DoPeriodicTask(.125,function() self:WorkMember(id) end)
    end
    if creature.components.workable~=nil and creature.components.workable:GetWorkAction()==ACTIONS.NET then
        creature.components.workable:SetWorkable(false)
    end
    if creature.components.inventoryitem~=nil then creature.components.inventoryitem.canbepickedupalive=false end
    creature:ListenForEvent("onremove",function()
        if self.live[id]~=creature then return end
        local currentbag=creature._rimuru_oath_satchel
        if currentbag~=nil and currentbag:IsValid() then
            member.bag=currentbag.components.container:OnSave();member.bag_day=Now()
            currentbag.components.container:DestroyContents();currentbag:Remove()
        end
        self.live[id]=nil
    end)
    if creature.components.combat~=nil then
        creature.components.combat:SetRetargetFunction(nil)
        creature.components.combat:SetKeepTargetFunction(function(_,target)
            return target:GetDistanceSqToInst(self.inst)<Rules.RADIUS^2
                and (target._rimuru_production_site==self.inst or target==self.defense_target)
        end)
    end
    creature:ListenForEvent("attacked",function(_,data)
        self.defense_target=data ~= nil and data.attacker or nil
        self.defense_until=GetTime()+8
    end)
    creature:ListenForEvent("minhealth",function()
        if self.live[id] ~= creature or member.recovering then return end
        creature.components.health:SetInvincible(true)
        creature.components.locomotor:Stop()
        creature:ClearBufferedAction()
        -- Health.DoDelta finishes its callbacks before the entity is removed.
        creature:DoTaskInTime(0,function() if self.live[id] == creature then self:Recover(id) end end)
    end)
    local label=SpawnPrefab("rimuru_oath_name_fx")
    if label ~= nil then label.entity:SetParent(creature.entity); label:SetOathName(member.name,member.color) end
end
function Yard:SetWorkState(id,member,state)
    if member._dialogue_work_state==state then return end
    local previous=member._dialogue_work_state
    member._dialogue_work_state=state
    local worker=self.live[id]
    local owner=self:GetOwner()
    if worker~=nil and owner~=nil and (state=="working" or state=="full" and previous=="working") then
        require("rimuru_oath_dialogue").Emit(worker,owner,state=="working" and "work" or "full")
    end
end
function Yard:AddMember(entry)
    if self:MemberCount() >= Rules.MAX_WORKERS or self.members[entry.id] ~= nil
        or not self:Supports(entry.prefab) then return false end
    local member=Rules.Copy(entry)
    member.site_id,member.site_shard=nil,nil
    member.health=member.record.data.health.health
    member.last,member.progress,member.batch=Now(),0,0
    member.seed=member.seed or math.random(1,1000000)
    self.members[entry.id]=member
    if not self.sleeping then self:SpawnMember(entry.id); self:FillResources() end
    self:Sync()
    return true
end
function Yard:TakeMember(player,id)
    if not self:IsOwner(player) then return false,L("《告。此场地只属于原账号。》") end
    self:AdvanceHealing()
    local member=self.members[id]
    if member == nil then return false,L("《告。场地记录不存在。》") end
    if member.recovering then return false,L("《告。它尚未恢复，请让它好好休息。》") end
    local book=player.components.rimuru_oathbook
    local entry
    for _, candidate in ipairs(book.roster) do if candidate.id == id then entry=candidate end end
    if entry == nil or entry.site_id ~= self.site_id then return false,L("《告。名册与场地记录不一致。》") end
    self:Settle()
    self:SaveLive(id,true)
    for key,value in pairs(member) do entry[key]=Rules.Copy(value) end
    entry.site_id,entry.site_shard=nil,nil
    entry.last_heal_day=Now()
    entry.command="follow"
    self.members[id]=nil
    self:Sync(); book:SyncNetState()
    return true
end
function Yard:Settle()
    local now=Now()
    self:AdvanceHealing()
    if self.templates == nil then return end
    if TheSim~=nil and self.inst.Transform~=nil then
        local x,_,z=self.inst.Transform:GetWorldPosition()
        self.terrain_blocked=Rules.HasNaturalPond(TheSim,x,z,self.inst)
    end
    for id,member in pairs(self.members) do
        if self.sleeping and member.bag_day~=nil then
            Rules.AgeBag(member.bag,math.max(0,now-member.bag_day)*((TUNING and TUNING.TOTAL_DAY_TIME) or 480))
        end
        member.bag_day=now
        if self.terrain_blocked then
            Rules.Advance(member,now,false,0)
        elseif self.sleeping and not member.recovering and not member.failed then
            local trials={}
            local bag=member.bag or {items={}}
            -- At most nine stacks: bounded work even after thousands of days.
            local interval=(self.production_kind=="lumber" or self.production_kind=="mining") and 10 or 1
            local total=math.max(0,now-(member.last or now))/interval+(member.progress or 0)
            local due=math.floor(total+1e-8)
            for n=1,400 do
                local age=math.max(0,total-n)*interval*((TUNING and TUNING.TOTAL_DAY_TIME) or 480)
                local nextbag=self:TrialBatch(bag,member,(member.batch or 0)+n,age)
                if nextbag == nil then break end
                trials[n]=nextbag; bag=nextbag
            end
            local count=Rules.Advance(member,now,true,#trials,interval)
            if count > 0 then member.bag=trials[count] end
        elseif self.production_kind=="apiary" and not self.sleeping and not member.recovering and self.live[id]~=nil then
            self:ProduceHoney(member,self.live[id]._rimuru_oath_satchel.components.container)
        else
            Rules.Advance(member,now,false,0)
        end
    end
end
function Yard:SetActive(active)
    if active == not self.sleeping then return end
    self:Settle()
    if active then
        self.sleeping=false
        for _, record in ipairs(self.resource_records) do
            local tree=SpawnSaveRecord(record)
            if tree ~= nil then self:BindResource(tree,record); self.resources[#self.resources+1]=tree end
        end
        self.resource_records={}
        for _,record in ipairs(self.facility_records) do
            local ent=SpawnSaveRecord(record)
            if ent~=nil then require("rimuru_production_resources").BindFacility(self,ent);self.facilities[#self.facilities+1]=ent end
        end
        self.facility_records={}
        for id in pairs(self.members) do self:SpawnMember(id) end
        self:FillResources()
    else
        for id in pairs(self.live) do self:SaveLive(id,true) end
        self.resource_records={}
        for _, tree in ipairs(self.resources) do
            if tree:IsValid() then self.resource_records[#self.resource_records+1]=tree:GetSaveRecord(); tree:Remove() end
        end
        self.resources={}
        self.facility_records={}
        for _,ent in ipairs(self.facilities) do
            if ent:IsValid() then self.facility_records[#self.facility_records+1]=ent:GetSaveRecord();ent:Remove() end
        end
        self.facilities={}
        self.sleeping=true
    end
    self:Sync()
end
function Yard:ProduceHoney(member,bag)
    local capacity=0
    local trial=bag:OnSave()
    for n=1,400 do
        local nextbag=self:TrialBatch(trial,member,(member.batch or 0)+n)
        if nextbag==nil then break end
        capacity=capacity+1;trial=nextbag
    end
    local count=Rules.Advance(member,Now(),true,capacity)
    while count>0 do
        local honey=SpawnPrefab("honey")
        local amount=math.min(count,honey.components.stackable.maxsize)
        honey.components.stackable:SetStackSize(amount)
        bag:GiveItem(honey,nil,nil,false);count=count-amount
    end
end
function Yard:BindResource(ent,record)
    if self.production_kind=="lumber" then self:BindTree(ent,record)
    else require("rimuru_production_resources").Bind(self,ent,record) end
end
function Yard:BindTree(tree,record)
    require("rimuru_production_resources").SlowWork(tree,record)
    tree.persists=false
    tree._rimuru_production_site=self.inst
    tree.noleif=true
    -- Keep ordinary chop animation/stump and loot, but suppress treeguard rolls
    -- originating from generated plantation trees (including nearby wild trees).
    local finish=tree.components.workable.onfinish
    tree.components.workable:SetOnFinishCallback(function(inst,worker)
        local old=TUNING.LEIF_MIN_DAY
        TUNING.LEIF_MIN_DAY=math.huge
        local ok,err=pcall(finish,inst,worker)
        TUNING.LEIF_MIN_DAY=old
        if not ok then error(err) end
    end)
    if tree.components.growable ~= nil then tree.components.growable:StopGrowing() end
    tree:ListenForEvent("loot_prefab_spawned",function(_,data)
        local worker=tree.components.workable ~= nil and tree.components.workable.lastworker or nil
        if worker ~= nil and worker._rimuru_oath_site == self.inst and data.loot ~= nil then
            local bag=worker._rimuru_oath_satchel
            if bag ~= nil then bag.components.container:GiveItem(data.loot,nil,nil,false) end
        end
    end)
end
function Yard:FillResources()
    if TheSim~=nil then
        local x,_,z=self.inst.Transform:GetWorldPosition()
        self.terrain_blocked=Rules.HasNaturalPond(TheSim,x,z,self.inst)
        if self.terrain_blocked then return end
    end
    if self.production_kind~="lumber" then return require("rimuru_production_resources").Fill(self,Now()) end
    local day=math.floor(Now())
    if self.sleeping or self:MemberCount() == 0 or self.last_resource_day == day then return end
    local live={}
    for _, tree in ipairs(self.resources) do
        if tree:IsValid() and not tree:HasTag("stump") then live[#live+1]=tree
        elseif tree:IsValid() then tree:Remove() end
    end
    self.resources=live
    local target=math.min(20,self:MemberCount()*4)
    local x,_,z=self.inst.Transform:GetWorldPosition()
    for _,point in ipairs(Rules.Plots(self.layout_seed)) do
        if #self.resources>=target then break end
        local occupied=false
        for _,tree in ipairs(self.resources) do
            local tx,_,tz=tree.Transform:GetWorldPosition()
            if (tx-x-point[1])^2+(tz-z-point[2])^2<1 then occupied=true; break end
        end
        if not occupied and TheSim ~= nil then
            for _,ent in ipairs(TheSim:FindEntities(x+point[1],0,z+point[2],.7,nil,{"INLIMBO","FX","player"})) do
                if ent:HasTag("structure") or ent:HasTag("CHOP_workable")
                    or ent:HasTag("MINE_workable") or ent:HasTag("pickable") then occupied=true; break end
            end
        end
        if not occupied then
            local tree=SpawnPrefab("evergreen")
            if tree ~= nil then
                tree.Transform:SetPosition(x+point[1],0,z+point[2])
                tree.components.growable:SetStage(3)
                self:BindTree(tree)
                self.resources[#self.resources+1]=tree
            end
        end
    end
    self.last_resource_day=day
end
function Yard:Flush(player)
    local vault=player ~= nil and player.components.rimuru_oath_vault or nil
    if vault == nil then return end
    for _, creature in pairs(self.live) do
        local container=creature._rimuru_oath_satchel.components.container
        for slot=1,9 do
            local item=container.slots[slot]
            if item ~= nil then vault:StoreItem(item) end
        end
    end
end
function Yard:WorkMember(id)
    local member=self.members[id]
    if member==nil or self.sleeping or self.terrain_blocked then
        if member~=nil then self:SetWorkState(id,member,"paused") end
        local worker=self.live[id]
        if worker~=nil and worker:IsValid() then require("rimuru_production_resources").Stop(worker) end
        return
    end
    local owner=self:GetOwner()
        local worker=self.live[id]
        if worker ~= nil and worker:IsValid() and not member.recovering
            and not worker:IsAsleep() then
            worker._rimuru_oath_owner=owner
            local bag=worker._rimuru_oath_satchel.components.container
            local saved=bag:OnSave()
            if not self:CanWorkWithBag(saved,member) then
                self:SetWorkState(id,member,"full")
                require("rimuru_production_resources").Stop(worker)
                if owner ~= nil then self:Flush(owner) end
            else
                self:SetWorkState(id,member,"working")
                local combat=worker.components.combat
                local threat=self.defense_until ~= nil and GetTime()<self.defense_until
                    and self.defense_target or owner ~= nil and owner.components.combat.target or nil
                if threat ~= nil and threat:IsValid() and threat:GetDistanceSqToInst(self.inst)<Rules.RADIUS^2
                    and threat.components.combat ~= nil
                    and (threat==self.defense_target or owner ~= nil and threat.components.combat.target==owner)
                    and threat._rimuru_oath_userid~=self.owner_id and threat.userid~=self.owner_id then
                    if self.production_kind=="hunting" then
                        require("rimuru_production_resources").Chase(self,worker,threat)
                    else
                        combat:SetTarget(threat)
                        if worker:IsNear(threat,combat:GetAttackRange()) then combat:TryAttack(threat)
                        else worker.components.locomotor:GoToEntity(threat) end
                    end
                elseif self.production_kind~="lumber" then
                    require("rimuru_production_resources").Work(self,worker)
                elseif worker.sg ~= nil and not worker.sg:HasStateTag("busy")
                    and worker:GetBufferedAction() == nil then
                    if combat ~= nil then combat:SetTarget(nil) end
                    local target=require("rimuru_production_resources").SelectTarget(self,worker)
                    if target ~= nil then worker.components.locomotor:PushAction(BufferedAction(worker,target,ACTIONS.CHOP),true) end
                end
            end
            if self.production_kind=="apiary" then
                self:ProduceHoney(member,bag)
            end
        end
end
function Yard:Update()
    self:AdvanceHealing()
    self:FillResources()
    for id in pairs(self.members) do
        self:SpawnMember(id)
        local worker=self.live[id]
        local owner=self:GetOwner()
        if worker~=nil and worker:IsValid() and owner~=nil then
            worker._rimuru_oath_owner=owner
            require("rimuru_oath_dialogue").UpdateGreeting(worker,owner)
        end
        if self.production_kind~="hunting" then self:WorkMember(id) end
    end
end
function Yard:Sync()
    if self.inst._lumber_status ~= nil then
        self.inst._lumber_status:set(require("rimuru_site_management").Name(self).." "..
            tostring(self:MemberCount()).."/5 "..L(self.sleeping and "休眠结算" or "现场工作"))
    end
end
function Yard:OnSave()
    self:Settle()
    for id in pairs(self.live) do self:SaveLive(id,false) end
    local boundary={}
    for _, wall in ipairs(self.boundary) do if wall:IsValid() then boundary[#boundary+1]=wall:GetSaveRecord() end end
    local resources=Rules.Copy(self.resource_records)
    if not self.sleeping then
        resources={}
        for _, tree in ipairs(self.resources) do if tree:IsValid() then resources[#resources+1]=tree:GetSaveRecord() end end
    end
    local facilities=Rules.Copy(self.facility_records)
    if not self.sleeping then
        facilities={}
        for _,ent in ipairs(self.facilities) do if ent:IsValid() then facilities[#facilities+1]=ent:GetSaveRecord() end end
    end
    local members=Rules.Copy(self.members)
    for _,member in pairs(members) do member._dialogue_work_state=nil end
    return {schema=8,display_name=self.display_name,layout_seed=self.layout_seed,site_id=self.site_id,owner_id=self.owner_id,kind=self.kind,production_kind=self.production_kind,
        members=members,last_resource_day=self.last_resource_day,
        boundary_built=self.boundary_built,boundary=boundary,resources=resources,
        sleeping=self.sleeping,facilities=facilities}
end
function Yard:OnLoad(data)
    if data == nil then return end
    self.site_id,self.owner_id,self.kind=data.site_id,data.owner_id,data.kind or "fence"
    local name=type(data.display_name)=="string" and require("rimuru_site_management").CleanName(data.display_name) or nil
    self.display_name=name~=nil and name~="" and name or nil
    self.production_kind=data.production_kind or self.production_kind or "lumber"
    self.layout_seed=data.layout_seed or Rules.LayoutSeed(self.site_id)
    self.members=Rules.Copy(data.members or {})
    self.last_resource_day=data.last_resource_day or -1
    self.boundary_built=data.boundary_built == true
    self.boundary_records=data.boundary or {}
    self.resource_records=data.resources or {}
    self.facility_records=data.facilities or {}
    if self.production_kind=="hunting" then
        local prey={};for _,record in ipairs(self.resource_records) do
            if record.prefab~="frog" then prey[#prey+1]=record end
        end
        self.resource_records=prey
        local facilities={};for _,record in ipairs(self.facility_records) do
            if record.prefab~="pond" then facilities[#facilities+1]=record end
        end
        self.facility_records=facilities
    end
    if (data.schema or 1)<6 then
        self.facility_records={} -- regenerate only site-owned scenery in the smaller field
        self.last_resource_day=-1
        local x,_,z=self.inst.Transform:GetWorldPosition()
        local plots=Rules.Plots(self.layout_seed)
        for index,record in ipairs(self.resource_records) do
            local point=plots[index]
            if point ~= nil then record.x,record.y,record.z=x+point[1],0,z+point[2] end
        end
    end
    -- A save in active mode must not earn dormant output during its reload.
    self.sleeping=data.sleeping ~= false
    self.inst:DoTaskInTime(0,function()
        TheWorld.components.rimuru_production_registry:Register(self)
        self:EnsureTemplates(); self:RestoreBoundary()
        if not self.sleeping then
            self.sleeping=true
            for _, member in pairs(self.members) do member.last=Now() end
        end
        self:Sync()
    end)
end
function Yard:OnRemoveFromEntity()
    local registry=TheWorld.components.rimuru_production_registry
    if registry ~= nil then registry.sites[self.site_id]=nil end
    for id in pairs(self.live) do self:SaveLive(id,true) end
    for _, ent in ipairs(self.boundary) do if ent:IsValid() then ent:Remove() end end
    for _, ent in ipairs(self.resources) do if ent:IsValid() then ent:Remove() end end
    for _,ent in ipairs(self.facilities) do if ent:IsValid() then ent:Remove() end end
end
return Yard
