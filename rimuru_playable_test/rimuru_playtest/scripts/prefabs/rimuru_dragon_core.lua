local assets = {
    Asset("ANIM", "anim/rimuru_dragon_core.zip"),
    Asset("ATLAS", "images/inventoryimages/rimuru_dragon_core.xml"),
    Asset("IMAGE", "images/inventoryimages/rimuru_dragon_core.tex"),
}

local function fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()
    MakeInventoryPhysics(inst)
    MakeInventoryFloatable(inst, "small", .05)
    inst.AnimState:SetBank("rimuru_dragon_core")
    inst.AnimState:SetBuild("rimuru_dragon_core")
    inst.AnimState:PlayAnimation("idle", true)
    inst.entity:SetPristine()
    if not TheWorld.ismastersim then return inst end
    inst:AddComponent("inspectable")
    inst:AddComponent("inventoryitem")
    inst.components.inventoryitem.imagename = "rimuru_dragon_core"
    inst.components.inventoryitem.atlasname = "images/inventoryimages/rimuru_dragon_core.xml"
    MakeHauntableLaunch(inst)
    return inst
end

return Prefab("rimuru_dragon_core", fn, assets)
