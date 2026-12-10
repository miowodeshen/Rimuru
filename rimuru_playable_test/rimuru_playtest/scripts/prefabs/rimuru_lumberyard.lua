local Rules = require "rimuru_lumber_rules"
local SkillState = require "rimuru_skill_state"
local L = require "rimuru_locale"
require "prefabutil"
local assets={Asset("ANIM","anim/rimuru_lumber_floor.zip"),Asset("ANIM","anim/sign_home.zip"),
    Asset("ATLAS","images/inventoryimages/rimuru_lumberyard.xml"),
    Asset("IMAGE","images/inventoryimages/rimuru_lumberyard.tex")}
local dependencies={"rimuru_lumber_floor","evergreen",
    "rimuru_oath_satchel","rimuru_oath_name_fx","log","pinecone"}

local function CanPlace(pt)
    local registry=TheWorld.components.rimuru_production_registry
    return Rules.CanPlace(TheWorld,TheSim,pt.x,pt.z,registry)
end
local function CanDeploy(inst,point)
    return CanPlace(Vector3(math.floor(point.x)+.5,0,math.floor(point.z)+.5))
end
local function FloorAppearance(inst)
    local sx,sy=Rules.FloorScale()
    inst.AnimState:SetScale(sx,sy,1)
    inst.AnimState:SetLayer(LAYER_BACKGROUND)
    inst.AnimState:SetSortOrder(-2)
    inst.AnimState:SetMultColour(1,1,1,.65)
end
local function floor_fn()
    local inst=CreateEntity()
    inst.entity:AddTransform(); inst.entity:AddAnimState(); inst.entity:AddNetwork()
    inst.AnimState:SetBank("rimuru_lumber_floor"); inst.AnimState:SetBuild("rimuru_lumber_floor")
    inst.AnimState:PlayAnimation("idle",true)
    inst.AnimState:SetOrientation(ANIM_ORIENTATION.OnGround)
    FloorAppearance(inst)
    inst:AddTag("NOCLICK"); inst:AddTag("NOBLOCK")
    inst.entity:SetPristine(); inst.persists=false
    return inst
end
local function yard_fn()
    local inst=CreateEntity()
    inst.entity:AddTransform(); inst.entity:AddAnimState(); inst.entity:AddSoundEmitter(); inst.entity:AddNetwork()
    inst.entity:SetCanSleep(false) -- lightweight controller, never forces workers awake
    inst.AnimState:SetBank("sign_home"); inst.AnimState:SetBuild("sign_home"); inst.AnimState:PlayAnimation("idle")
    inst._lumber_status=net_string(inst.GUID,"rimuru.lumber_status","rimuru_lumber_dirty")
    inst:AddTag("structure"); inst:AddTag("rimuru_lumberyard")
    inst.entity:SetPristine()
    if not TheWorld.ismastersim then return inst end
    inst:AddComponent("rimuru_lumberyard")
    inst:AddComponent("inspectable")
    inst.components.inspectable.descriptionfn=function() return L("伐木场").." "..inst._lumber_status:value() end
    inst:AddComponent("lootdropper")
    inst.components.lootdropper:SetLoot({"boards","boards","rope","log","log","log","log","log","log"})
    inst:AddComponent("workable")
    inst.components.workable:SetWorkAction(ACTIONS.HAMMER)
    inst.components.workable:SetWorkLeft(4)
    local original=inst.components.workable.WorkedBy_Internal
    inst.components.workable.WorkedBy_Internal=function(component,worker,...)
        if inst.components.rimuru_lumberyard:IsLocked() then
            if worker ~= nil and worker.components.talker ~= nil then worker.components.talker:Say(L("《告。请先收回所有入驻魔物。》")) end
            return
        end
        return original(component,worker,...)
    end
    inst.components.workable:SetOnFinishCallback(function(_,worker)
        for _, wall in ipairs(inst.components.rimuru_lumberyard.boundary) do
            if wall:IsValid() and wall.components.workable ~= nil then wall.components.workable:Destroy(worker) end
        end
        inst.components.lootdropper:DropLoot(); inst:Remove()
    end)
    inst:DoTaskInTime(0,function()
        local floor=SpawnPrefab(inst._rimuru_floor_prefab or "rimuru_lumber_floor")
        if floor ~= nil then floor.entity:SetParent(inst.entity); inst._lumber_floor=floor end
    end)
    return inst
end
local function Kit(kind)
    return function()
        local inst=CreateEntity()
        inst.entity:AddTransform(); inst.entity:AddAnimState(); inst.entity:AddNetwork()
        MakeInventoryPhysics(inst)
        inst.AnimState:SetBank("rimuru_lumber_floor"); inst.AnimState:SetBuild("rimuru_lumber_floor")
        inst.AnimState:PlayAnimation("idle"); inst.AnimState:SetScale(.2,.2,.2)
        inst._custom_candeploy_fn=CanDeploy
        inst.entity:SetPristine()
        if not TheWorld.ismastersim then return inst end
        inst:AddComponent("inspectable"); inst:AddComponent("inventoryitem")
        inst.components.inventoryitem.atlasname="images/inventoryimages/rimuru_lumberyard.xml"
        inst.components.inventoryitem.imagename="rimuru_lumberyard"
        inst:AddComponent("deployable")
        inst.components.deployable:SetDeployMode(DEPLOYMODE.CUSTOM)
        inst.components.deployable.ondeploy=function(item,point,player)
            local pt=Vector3(math.floor(point.x)+.5,0,math.floor(point.z)+.5)
            if player == nil or player.prefab ~= "rimuru_playtest" or player.userid == nil
                or not SkillState.Has(player,"rimuru_skill_oath_1") or not CanPlace(pt) then
                if player ~= nil and player.components.talker ~= nil then
                    player.components.talker:Say(TheWorld:HasTag("cave")
                        and L("《告。生产设施只能建在地表，无法在洞穴中建造。》")
                        or L("《告。需要空旷陆地，且不能与其他场地重叠。》"))
                end
                return
            end
            local yard=SpawnPrefab("rimuru_lumberyard")
            if yard == nil then return end
            yard.Transform:SetPosition(pt:Get())
            yard.components.rimuru_lumberyard:Initialize(player,"none")
            -- Previously crafted kits already paid for a boundary. Return its
            -- ingredients instead of building it or silently consuming the cost.
            for name,count in pairs(kind ~= nil and Rules.LegacyRefund(AllRecipes,kind) or {}) do
                local extra=SpawnPrefab(name)
                if extra ~= nil then
                    extra.components.stackable:SetStackSize(count)
                    player.components.inventory:GiveItem(extra,nil,pt)
                end
            end
            item:Remove()
        end
        return inst
    end
end
return Prefab("rimuru_lumberyard",yard_fn,assets,dependencies),
    Prefab("rimuru_lumber_floor",floor_fn,assets),
    Prefab("rimuru_lumber_kit",Kit(),assets,dependencies),
    Prefab("rimuru_lumber_kit_stone",Kit("stone"),assets,dependencies),
    Prefab("rimuru_lumber_kit_wood",Kit("wood"),assets,dependencies),
    Prefab("rimuru_lumber_kit_fence",Kit("fence"),assets,dependencies),
    MakePlacer("rimuru_lumber_kit_placer","rimuru_lumber_floor","rimuru_lumber_floor","idle",true,nil,true,1,nil,nil,FloorAppearance),
    MakePlacer("rimuru_lumber_kit_stone_placer","rimuru_lumber_floor","rimuru_lumber_floor","idle",true,nil,true,1,nil,nil,FloorAppearance),
    MakePlacer("rimuru_lumber_kit_wood_placer","rimuru_lumber_floor","rimuru_lumber_floor","idle",true,nil,true,1,nil,nil,FloorAppearance),
    MakePlacer("rimuru_lumber_kit_fence_placer","rimuru_lumber_floor","rimuru_lumber_floor","idle",true,nil,true,1,nil,nil,FloorAppearance)
