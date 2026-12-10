local assets = { Asset("ANIM", "anim/tornado.zip") }

local EFFECT_RADIUS = 3 * 6.5
local DAMAGE = (TUNING.TORNADO_DAMAGE or 7) * 2
local MOVE_SPEED = (TUNING.TORNADO_WALK_SPEED or 8) * 1.25
local WANDER_RADIUS = 12
local CANT_TAGS = { "INLIMBO", "FX", "DECOR", "tornado_immune", "playerghost" }
local WORK_ACTIONS = { CHOP=true, DIG=true, HAMMER=true, MINE=true }

local function IsPullable(inst, target)
    if target == inst or target == inst.WINDSTAFF_CASTER or target:HasTag("player") then
        return false
    end
    if target.components.inventoryitem ~= nil then
        return not target.components.inventoryitem:IsHeld()
    end
    return target.components.health ~= nil and target.components.combat ~= nil
end

local function PullTargets(inst)
    local x, _, z = inst.Transform:GetWorldPosition()
    inst._orbit = inst._orbit or {}
    for _, target in ipairs(TheSim:FindEntities(x, 0, z, EFFECT_RADIUS, nil, CANT_TAGS)) do
        if target:IsValid() and IsPullable(inst, target) then
            local tx, ty, tz = target.Transform:GetWorldPosition()
            local dx, dz = tx - x, tz - z
            local dist = math.sqrt(dx * dx + dz * dz)
            local angle = (inst._orbit[target.GUID] or math.atan2(dz, dx)) + .42
            inst._orbit[target.GUID] = angle
            local orbit_radius = math.max(1.4, math.min(5.2, dist * .72))
            local goal_x = x + math.cos(angle) * orbit_radius
            local goal_z = z + math.sin(angle) * orbit_radius
            local nx, nz = tx + (goal_x - tx) * .34, tz + (goal_z - tz) * .34
            if target.Physics ~= nil then
                target.Physics:Teleport(nx, ty, nz)
            else
                target.Transform:SetPosition(nx, ty, nz)
            end
            target.Transform:SetRotation(-angle / DEGREES + 90)
        end
    end
end

local function AffectArea(inst)
    local caster = inst.WINDSTAFF_CASTER
    local x, _, z = inst.Transform:GetWorldPosition()
    for _, target in ipairs(TheSim:FindEntities(x, 0, z, EFFECT_RADIUS, nil, CANT_TAGS)) do
        if target ~= inst and target ~= caster and target:IsValid() then
            if target.components.health ~= nil and not target.components.health:IsDead()
                and target.components.combat ~= nil and target.components.combat:CanBeAttacked()
                and not target:HasTag("player") then
                target.components.combat:GetAttacked(caster or inst, DAMAGE, nil, "wind")
                if target:IsValid() and caster ~= nil and caster:IsValid()
                    and target.components.combat ~= nil
                    and not target.components.health:IsDead() then
                    target.components.combat:SuggestTarget(caster)
                end
            end
            if target:IsValid() and target.components.workable ~= nil
                and target.components.workable:CanBeWorked() then
                local action = target.components.workable:GetWorkAction()
                if action ~= nil and WORK_ACTIONS[action.id] then
                    local collapse = SpawnPrefab("collapse_small")
                    if collapse ~= nil then collapse.Transform:SetPosition(target.Transform:GetWorldPosition()) end
                    target.components.workable:Destroy(caster or inst)
                end
            end
        end
    end
end

local function MoveToTarget(inst)
    local target = inst._target_position
    if target == nil then return end
    local x, _, z = inst.Transform:GetWorldPosition()
    local dx, dz = target.x - x, target.z - z
    local dist = math.sqrt(dx * dx + dz * dz)
    if dist > .15 then
        local step = math.min(dist, MOVE_SPEED * .1)
        inst.Transform:SetPosition(x + dx / dist * step, 0, z + dz / dist * step)
        inst.Transform:SetRotation(inst:GetAngleToPoint(target.x, 0, target.z))
    elseif inst._wander_center ~= nil then
        local angle = math.random() * 2 * PI
        local radius = 3 + math.random() * (WANDER_RADIUS - 3)
        inst._target_position = Vector3(
            inst._wander_center.x + math.cos(angle) * radius,
            0,
            inst._wander_center.z + math.sin(angle) * radius)
    end
end

local function SetTargetPoint(inst, point)
    if point ~= nil then
        -- The cast point is the centre of a roaming area, not a permanent
        -- parking spot. Start there, then continuously choose random paths.
        inst.Transform:SetPosition(point.x, 0, point.z)
        inst._wander_center = Vector3(point.x, 0, point.z)
        inst._target_position = Vector3(point.x, 0, point.z)
    else
        inst._wander_center = nil
        inst._target_position = nil
    end
end

local function Despawn(inst)
    if inst._move_task ~= nil then inst._move_task:Cancel() end
    if inst._pull_task ~= nil then inst._pull_task:Cancel() end
    if inst._effect_task ~= nil then inst._effect_task:Cancel() end
    inst.AnimState:PlayAnimation("tornado_pst")
    inst.SoundEmitter:KillSound("spinLoop")
    inst:DoTaskInTime(.7, inst.Remove)
end

local function SetDuration(inst, duration)
    if inst._life_task ~= nil then inst._life_task:Cancel() end
    inst._life_task = inst:DoTaskInTime(duration, Despawn)
end

local function fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddSoundEmitter()
    inst.entity:AddNetwork()
    inst.AnimState:SetFinalOffset(2)
    inst.AnimState:SetBank("tornado")
    inst.AnimState:SetBuild("tornado")
    inst.AnimState:PlayAnimation("tornado_pre")
    inst.AnimState:PushAnimation("tornado_loop", true)
    inst.Transform:SetScale(5, 5, 5)
    inst.SoundEmitter:PlaySound("dontstarve_DLC001/common/tornado", "spinLoop")
    MakeInventoryPhysics(inst)
    RemovePhysicsColliders(inst)
    inst:AddTag("rimuru_tornado")
    inst.entity:SetPristine()
    if not TheWorld.ismastersim then return inst end
    inst.WINDSTAFF_CASTER = nil
    inst._rimuru_effect_radius = EFFECT_RADIUS
    inst._rimuru_damage = DAMAGE
    inst._rimuru_move_speed = MOVE_SPEED
    inst._rimuru_default_duration = (TUNING.TORNADO_LIFETIME or 20) * 3
    inst.persists = false
    inst.SetTargetPoint = SetTargetPoint
    inst.SetDuration = SetDuration
    inst._rimuru_affect_area = AffectArea
    inst._rimuru_pull_targets = PullTargets
    inst._move_task = inst:DoPeriodicTask(.1, MoveToTarget)
    inst._pull_task = inst:DoPeriodicTask(.1, PullTargets)
    inst._effect_task = inst:DoPeriodicTask(.4, AffectArea, .2)
    inst:SetDuration((TUNING.TORNADO_LIFETIME or 20) * 3)
    return inst
end

return Prefab("rimuru_tornado", fn, assets)
