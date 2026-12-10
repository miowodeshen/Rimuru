local assets = { Asset("ANIM", "anim/rimuru_void_chest.zip") }

local function CanOpen(inst, doer)
    local traveller = doer ~= nil and doer.components.rimuru_void_traveller or nil
    return traveller ~= nil and traveller.inside and traveller.slot == inst.vault_slot
        and doer.components.rimuru_oath_vault ~= nil
end

local function Activate(inst, doer)
    inst.components.activatable.inactive = true
    if not CanOpen(inst, doer) then return false end
    return doer.components.rimuru_oath_vault:OpenPage(doer, 1)
end

local function fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()
    MakeObstaclePhysics(inst, .65)
    inst.AnimState:SetBank("rimuru_void_chest")
    inst.AnimState:SetBuild("rimuru_void_chest")
    inst.AnimState:PlayAnimation("idle", true)
    inst.AnimState:SetScale(.6, .6, .6)
    inst:AddTag("structure")
    inst:AddTag("rimuru_void_chest")
    inst.entity:SetPristine()
    inst.persists = false
    if not TheWorld.ismastersim then return inst end
    inst:AddComponent("inspectable")
    inst:AddComponent("activatable")
    inst.components.activatable.forcerightclickaction = true
    inst.components.activatable.CanActivateFn = CanOpen
    inst.components.activatable.OnActivate = Activate
    return inst
end

return Prefab("rimuru_void_chest", fn, assets)
