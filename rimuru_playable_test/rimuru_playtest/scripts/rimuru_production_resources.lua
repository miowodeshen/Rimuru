local Rules=require "rimuru_lumber_rules"
local M={}
function M.SlowWork(ent,record)
    local workable=ent.components.workable
    if workable==nil then return end
    local scaled=ent._rimuru_work_scale or (record~=nil and record.data~=nil and record.data.rimuru_work_scale)
    local remaining=record~=nil and record.data~=nil and record.data.rimuru_work_left
    -- Bind runs after SpawnSaveRecord, including growable stage callbacks.
    if type(remaining)=="number" then workable:SetWorkLeft(remaining)
    elseif scaled~=10 then workable:SetWorkLeft(workable.workleft*10) end
    ent._rimuru_work_scale=10
    if not ent._rimuru_work_save_installed then
        ent._rimuru_work_save_installed=true
        local save=ent.OnSave
        ent.OnSave=function(inst,data,...)
            data.rimuru_work_scale=10
            data.rimuru_work_left=inst.components.workable.workleft
            if save~=nil then return save(inst,data,...) end
        end
    end
end
local function OwnWorker(site,worker)
    return worker~=nil and worker._rimuru_oath_site==site.inst
end
local function Collect(site,worker,loot)
    if OwnWorker(site,worker) and loot~=nil and loot:IsValid() then
        local bag=worker._rimuru_oath_satchel
        if bag~=nil and bag:IsValid() then
            if loot.components.inventoryitem~=nil then loot.components.inventoryitem:RemoveFromOwner(true) end
            bag.components.container:GiveItem(loot,nil,nil,false)
        end
    end
end
function M.Bind(site,ent,record)
    ent.persists=false;ent._rimuru_production_site=site.inst
    if site.production_kind=="mining" then M.SlowWork(ent,record) end
    if ent.components.pickable~=nil then
        local p=ent.components.pickable
        ent._noperd=true
        p:Pause() -- daily site quota, never native regrowth plus quota
        local spawn=p.SpawnProductLoot
        p.SpawnProductLoot=function(component,picker)
            local loot=spawn(component,picker)
            if type(loot)=="table" and loot.IsValid==nil then
                for _,item in ipairs(loot) do Collect(site,picker,item) end
            else Collect(site,picker,loot) end
            return loot
        end
    end
    if ent.components.workable~=nil then
        local worked=ent.components.workable.WorkedBy_Internal
        ent.components.workable.WorkedBy_Internal=function(component,worker,...)
            ent._production_lastworker=worker
            return worked(component,worker,...)
        end
    end
    if ent.components.combat~=nil then
        if site.production_kind=="hunting" and ent.components.locomotor~=nil then
            ent.components.locomotor:SetExternalSpeedMultiplier(ent,"rimuru_production_prey",.5)
        end
        ent:ListenForEvent("attacked",function(_,data) ent._production_lastworker=data~=nil and data.attacker or nil end)
        -- Controlled ordinary prey. Never inherit beard-rabbit/event drops.
        local loot=ent.prefab=="rabbit" and {"smallmeat"} or ent.prefab=="frog" and {"froglegs"} or {"drumstick","drumstick"}
        local dropper=ent.components.lootdropper
        if dropper~=nil then
            local drop=dropper.DropLoot
            dropper.DropLoot=function(component,...)
                component:SetLoot(loot);component.chanceloottable=nil;component.chanceloot=nil
                component.randomloot=nil;component.numrandomloot=0
                return drop(component,...)
            end
        end
    end
    ent:ListenForEvent("loot_prefab_spawned",function(_,data)
        local attacker=ent.components.combat~=nil and ent.components.combat.lastattacker or ent._production_lastworker
        Collect(site,attacker,data~=nil and data.loot or nil)
    end)
end
function M.IsReady(site,ent)
    if not ent:IsValid() or ent:HasTag("INLIMBO") then return false end
    if site.production_kind=="mining" then return ent.components.workable~=nil and ent.components.workable.workleft>0 end
    if site.production_kind=="lumber" then return not ent:HasTag("stump") and ent.components.workable~=nil and ent.components.workable.workleft>0 end
    if site.production_kind=="gathering" then return ent.components.pickable~=nil and ent.components.pickable:CanBePicked() end
    if site.production_kind=="hunting" then return ent.prefab~="frog" and ent.components.health~=nil and not ent.components.health:IsDead() end
    return false
end
local function Occupied(site,x,z)
    for _,ent in ipairs(TheSim:FindEntities(x,0,z,.9,nil,{"INLIMBO","FX","player"})) do
        if ent._rimuru_production_site~=site.inst and (ent:HasTag("structure") or ent:HasTag("CHOP_workable")
            or ent:HasTag("MINE_workable") or ent:HasTag("pickable")) then return true end
    end
    return false
end
local function DisableFacilities(ent)
    ent._noperd=true
    if ent.components.spawner~=nil then
        local s=ent.components.spawner;s:CancelSpawning();s:SetQueueSpawning(false)
        s.SpawnWithDelay=function() end;s.SetQueueSpawning=function() end
    end
    if ent.components.childspawner~=nil then
        local s=ent.components.childspawner;s:StopSpawning();s:StopRegen();s.childreninside=0
        s.StartSpawning=function() end;s.StartRegen=function() end
    end
    if ent.components.fishable~=nil then
        ent.components.fishable:Freeze()
        ent.components.fishable.Unfreeze=function() end
    end
    if ent.components.pickable~=nil then ent.components.pickable:MakeEmpty();ent.components.pickable:Pause() end
end
function M.BindFacility(site,ent)
    ent.persists=false;ent._rimuru_production_site=site.inst
    DisableFacilities(ent)
    if ent.prefab=="flower" then ent:RemoveTag("flower") end
end
function M.EnsureFacilities(site)
    local kind=site.production_kind
    if kind~="hunting" and kind~="apiary" then return end
    local x,_,z=site.inst.Transform:GetWorldPosition()
    local layout=kind=="hunting" and Rules.FacilityLayout(site.layout_seed) or {}
    if kind=="apiary" then
        for i,p in ipairs(Rules.Scatter(site.layout_seed,5,3.5)) do
            layout[i]={prefab=i==3 and "rimuru_production_hive" or "flower",x=p[1],z=p[2]}
        end
    end
    for _,point in ipairs(layout) do
        local prefab=point.prefab
        local px,pz=x+point.x,z+point.z
        local exists=false
        for _,ent in ipairs(site.facilities) do
            if ent:IsValid() then
                local ex,_,ez=ent.Transform:GetWorldPosition()
                if (ex-px)^2+(ez-pz)^2<.25 then exists=true;break end
            end
        end
        if not exists and not Occupied(site,px,pz) then
            local ent=SpawnPrefab(prefab)
            if ent~=nil then ent.Transform:SetPosition(px,0,pz);M.BindFacility(site,ent);site.facilities[#site.facilities+1]=ent end
        end
    end
end
function M.Fill(site,now)
    if site.sleeping or site:MemberCount()==0 then return end
    M.EnsureFacilities(site)
    local day=math.floor(now)
    if site.last_resource_day==day then return end
    local kept={}
    for _,ent in ipairs(site.resources) do
        if M.IsReady(site,ent) then kept[#kept+1]=ent
        elseif ent:IsValid() then ent:Remove() end
    end
    site.resources=kept
    if site.production_kind=="apiary" then site.last_resource_day=day;return end
    local x,_,z=site.inst.Transform:GetWorldPosition()
    local hunting=site.production_kind=="hunting"
    local plots=hunting and Rules.Scatter((site.layout_seed or 17)+104729,100,1.5) or Rules.Plots(site.layout_seed)
    local per=site.production_kind=="hunting" and 2 or site.production_kind=="mining" and 4 or 2
    local target=math.min(per*5,site:MemberCount()*per)
    -- Per-day spawned quota persists, including consumed resources and reloads.
    site.resource_spawned=0;site.last_resource_day=day
    local counts={rabbit=0,perd=0}
    for _,ent in ipairs(site.resources) do
        if counts[ent.prefab]~=nil then counts[ent.prefab]=counts[ent.prefab]+1 end
    end
    for i=1,#plots do
        if #site.resources>=target or site.resource_spawned>=target then break end
        local point=plots[i]
        local px,pz=x+point[1],z+point[2]
        local occupied=Occupied(site,px,pz)
        for _,ent in ipairs(site.facilities) do
            if ent:IsValid() then
                local ex,_,ez=ent.Transform:GetWorldPosition()
                if (ex-px)^2+(ez-pz)^2<(ent.prefab=="pond" and 3 or 1.5)^2 then occupied=true;break end
            end
        end
        for _,ent in ipairs(site.resources) do
            local ex,_,ez=ent.Transform:GetWorldPosition()
            if (ex-px)^2+(ez-pz)^2<1 then occupied=true;break end
        end
        local kind=site.production_kind
        local rotation=(day*math.max(1,target)+i-1)%10+1
        local prefab=kind=="mining" and (i%2==1 and "rock1" or "rock2")
            or kind=="gathering" and (rotation<=4 and "grass" or rotation<=8 and "sapling" or "berrybush")
            or "rabbit"
        if hunting then
            for _,species in ipairs({"rabbit","perd"}) do
                if counts[species]<site:MemberCount() then
                    prefab=species;break
                end
            end
        end
        if not occupied then
            local ent=SpawnPrefab(prefab)
            if ent~=nil then
                ent.Transform:SetPosition(px,0,pz);M.Bind(site,ent)
                if ent.components.pickable~=nil then ent.components.pickable:Regen();ent.components.pickable:Pause() end
                site.resources[#site.resources+1]=ent;site.resource_spawned=site.resource_spawned+1
                if hunting then counts[prefab]=counts[prefab]+1 end
            end
        end
    end
end
function M.Stop(worker)
    worker._rimuru_work_target=nil
    worker.components.combat:SetTarget(nil)
    worker:ClearBufferedAction()
    worker.components.locomotor:Stop()
end
function M.SelectTarget(site,worker)
    local avoid=worker._rimuru_hunt_avoid or {}
    local now=GetTime~=nil and GetTime() or 0
    for ent,untiltime in pairs(avoid) do if not ent:IsValid() or untiltime<=now then avoid[ent]=nil end end
    local current=worker._rimuru_work_target
    if current~=nil and avoid[current]==nil and M.IsReady(site,current) and current:GetDistanceSqToInst(site.inst)<=Rules.RADIUS^2 then return current end
    local selected,best
    for _,ent in ipairs(site.resources) do
        if avoid[ent]==nil and M.IsReady(site,ent) and ent:GetDistanceSqToInst(site.inst)<=Rules.RADIUS^2 then
            local claimed=false
            for _,other in pairs(site.live or {}) do
                if other~=worker and other:IsValid() and other._rimuru_work_target==ent then claimed=true;break end
            end
            local score=worker:GetDistanceSqToInst(ent)+(claimed and 1000000 or 0)
            if best==nil or score<best then selected,best=ent,score end
        end
    end
    worker._rimuru_work_target=selected
    return selected
end
function M.BindHunter(worker)
    local combat=worker.components.combat
    if combat.CanAttack~=nil and not worker._rimuru_hunt_close_bite then
        worker._rimuru_hunt_close_bite=true
        local canattack=combat.CanAttack
        combat.CanAttack=function(component,target,...)
            target=target or component.target
            if target~=nil and target._rimuru_production_site~=nil
                and target._rimuru_production_site==worker._rimuru_oath_site then
                -- Native bite hits after 16 frames. Start close enough for prey
                -- to remain in native hit range during that wind-up.
                local reach=worker:GetPhysicsRadius(0)+target:GetPhysicsRadius(0)+.35
                if worker:GetDistanceSqToInst(target)>reach*reach then return false end
            end
            return canattack(component,target,...)
        end
    end
end
function M.Chase(site,worker,target)
    M.BindHunter(worker)
    local combat=worker.components.combat
    local node=worker._rimuru_hunt_chase
    if node==nil then
        require "behaviours/chaseandattack"
        node=ChaseAndAttack(worker,8,Rules.RADIUS*2)
        worker._rimuru_hunt_chase=node
        worker:ListenForEvent("onremove",function() node:OnStop() end)
    end
    if combat.target~=target or node.status~=RUNNING then node:Reset() end
    combat:SetTarget(target)
    node:Visit()
    if node.status==FAILED then
        worker._rimuru_hunt_avoid=worker._rimuru_hunt_avoid or {}
        worker._rimuru_hunt_avoid[target]=GetTime()+8
    end
    if node.status==FAILED or node.status==SUCCESS then worker._rimuru_work_target=nil end
end
function M.Work(site,worker)
    local x,_,z=site.inst.Transform:GetWorldPosition()
    if worker:GetDistanceSqToInst(site.inst)>Rules.RADIUS^2 then
        worker.components.combat:SetTarget(nil);worker:ClearBufferedAction()
        worker.components.locomotor:GoToPoint(Vector3(x,0,z));return
    end
    if site.production_kind=="apiary" then
        if worker.sg~=nil and not worker.sg:HasStateTag("busy") and math.random()<.15 then
            local offset=TheWorld.state.isnight and 2 or 12
            worker.components.locomotor:GoToPoint(Vector3(x+(math.random()-.5)*offset,0,z+(math.random()-.5)*offset))
        end
        return
    end
    if site.production_kind=="hunting" then
        for _,prey in ipairs(site.resources) do
            if M.IsReady(site,prey) and prey:GetDistanceSqToInst(site.inst)>Rules.RADIUS^2 then
                local p=Rules.Plots(site.layout_seed)[1];prey.Transform:SetPosition(x+p[1],0,z+p[2])
            end
        end
        local target=M.SelectTarget(site,worker)
        if target~=nil then M.Chase(site,worker,target) else M.Stop(worker) end
    elseif worker.sg~=nil and not worker.sg:HasStateTag("busy") and worker:GetBufferedAction()==nil then
        local ent=M.SelectTarget(site,worker)
        if ent~=nil then
            worker.components.combat:SetTarget(nil)
            worker.components.locomotor:PushAction(BufferedAction(worker,ent,ACTIONS[site:GetDefinition().action]),true)
        end
    end
end
return M
