local Rules=require "rimuru_lumber_rules"
local SkillState=require "rimuru_skill_state"
local L=require "rimuru_locale"
local json=require "json"

do
    local name="rimuru_lumber_kit"
    local costs=Rules.Cost(AllRecipes)
    local ingredients={}
    for _,prefab in ipairs({"boards","rope","log","cutstone","twigs"}) do
        if costs[prefab] ~= nil then ingredients[#ingredients+1]=Ingredient(prefab,costs[prefab]) end
    end
    AddRecipe2(name,ingredients,TECH.NONE,{builder_tag="rimuru_lumber_builder",
        atlas="images/inventoryimages/rimuru_lumberyard.xml",image="rimuru_lumberyard.tex"},{"RIMURU"})
end
STRINGS.NAMES.RIMURU_LUMBERYARD=L("伐木场")
STRINGS.NAMES.RIMURU_LUMBER_KIT=L("伐木场施工包")
STRINGS.NAMES.RIMURU_LUMBER_KIT_STONE=L("伐木场施工包·石墙")
STRINGS.NAMES.RIMURU_LUMBER_KIT_WOOD=L("伐木场施工包·木墙")
STRINGS.NAMES.RIMURU_LUMBER_KIT_FENCE=L("伐木场施工包·木围栏")
for _,name in ipairs({"RIMURU_LUMBER_KIT","RIMURU_LUMBER_KIT_STONE","RIMURU_LUMBER_KIT_WOOD","RIMURU_LUMBER_KIT_FENCE"}) do
    STRINGS.RECIPE_DESC[name]=L("小型伐木场，围墙可自行建造。")
    STRINGS.CHARACTERS.GENERIC.DESCRIBE[name]=L("放置后右键标牌安排魔物，围墙可自行选择。")
end
AddPrefabPostInit("world",function(inst)
    if TheWorld.ismastersim then inst:AddComponent("rimuru_production_registry") end
end)
AddPlayerPostInit(function(inst)
    if not TheWorld.ismastersim or inst.prefab~="rimuru_playtest" then return end
    local function Refresh()
        if SkillState.Has(inst,"rimuru_skill_oath_1") then inst:AddTag("rimuru_lumber_builder")
        else inst:RemoveTag("rimuru_lumber_builder") end
    end
    inst:DoTaskInTime(0,Refresh)
    inst:DoPeriodicTask(2,Refresh)
    inst:ListenForEvent("attacked",function(_,data)
        local registry=TheWorld.components.rimuru_production_registry
        if registry ~= nil then
            for _,site in pairs(registry.sites) do
                if site:IsOwner(inst) and inst:GetDistanceSqToInst(site.inst)<Rules.RADIUS^2 then
                    site.defense_target=data ~= nil and data.attacker or nil
                    site.defense_until=GetTime()+8
                end
            end
        end
    end)
end)
local function CheckedSite(player,site_id)
    local registry=TheWorld.components.rimuru_production_registry
    local site=registry ~= nil and registry.sites[site_id] or nil
    return site ~= nil and site.inst:IsValid() and site:IsOwner(player)
        and player:GetDistanceSqToInst(site.inst)<=36 and not player:HasTag("playerghost") and site or nil
end
local function SendPanel(player,site,update)
    local data=require("rimuru_production_panel_data").Build(player,site)
    SendModRPCToClient(CLIENT_MOD_RPC.rimuru_playtest.lumber_panel,player.userid,site.site_id,json.encode(data),update==true)
end
AddClientModRPCHandler("rimuru_playtest","lumber_panel",function(site_id,payload,update)
    if ThePlayer==nil or ThePlayer.HUD==nil then return end
    local screen=TheFrontEnd:GetActiveScreen()
    if update and (screen==nil or screen.name~="RimuruLumberPanel" or screen.site_id~=site_id) then return end
    if screen~=nil and screen.name=="RimuruLumberPanel" and screen.site_id==site_id then
        if screen.payload~=payload then screen.payload=payload;screen:UpdateData(json.decode(payload)) end
        return
    end
    if screen~=nil and screen.name=="RimuruLumberPanel" then TheFrontEnd:PopScreen(screen) end
    local panel=require("widgets/rimuru_lumber_panel")(site_id,json.decode(payload))
    panel.payload=payload;TheFrontEnd:PushScreen(panel)
end)
local OPEN=Action({rmb=true,distance=4,priority=16})
OPEN.id="RIMURU_LUMBER_OPEN"; OPEN.str=L("管理生产场")
OPEN.fn=function(act)
    local site=act.target ~= nil and act.target.components.rimuru_lumberyard or nil
    if site==nil or not site:IsOwner(act.doer) then return false end
    site:AdvanceHealing(); SendPanel(act.doer,site); return true
end
AddAction(OPEN)
STRINGS.ACTIONS.RIMURU_LUMBER_OPEN=OPEN.str
AddStategraphActionHandler("wilson",ActionHandler(OPEN,"doshortaction"))
AddStategraphActionHandler("wilson_client",ActionHandler(OPEN,"doshortaction"))
AddComponentPostInit("playeractionpicker",function(self)
    local old=self.GetRightClickActions
    self.GetRightClickActions=function(picker,position,target,...)
        if target ~= nil and target:HasTag("rimuru_lumberyard") and picker.inst.prefab=="rimuru_playtest" then
            return picker:SortActionList({OPEN},target)
        end
        return old(picker,position,target,...)
    end
end)
AddModRPCHandler("rimuru_playtest","lumber_action",function(player,site_id,action,id)
    if type(site_id)~="string" or type(action)~="string" or type(id)~="number" then return end
    local site=CheckedSite(player,site_id)
    if site==nil then return end
    local ok,reason=true,nil
    if action=="refresh" then SendPanel(player,site,true);return
    elseif action=="assign" then
        if not SkillState.Has(player,"rimuru_skill_oath_1") then return end
        ok,reason=player.components.rimuru_oathbook:AssignLumber(id,site)
    elseif action=="take" then ok,reason=site:TakeMember(player,id)
    elseif action=="collect" then site:SetActive(true); site:Flush(player)
    elseif action=="bag" then
        ok,reason=site:OpenMemberBag(player,id)
        if ok then return end
    else return end
    if not ok and reason ~= nil and player.components.talker ~= nil then player.components.talker:Say(reason) end
    SendPanel(player,site,action~="bag")
end)

AddModRPCHandler("rimuru_playtest","lumber_assign_point",function(player,id,x,z)
    if player.components.talker~=nil then player.components.talker:Say(L("《告。请通过场地木牌安排入驻。》")) end
    do return end -- retained RPC name for old clients; assignment is now sign-only
    if type(id)~="number" or type(x)~="number" or type(z)~="number"
        or x~=x or z~=z or math.abs(x)>100000 or math.abs(z)>100000
        or player.prefab~="rimuru_playtest" or player:HasTag("playerghost")
        or not SkillState.Has(player,"rimuru_skill_oath_1") then return end
    local registry=TheWorld.components.rimuru_production_registry
    for _,site in pairs(registry.sites) do
        local sx,_,sz=site.inst.Transform:GetWorldPosition()
        if math.abs(x-sx)<=Rules.WIDTH/2 and math.abs(z-sz)<=Rules.HEIGHT/2 and CheckedSite(player,site.site_id) then
            local ok,reason=player.components.rimuru_oathbook:AssignLumber(id,site)
            if not ok and reason~=nil then player.components.talker:Say(reason) end
            SendPanel(player,site); return
        end
    end
    player.components.talker:Say(L("《告。请靠近自己的伐木场，并点击场内。》"))
end)
