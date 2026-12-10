local assets = {
    Asset("ANIM", "anim/rimuru_flight.zip"),
}

local function StopDirectionTask(inst)
    if inst._direction_task ~= nil then
        inst._direction_task:Cancel()
        inst._direction_task = nil
    end
end

local function UpdateWingAnimation(inst)
    local owner = inst._owner
    local active = owner ~= nil and owner:IsValid() and
        (owner:HasTag("rimuru_flying") or (owner._rimuru_flight_active ~= nil and owner._rimuru_flight_active:value()))
    if not active then
        if TheWorld.ismastersim then
            inst:Remove()
        end
        return
    end

    -- Flight loops already contain wings, on the body's own animation clock.
    -- Keep this attachment only for native attack/work clips and old art mode.
    local embedded = owner.AnimState:IsCurrentAnimation("rimuru_fly_idle")
        or owner.AnimState:IsCurrentAnimation("rimuru_fly_move")
        or owner.AnimState:IsCurrentAnimation("rimuru_fly_move_left")
        or owner.AnimState:IsCurrentAnimation("rimuru_fly_move_right")
        or owner.AnimState:IsCurrentAnimation("rimuru_fly_pre")
        or owner.AnimState:IsCurrentAnimation("rimuru_fly_pst")
    if embedded then inst:Hide() else inst:Show() end

    -- 三个朝向均放到人物后层，由头发和身体遮住翅根与内侧形变，
    -- 只露出外侧翼面。这样侧视时放大的翅膀也不会盖住脸和头发。
    inst.AnimState:MakeFacingDirty()
    local behind_owner = true
    local offset = behind_owner and -2 or 2
    if offset ~= inst._final_offset then
        inst._final_offset = offset
        inst.AnimState:SetFinalOffset(offset)
        inst.AnimState:SetLayer(behind_owner and LAYER_BACKGROUND or LAYER_WORLD)
        inst.AnimState:SetSortOrder(behind_owner and 3 or 0)
    end

    -- Native bat rhythm: 30 fps. Keep the same rhythm as embedded flight wings.
    local speed = 1
    if speed ~= inst._flutter_speed then
        inst._flutter_speed = speed
        inst.AnimState:SetDeltaTimeMultiplier(speed)
    end
end

local function SetOwner(inst, owner)
    inst._owner = owner
    -- 只使用本地父子变换。旧的 Follower 链路会让这份独立动画银行
    -- 在客户端把内部朝向散列打印成 FROMNUM，并导致附件不渲染。
    inst.entity:SetParent(owner.entity)
    -- Shoulder anchors are already baked into the compiled wing animation.
    inst.Transform:SetPosition(0, 0, 0)
    inst.Transform:SetRotation(0)
    print(string.format("[Rimuru Wings] attached wing=%s owner=%s", tostring(inst.GUID), tostring(owner.GUID)))
    inst.AnimState:PlayAnimation("flutter", true)
    inst.AnimState:SetDeltaTimeMultiplier(1)
    print(string.format("[Rimuru Wings] playing=flutter owner=%s", tostring(owner.GUID)))
    UpdateWingAnimation(inst)
    StopDirectionTask(inst)
    inst._direction_task = inst:DoPeriodicTask(0, UpdateWingAnimation)
end

local function fn()
    local inst = CreateEntity()

    inst.entity:AddTransform()
    inst.entity:AddAnimState()

    inst:AddTag("FX")
    inst:AddTag("NOCLICK")

    -- Approved black recolour of the native bat's thirteen source sprites.
    inst.AnimState:SetBank("rimuru_bat_wings")
    inst.AnimState:SetBuild("rimuru_flight")
    -- 新侧面精灵表已按 DST 右向素材约定制作，另一侧交给四方向系统镜像。
    inst.AnimState:SetScale(1, 1, 1)
    -- 资源只有 down / side / up 三组；四方向模式会将斜向稳定归并，
    -- 八方向模式则会尝试读取并不存在的斜向帧而变透明。
    inst.Transform:SetFourFaced()
    inst.AnimState:PlayAnimation("flutter", true)
    inst.AnimState:SetDeltaTimeMultiplier(1)
    -- 翅膀从肩背生长，放到人物主体后方，避免正面遮住身体和脸。
    inst.AnimState:SetFinalOffset(-1)
    -- 翅膀银行已经提供前/侧/后三个独立动画，不再让 Transform
    -- 额外执行八方向映射，避免它和手动选动画发生二次换向。

    inst.persists = false
    inst.SetOwner = SetOwner

    return inst
end

return Prefab("rimuru_bat_wings", fn, assets)
