local FX_CONFIG = require "rimuru_fx_config"

local assets = {
    Asset("ANIM", "anim/reticuleaoe.zip"),
}

local function SetTarget(inst, target)
    if target ~= nil and target:IsValid() then
        inst.entity:SetParent(target.entity)
        inst.Transform:SetPosition(0, 0, 0)
    end
end

local function fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()

    inst:AddTag("FX")
    inst:AddTag("NOCLICK")
    inst.AnimState:SetBank("reticuleaoe")
    inst.AnimState:SetBuild("reticuleaoe")
    inst.AnimState:PlayAnimation("idle_target", true)
    inst.AnimState:SetOrientation(ANIM_ORIENTATION.OnGround)
    inst.AnimState:SetLayer(LAYER_BACKGROUND)
    inst.AnimState:SetSortOrder(3)
    inst.AnimState:SetScale(FX_CONFIG.DEVOUR_READY_SCALE, FX_CONFIG.DEVOUR_READY_SCALE)
    inst.AnimState:SetMultColour(unpack(FX_CONFIG.DEVOUR_READY_COLOUR))
    inst.AnimState:SetBloomEffectHandle("shaders/anim.ksh")

    inst.SetTarget = SetTarget
    inst.entity:SetPristine()
    if not TheWorld.ismastersim then
        return inst
    end
    inst.persists = false
    return inst
end

return Prefab("rimuru_devour_ready_fx", fn, assets)
