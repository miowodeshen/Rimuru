local assets = {
    Asset("ANIM", "anim/rimuru_megiddo_beam.zip"),
}

local function ApplyVariant(inst)
    local index = inst._variant:value()
    inst.AnimState:PlayAnimation("beam_" .. tostring(math.min(10, index)))
end

local function SetVariant(inst, index)
    inst._variant:set(math.clamp(index or 5, 0, 10))
    ApplyVariant(inst)
end

local function fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()
    inst.AnimState:SetBank("rimuru_megiddo_beam")
    inst.AnimState:SetBuild("rimuru_megiddo_beam")
    inst.AnimState:PlayAnimation("beam_5")
    inst.AnimState:SetOrientation(ANIM_ORIENTATION.BillBoard)
    inst.AnimState:SetFinalOffset(3)
    inst.AnimState:SetMultColour(1, 1, 1, .9)
    inst._variant = net_byte(inst.GUID, "rimuru.megiddo_variant", "variantdirty")
    inst:AddTag("FX")
    inst:AddTag("NOCLICK")
    inst.entity:SetPristine()
    if not TheWorld.ismastersim then
        inst:ListenForEvent("variantdirty", ApplyVariant)
        return inst
    end
    inst.persists = false
    inst.SetVariant = SetVariant
    inst:DoTaskInTime(.5, inst.Remove)
    return inst
end

return Prefab("rimuru_megiddo_beam_fx", fn, assets)
