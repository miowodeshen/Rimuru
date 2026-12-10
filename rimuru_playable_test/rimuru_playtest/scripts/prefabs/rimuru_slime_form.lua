local assets = {
    Asset("ANIM", "anim/rimuru_slime_form.zip"),
}

-- 保留玩家确认观感合适的快速吞噬：原始约 0.60 秒，以 1.67 倍速
-- 播放后约 0.36 秒。动画结束后立刻恢复移动或待机。
local DEVOUR_ANIMATION_SPEED = 1 / 0.60
local DEVOUR_VISIBLE_DURATION = 0.38

local function IsMoving(owner)
    if owner.sg ~= nil and owner.sg:HasStateTag("moving") then
        return true
    end
    if owner.Physics ~= nil then
        local vx, _vy, vz = owner.Physics:GetMotorVel()
        return vx * vx + vz * vz > 0.01
    end
    return false
end

local function UpdateAnimation(inst)
    local owner = inst._owner
    if owner == nil or not owner:IsValid()
        or owner._rimuru_slime == nil or not owner._rimuru_slime:value() then
        inst:Remove()
        return
    end
    if inst._devouring then
        return
    end
    local animation = IsMoving(owner) and "walk" or "idle"
    if animation ~= inst._current_animation then
        inst._current_animation = animation
        inst.AnimState:PlayAnimation(animation, true)
    end
end

local function PlayDevour(inst)
    local owner = inst._owner
    if owner == nil or not owner:IsValid() or inst._devouring then
        return
    end
    inst._devouring = true
    inst._current_animation = "devour"
    inst.AnimState:SetDeltaTimeMultiplier(DEVOUR_ANIMATION_SPEED)
    inst.AnimState:PlayAnimation(inst._current_animation, false)
    -- 当前 rimuru_slime_form.zip 只含 devour/idle/walk 三组方向动画，
    -- 不再追加不存在的 devour_end；定时恢复移动或待机即可。
    inst:DoTaskInTime(DEVOUR_VISIBLE_DURATION, function()
        if inst:IsValid() then
            inst._devouring = false
            inst._current_animation = nil
            inst.AnimState:SetDeltaTimeMultiplier(1)
            UpdateAnimation(inst)
        end
    end)
end

local function SetOwner(inst, owner)
    inst._owner = owner
    inst.entity:SetParent(owner.entity)
    -- 视觉附件略微下沉到地面；只影响贴图，不改变角色物理高度。
    inst.Transform:SetPosition(0, -0.15, 0)
    inst.Transform:SetRotation(0)
    inst._update_task = inst:DoPeriodicTask(.05, UpdateAnimation)
    UpdateAnimation(inst)
end

local function fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst:AddTag("FX")
    inst:AddTag("NOCLICK")
    inst.AnimState:SetBank("rimuru_slime_form")
    inst.AnimState:SetBuild("rimuru_slime_form")
    -- 素材侧向与 DST 模板方向相反，先整体镜像校正。
    inst.AnimState:SetScale(-1, 1, 1)
    -- 三视图资源必须用四方向模式，左右侧面由引擎镜像。
    inst.Transform:SetFourFaced()
    inst.AnimState:PlayAnimation("idle", true)
    inst.AnimState:SetFinalOffset(3)
    inst.persists = false
    inst.SetOwner = SetOwner
    inst.PlayDevour = PlayDevour
    return inst
end

return Prefab("rimuru_slime_form", fn, assets)
