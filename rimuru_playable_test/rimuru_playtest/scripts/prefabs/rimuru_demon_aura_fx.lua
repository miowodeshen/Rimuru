local L = require "rimuru_locale"
local assets = {
    Asset("ANIM", "anim/rimuru_demon_aura_art.zip"),
    Asset("ANIM", "anim/rimuru_fear_text.zip"),
}

local function FollowOwnerWithoutRotation(inst)
    local owner = inst._owner
    if owner ~= nil and owner:IsValid() then
        inst.Transform:SetPosition(owner.Transform:GetWorldPosition())
    else
        inst:Remove()
    end
end

local function SetOwner(inst, owner)
    inst._owner = owner
    FollowOwnerWithoutRotation(inst)
    inst._follow_task = inst:DoPeriodicTask(0, FollowOwnerWithoutRotation)
end

local function AuraFn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.AnimState:SetBank("rimuru_demon_aura_art")
    inst.AnimState:SetBuild("rimuru_demon_aura_art")
    inst.AnimState:PlayAnimation("idle", true)
    inst.AnimState:SetOrientation(ANIM_ORIENTATION.OnGround)
    inst.AnimState:SetLayer(LAYER_BACKGROUND)
    inst.AnimState:SetSortOrder(12)
    inst.AnimState:SetScale(4.615, 4.615, 4.615)
    inst.AnimState:SetMultColour(.8, .55, 1, .48)
    -- Client-local world-space art: no replicated Transform corrections and
    -- no inherited facing from the owner.
    if not TheNet:IsDedicated() and not TUNING.RIMURU_DEMON_AURA_VISUAL then
        inst:Hide()
    end
    inst:AddTag("FX")
    inst:AddTag("NOCLICK")
    inst.persists = false
    inst.SetOwner = SetOwner
    return inst
end

local function FearFn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()
    inst.AnimState:SetBank("rimuru_fear_text")
    inst.AnimState:SetBuild("rimuru_fear_text")
    inst.AnimState:PlayAnimation("idle", true)
    inst.AnimState:SetOrientation(ANIM_ORIENTATION.BillBoard)
    inst.AnimState:SetFinalOffset(3)
    inst.AnimState:SetScale(.48, .48, .48)
    inst.AnimState:SetMultColour(1, 1, 1, .92)
    inst.AnimState:SetAddColour(.32, .08, .42, 0)
    inst.AnimState:SetBloomEffectHandle("shaders/anim.ksh")
    inst:AddTag("FX")
    inst:AddTag("NOCLICK")
    inst.entity:SetPristine()
    if not TheWorld.ismastersim then return inst end
    inst.persists = false
    -- The aura component owns this effect and removes it on exit or shutdown.
    return inst
end

local function ProxyLabelFn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddLabel()
    inst.Label:SetFont(DEFAULTFONT)
    inst.Label:SetFontSize(28)
    inst.Label:SetText(L("大贤者接管"))
    -- Keep the status beside the character, below the health bars used by
    -- common HUD mods, instead of centring it directly over the head.
    inst.Label:SetWorldOffset(1.6, 1.0, 0)
    inst.Label:SetUIOffset(0, 0, 0)
    inst.Label:SetColour(1, .78, .24)
    inst.Label:Enable(true)
    inst:AddTag("FX")
    inst:AddTag("NOCLICK")
    inst.persists = false
    inst.SetOwner = function(fx, owner)
        fx.entity:SetParent(owner.entity)
        fx.Transform:SetPosition(0, 0, 0)
    end
    return inst
end

return Prefab("rimuru_demon_aura_fx", AuraFn, assets),
    Prefab("rimuru_fear_text_fx", FearFn, assets),
    Prefab("rimuru_proxy_label_fx", ProxyLabelFn)
