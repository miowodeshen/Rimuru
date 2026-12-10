local assets = {
    Asset("ANIM", "anim/reticulelong.zip"),
    Asset("ANIM", "anim/reticule.zip"),
    Asset("ANIM", "anim/reticuleline.zip"),
}

local function MakeGroundFx(bank, build, anim, scale)
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:SetCanSleep(false)

    inst:AddTag("FX")
    inst:AddTag("NOCLICK")
    inst.persists = false

    inst.AnimState:SetBank(bank)
    inst.AnimState:SetBuild(build)
    inst.AnimState:PlayAnimation(anim, true)
    inst.AnimState:SetOrientation(ANIM_ORIENTATION.OnGround)
    inst.AnimState:SetLayer(LAYER_WORLD_BACKGROUND)
    inst.AnimState:SetSortOrder(4)
    inst.AnimState:SetScale(scale, scale)
    inst.AnimState:SetMultColour(.25, .78, 1, .95)
    inst.AnimState:SetAddColour(.08, .18, .30, 0)
    return inst
end

local function linefn()
    return MakeGroundFx("reticulelong", "reticulelong", "idle", 1.7)
end

local function endpointfn()
    return MakeGroundFx("reticule", "reticule", "idle", 1.15)
end

local function segmentfn()
    return MakeGroundFx("reticuleline", "reticuleline", "idle", .9)
end

return Prefab("rimuru_magic_aim_line_fx", linefn, assets),
    Prefab("rimuru_magic_aim_endpoint_fx", endpointfn, assets),
    Prefab("rimuru_magic_aim_segment_fx", segmentfn, assets)
