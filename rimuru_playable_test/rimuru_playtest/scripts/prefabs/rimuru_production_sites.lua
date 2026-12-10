local Defs=require "rimuru_production_defs"
local Rules=require "rimuru_lumber_rules"
local Skill=require "rimuru_skill_state"
local L=require "rimuru_locale"
require "prefabutil"
local floorbuilds={mining="rimuru_mining_floor",apiary="rimuru_apiary_floor",hunting="rimuru_hunting_floor"}
local assets={Asset("ANIM","anim/rimuru_lumber_floor.zip"),Asset("ANIM","anim/sign_home.zip"),Asset("ANIM","anim/beehive.zip"),
    Asset("ANIM","anim/rimuru_mining_floor.zip"),Asset("ANIM","anim/rimuru_apiary_floor.zip"),Asset("ANIM","anim/rimuru_hunting_floor.zip")}
local dependencies={"rimuru_lumberyard","rimuru_lumber_floor","rimuru_mining_floor","rimuru_apiary_floor","rimuru_hunting_floor","rock1","rock2","grass","sapling","berrybush",
    "rabbithole","rabbit","perd","flower","honey","rimuru_oath_satchel","rimuru_oath_name_fx"}
local function Place(point)
    return Rules.CanPlace(TheWorld,TheSim,point.x,point.z,TheWorld.components.rimuru_production_registry)
end
local function TintFloor(inst,definition,kind)
    local sx,sy=Rules.FloorScale()
    inst.AnimState:SetScale(sx,sy,1);inst.AnimState:SetLayer(LAYER_BACKGROUND);inst.AnimState:SetSortOrder(-2)
    if floorbuilds[kind]~=nil then
        inst.AnimState:SetMultColour(1,1,1,.85)
    else
        inst.AnimState:SetMultColour(definition.colour[1],definition.colour[2],definition.colour[3],.65)
    end
end
local function Floor(kind)
    return function()
        local inst=CreateEntity()
        inst.entity:AddTransform();inst.entity:AddAnimState();inst.entity:AddNetwork()
        inst.AnimState:SetBank(floorbuilds[kind]);inst.AnimState:SetBuild(floorbuilds[kind])
        inst.AnimState:PlayAnimation("idle",true)
        inst.AnimState:SetOrientation(ANIM_ORIENTATION.OnGround)
        TintFloor(inst,Defs.Get(kind),kind)
        inst:AddTag("NOCLICK");inst:AddTag("NOBLOCK")
        inst.entity:SetPristine();inst.persists=false
        return inst
    end
end
local function Site(kind)
    return function()
        local inst=Prefabs.rimuru_lumberyard.fn()
        inst._rimuru_floor_prefab=floorbuilds[kind] or "rimuru_lumber_floor"
        if not TheWorld.ismastersim then return inst end
        local definition=Defs.Get(kind)
        inst.components.rimuru_lumberyard.production_kind=kind
        inst.components.inspectable.descriptionfn=function()
            return L(definition.title).." "..inst._lumber_status:value()
        end
        inst.components.lootdropper:SetLoot({"boards","boards","rope"})
        inst:DoTaskInTime(0,function()
            if inst._lumber_floor~=nil then TintFloor(inst._lumber_floor,definition,kind) end
        end)
        return inst
    end
end
local function Kit(kind)
    return function()
        local definition=Defs.Get(kind)
        local inst=CreateEntity()
        inst.entity:AddTransform();inst.entity:AddAnimState();inst.entity:AddNetwork()
        MakeInventoryPhysics(inst)
        inst.AnimState:SetBank("sign_home");inst.AnimState:SetBuild("sign_home");inst.AnimState:PlayAnimation("idle")
        inst.AnimState:SetScale(.5,.5,.5)
        inst._custom_candeploy_fn=function(_,point)
            return Place(Vector3(math.floor(point.x)+.5,0,math.floor(point.z)+.5))
        end
        inst.entity:SetPristine()
        if not TheWorld.ismastersim then return inst end
        inst:AddComponent("inspectable");inst:AddComponent("inventoryitem")
        inst.components.inventoryitem.atlasname=GetInventoryItemAtlas(definition.icon)
        inst.components.inventoryitem.imagename=definition.icon:gsub("%.tex$","")
        inst:AddComponent("deployable");inst.components.deployable:SetDeployMode(DEPLOYMODE.CUSTOM)
        inst.components.deployable.ondeploy=function(item,point,player)
            local pt=Vector3(math.floor(point.x)+.5,0,math.floor(point.z)+.5)
            if player==nil or player.userid==nil or player.prefab~="rimuru_playtest" or player:HasTag("playerghost")
                or not Skill.Has(player,"rimuru_skill_oath_1") or not Place(pt) then
                if player~=nil and player.components.talker~=nil then
                    player.components.talker:Say(TheWorld:HasTag("cave")
                        and L("《告。生产设施只能建在地表，无法在洞穴中建造。》")
                        or L("《告。需要空旷陆地，且不能与其他场地重叠。》"))
                end
                return
            end
            local site=SpawnPrefab("rimuru_"..kind.."_site")
            if site==nil then return end
            site.Transform:SetPosition(pt:Get());site.components.rimuru_lumberyard:Initialize(player,"none")
            item:Remove()
        end
        return inst
    end
end
local function Hive()
    local inst=CreateEntity()
    inst.entity:AddTransform();inst.entity:AddAnimState();inst.entity:AddNetwork()
    inst.AnimState:SetBank("beehive");inst.AnimState:SetBuild("beehive");inst.AnimState:PlayAnimation("cocoon_small",true)
    inst:AddTag("NOCLICK");inst:AddTag("NOBLOCK")
    inst.entity:SetPristine();inst.persists=false
    return inst
end
local result={Prefab("rimuru_production_hive",Hive,assets)}
for _,kind in ipairs({"mining","apiary","hunting"}) do
    result[#result+1]=Prefab(floorbuilds[kind],Floor(kind),assets)
end
for _,kind in ipairs({"mining","gathering","apiary","hunting"}) do
    result[#result+1]=Prefab("rimuru_"..kind.."_site",Site(kind),assets,dependencies)
    result[#result+1]=Prefab("rimuru_"..kind.."_kit",Kit(kind),assets,dependencies)
    local build=floorbuilds[kind] or "rimuru_lumber_floor"
    result[#result+1]=MakePlacer("rimuru_"..kind.."_kit_placer",build,build,"idle",true,nil,true,1,nil,nil,
        function(inst) TintFloor(inst,Defs.Get(kind),kind) end)
end
return unpack(result)
