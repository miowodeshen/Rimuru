local assets = {
    Asset("ANIM", "anim/rimuru_magic_vfx.zip"),
    Asset("ANIM", "anim/poop_cloud.zip"),
}

local VALID_ANIMS = {
    black_thunder = true,
    black_flame = true,
    black_flame_cast = true,
    black_flame_fly = true,
    black_flame_impact = true,
    water_ice_spear = true,
    water_ice_spear_cast = true,
    water_ice_spear_fly = true,
    water_ice_spear_impact = true,
}

local function fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()

    inst:AddTag("FX")
    inst:AddTag("NOCLICK")
    inst.persists = false

    inst.AnimState:SetBank("rimuru_magic_vfx")
    inst.AnimState:SetBuild("rimuru_magic_vfx")
    inst.AnimState:SetBloomEffectHandle("shaders/anim.ksh")
    inst.AnimState:SetFinalOffset(3)
    -- v2 source art was unreadable at the old .42 scale. Fivefold presentation
    -- is the new baseline; projectile code may apply the same explicit scale.
    inst.Transform:SetScale(2.10, 2.10, 2.10)

    inst.entity:SetPristine()

    inst.SetSpell = function(effect, spell_id, loop)
        local anim = VALID_ANIMS[spell_id] and spell_id or "black_thunder"
        effect.AnimState:PlayAnimation(anim, loop == true)
    end
    inst.SetPlaybackRate = function(effect, rate)
        effect.AnimState:SetDeltaTimeMultiplier(rate or 1)
    end
    inst.SetLifetime = function(effect, lifetime)
        if TheWorld.ismastersim then
            if effect._remove_task ~= nil then effect._remove_task:Cancel() end
            effect._remove_task = effect:DoTaskInTime(lifetime or 1.2, effect.Remove)
        end
    end

    if not TheWorld.ismastersim then
        return inst
    end

    inst:SetLifetime(1.2)
    return inst
end

local function PlayStormCloud(proxy)
    local cloud = CreateEntity()
    cloud.entity:AddTransform()
    cloud.entity:AddAnimState()
    cloud:AddTag("FX")
    cloud.entity:SetCanSleep(false)
    cloud.persists = false
    local x, y, z = proxy.Transform:GetWorldPosition()
    cloud.Transform:SetPosition(x, y + 2.6, z)
    cloud.Transform:SetScale(2.2, 1.25, 2.2)
    cloud.AnimState:SetBank("poopcloud")
    cloud.AnimState:SetBuild("poop_cloud")
    cloud.AnimState:SetMultColour(.12, .14, .2, .92)
    cloud.AnimState:SetBloomEffectHandle("shaders/anim.ksh")
    cloud.AnimState:SetFinalOffset(6)
    cloud.AnimState:PlayAnimation("idle", true)
    cloud:DoTaskInTime(3.0, cloud.Remove)
end

local function stormcloudfn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddNetwork()
    inst:AddTag("FX")
    inst:AddTag("NOCLICK")
    inst.persists = false
    if not TheNet:IsDedicated() then
        inst:DoTaskInTime(0, PlayStormCloud)
    end
    inst.entity:SetPristine()
    if TheWorld.ismastersim then
        inst:DoTaskInTime(3.0, inst.Remove)
    end
    return inst
end

return Prefab("rimuru_magic_vfx", fn, assets),
    Prefab("rimuru_storm_cloud_fx", stormcloudfn, assets)
