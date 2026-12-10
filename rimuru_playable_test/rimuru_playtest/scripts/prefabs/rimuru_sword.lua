local assets = {
    Asset("ANIM", "anim/rimuru_sword.zip"),
    Asset("ANIM", "anim/swap_rimuru_sword.zip"),
}

local DAMAGE = 85
local PLANAR_DAMAGE = 37.5
local ELEMENTS = require "rimuru_sword_elements"

local function OnEntityReplicated(inst)
    if inst.replica.container ~= nil then
        inst.replica.container:WidgetSetup("rimuru_sword")
    end
end

local function SetGem(inst, gem)
    if gem ~= nil and ELEMENTS.PREFABS[gem] == nil then return false end
    inst._rimuru_gem = gem
    inst.components.weapon:SetDamage(gem == "rainbow" and DAMAGE * 2 or DAMAGE)
    inst.components.planardamage:SetBaseDamage(gem == "rainbow" and PLANAR_DAMAGE * 2 or PLANAR_DAMAGE)
    if inst._rimuru_gem_net ~= nil then
        inst._rimuru_gem_net:set(gem == "fire" and 1 or gem == "ice" and 2
            or gem == "electric" and 3 or gem == "rainbow" and 4 or 0)
    end
    return true
end

local function RefreshGem(inst)
    local container = inst.components.container
    local item = container ~= nil and container:GetItemInSlot(1) or nil
    SetGem(inst, item ~= nil and ELEMENTS.GEMS[item.prefab] or nil)
end

local function OnIsNight(inst, isnight)
    if inst.Light ~= nil then
        inst.Light:Enable(isnight and not inst:HasTag("INLIMBO"))
    end
end

local function MakeEquippedLight(owner)
    local light = SpawnPrefab("rimuru_sword_light")
    if light ~= nil then
        light.entity:SetParent(owner.entity)
    end
    return light
end

local function OnEquip(inst, owner)
    owner.AnimState:OverrideSymbol("swap_object", "swap_rimuru_sword", "swap_rimuru_sword")
    owner.AnimState:Show("ARM_carry")
    owner.AnimState:Hide("ARM_normal")
    inst.Light:Enable(false)
    if inst._equipped_light == nil or not inst._equipped_light:IsValid() then
        inst._equipped_light = MakeEquippedLight(owner)
    end
end

local function OnUnequip(inst, owner)
    owner.AnimState:ClearOverrideSymbol("swap_object")
    owner.AnimState:Hide("ARM_carry")
    owner.AnimState:Show("ARM_normal")
    if inst._equipped_light ~= nil then
        inst._equipped_light:Remove()
        inst._equipped_light = nil
    end
end

local function OnDropped(inst)
    OnIsNight(inst, TheWorld.state.isnight)
end

local function OnPutInInventory(inst, owner)
    inst.Light:Enable(false)
    if inst._rimuru_owner_userid == nil and owner ~= nil and owner:HasTag("rimuru") then
        inst._rimuru_owner_userid = owner.userid
    end
end

local function OnRemove(inst)
    if inst._equipped_light ~= nil then
        inst._equipped_light:Remove()
        inst._equipped_light = nil
    end
end

local function swordfn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddLight()
    inst.entity:AddSoundEmitter()
    inst.entity:AddNetwork()

    MakeInventoryPhysics(inst)
    MakeInventoryFloatable(inst, "med", 0.05, { 1.1, 0.5, 1.1 }, true, -9)

    inst.AnimState:SetBank("rimuru_sword")
    inst.AnimState:SetBuild("rimuru_sword")
    inst.AnimState:PlayAnimation("idle", true)

    inst.Light:SetRadius(2.5)
    inst.Light:SetFalloff(0.7)
    inst.Light:SetIntensity(0.75)
    inst.Light:SetColour(0.45, 0.72, 1)
    inst.Light:Enable(false)

    inst:AddTag("sharp")
    inst:AddTag("weapon")
    inst:AddTag("rimuru_sword")
    inst:AddTag("nosteal")
    inst.OnEntityReplicated = OnEntityReplicated
    inst._rimuru_gem_net = net_byte(inst.GUID, "rimuru_sword.gem", "rimuru_sword_gem_dirty")
    inst._rimuru_slash_mode_net = net_byte(inst.GUID,
        "rimuru_sword.slash_mode", "rimuru_sword_slash_mode_dirty")
    inst.GetRimuruSlashMode = function(sword)
        local value = sword._rimuru_slash_mode_net:value()
        return ELEMENTS.SLASH_MODES[value + 1] or "random"
    end

    inst:WatchWorldState("isnight", OnIsNight)
    OnIsNight(inst, TheWorld.state.isnight)

    inst.entity:SetPristine()
    if not TheWorld.ismastersim then
        return inst
    end

    inst:AddComponent("inventoryitem")
    inst.components.inventoryitem.imagename = "rimuru_sword"
    inst.components.inventoryitem.atlasname = "images/inventoryimages/rimuru_sword.xml"
    inst.components.inventoryitem:SetOnDroppedFn(OnDropped)
    inst.components.inventoryitem:SetOnPutInInventoryFn(OnPutInInventory)
    inst.components.inventoryitem.keepondeath = true

    inst:AddComponent("equippable")
    inst.components.equippable.equipslot = EQUIPSLOTS.HANDS
    inst.components.equippable:SetOnEquip(OnEquip)
    inst.components.equippable:SetOnUnequip(OnUnequip)

    inst:AddComponent("container")
    inst.components.container:WidgetSetup("rimuru_sword")
    inst._rimuru_slash_mode = "random"
    inst._rimuru_slash_mode_net:set(0)
    inst.SetRimuruSlashMode = function(sword, mode)
        if not ELEMENTS.IsValidSlashMode(mode) then return false end
        sword._rimuru_slash_mode = mode
        for index, candidate in ipairs(ELEMENTS.SLASH_MODES) do
            if candidate == mode then
                sword._rimuru_slash_mode_net:set(index - 1)
                break
            end
        end
        return true
    end
    inst:ListenForEvent("itemget", RefreshGem)
    inst:ListenForEvent("itemlose", RefreshGem)

    inst:AddComponent("weapon")
    inst.components.weapon:SetDamage(DAMAGE)
    inst.components.weapon:SetOnAttack(ELEMENTS.OnSwordAttack)

    inst:AddComponent("tool")
    inst.components.tool:SetAction(ACTIONS.CHOP, 2)
    inst.components.tool:SetAction(ACTIONS.MINE, 2)

    local planar = inst:AddComponent("planardamage")
    planar:SetBaseDamage(PLANAR_DAMAGE)

    inst:AddComponent("inspectable")
    MakeHauntableLaunch(inst)
    inst:ListenForEvent("onremove", OnRemove)
    inst.OnSave = function(sword)
        return { rimuru_owner_userid = sword._rimuru_owner_userid,
            rimuru_socket_schema = 2,
            rimuru_slash_mode = sword._rimuru_slash_mode }
    end
    inst.OnLoad = function(sword, data)
        sword._rimuru_owner_userid = data ~= nil and data.rimuru_owner_userid or nil
        sword:SetRimuruSlashMode(data ~= nil
            and ELEMENTS.IsValidSlashMode(data.rimuru_slash_mode)
            and data.rimuru_slash_mode or "random")
        if data ~= nil and data.rimuru_socket_schema ~= 2
            and ELEMENTS.PREFABS[data.rimuru_gem] ~= nil then
            -- Old saves only stored a string. Wait until component OnLoad has
            -- restored any actual contents, then migrate exactly once.
            sword:DoTaskInTime(0, function()
                if sword:IsValid() and sword.components.container:GetItemInSlot(1) == nil then
                    local item = SpawnPrefab(ELEMENTS.PREFABS[data.rimuru_gem])
                    if item ~= nil and not sword.components.container:GiveItem(item, 1, nil, false) then
                        item:Remove()
                    end
                end
                if sword:IsValid() then RefreshGem(sword) end
            end)
        else
            RefreshGem(sword)
        end
    end

    return inst
end

local function lightfn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddLight()
    inst.entity:AddNetwork()

    inst.Light:SetRadius(2.5)
    inst.Light:SetFalloff(0.7)
    inst.Light:SetIntensity(0.75)
    inst.Light:SetColour(0.45, 0.72, 1)
    inst.Light:Enable(false)

    inst:AddTag("FX")
    inst:WatchWorldState("isnight", function(light, isnight)
        light.Light:Enable(isnight)
    end)
    inst.Light:Enable(TheWorld.state.isnight)

    inst.entity:SetPristine()
    if not TheWorld.ismastersim then
        return inst
    end
    inst.persists = false
    return inst
end

return Prefab("rimuru_sword", swordfn, assets),
    Prefab("rimuru_sword_light", lightfn)
