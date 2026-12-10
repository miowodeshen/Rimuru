local ELEMENTS = require "rimuru_sword_elements"
local RANGE = ELEMENTS.SLASH_RANGE
local SPEED = 25

local assets = {
    Asset("ANIM", "anim/rimuru_sword_slash.zip"),
    Asset("ANIM", "anim/deer_ice_circle.zip"),
}

local SOUNDS = {
    fire = "rimuru_sword_fire/rimuru_sword_fire/fire",
    ice = "rimuru_sword_ice/rimuru_sword_ice/ice",
    electric = "rimuru_sword_electric/rimuru_sword_electric/electric",
}

local function SlashTick(inst)
    local x, y, z = inst.Transform:GetWorldPosition()
    local step = SPEED * FRAMES
    x = x + inst._dx * step
    z = z + inst._dz * step
    inst.Transform:SetPosition(x, y, z)
    inst._travelled = inst._travelled + step
    for _, ent in ipairs(TheSim:FindEntities(x, 0, z, 2.6,
            { "_combat", "_health" }, { "INLIMBO", "notarget", "playerghost" })) do
        if not inst._hit[ent] and ELEMENTS.ValidTarget(inst.owner, ent) then
            inst._hit[ent] = true
            ent.components.combat:GetAttacked(inst.owner,
                inst._ranged and 85 or 170, inst.sword)
            if ent:IsValid() then
                ELEMENTS.Apply(inst.owner, ent, inst.kind, inst.sword,
                    inst._ranged and .5 or 1)
            end
        end
    end
    if inst._travelled >= RANGE then inst:Remove() end
end

local function SlashFn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddSoundEmitter()
    inst.entity:AddNetwork()
    inst.AnimState:SetBank("rimuru_sword_slash")
    inst.AnimState:SetBuild("rimuru_sword_slash")
    -- Ground-plane orientation makes Transform rotation correspond to travel
    -- direction; a billboard would turn edge-on at some compass angles.
    inst.AnimState:SetOrientation(ANIM_ORIENTATION.OnGround)
    inst.AnimState:SetFinalOffset(3)
    inst.AnimState:PlayAnimation("fire", true)
    inst.AnimState:SetScale(1.6, 1.6, 1.6)
    inst:AddTag("FX")
    inst.entity:SetPristine()
    if not TheWorld.ismastersim then return inst end
    inst.persists = false
    inst.Launch = function(slash, owner, sword, kind, radians, ranged)
        slash.owner, slash.sword, slash.kind = owner, sword, kind
        slash._ranged = ranged == true
        slash._dx, slash._dz = math.cos(radians), -math.sin(radians)
        slash._travelled, slash._hit = 0, {}
        local x, y, z = owner.Transform:GetWorldPosition()
        slash.Transform:SetPosition(x + slash._dx, y, z + slash._dz)
        slash.Transform:SetRotation(owner.Transform:GetRotation())
        slash.AnimState:PlayAnimation(kind, true)
        slash.SoundEmitter:PlaySound(SOUNDS[kind])
        slash:DoPeriodicTask(FRAMES, SlashTick)
    end
    return inst
end

local function ClearSlow(inst, ent)
    if ent:IsValid() and ent.components.locomotor ~= nil then
        ent.components.locomotor:RemoveExternalSpeedMultiplier(inst, "rimuru_ice_spring")
    end
    inst._slowed[ent] = nil
end

local function SpringTick(inst)
    local x, y, z = inst.Transform:GetWorldPosition()
    local present = {}
    for _, ent in ipairs(TheSim:FindEntities(x, y, z, 3,
            { "_health" }, { "INLIMBO", "playerghost" })) do
        if ELEMENTS.ValidTarget(inst.owner, ent) then
            present[ent] = true
            if ent.components.locomotor ~= nil then
                ent.components.locomotor:SetExternalSpeedMultiplier(inst, "rimuru_ice_spring", .5)
            end
            if not inst._slowed[ent] and ent.components.freezable ~= nil then
                -- The gemmed deer's pool chills on first entry; the sword's
                -- direct hit already contributed the ice-staff-III value.
                ent.components.freezable:AddColdness(math.max(1,
                    ent.components.freezable:ResolveResistance()
                    - ent.components.freezable.coldness + 1), 1)
            end
            inst._slowed[ent] = GetTime()
        end
    end
    for ent, lastseen in pairs(inst._slowed) do
        if not present[ent] and GetTime() - lastseen >= 1 then ClearSlow(inst, ent) end
    end
end

local function SpringFn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()
    inst.AnimState:SetBank("deer_ice_circle")
    inst.AnimState:SetBuild("deer_ice_circle")
    inst.AnimState:PlayAnimation("pre")
    inst.AnimState:PushAnimation("loop", true)
    inst.AnimState:SetOrientation(ANIM_ORIENTATION.OnGround)
    inst.AnimState:SetLayer(LAYER_BACKGROUND)
    inst:AddTag("FX")
    inst.entity:SetPristine()
    if not TheWorld.ismastersim then return inst end
    inst.persists = false
    inst._slowed = {}
    inst._tick = inst:DoPeriodicTask(.25, SpringTick)
    inst:DoTaskInTime(6, function(spring)
        spring._tick:Cancel()
        spring.AnimState:PlayAnimation("pst")
        spring:DoTaskInTime(1, spring.Remove)
    end)
    inst:ListenForEvent("onremove", function(spring)
        for ent in pairs(spring._slowed) do ClearSlow(spring, ent) end
    end)
    return inst
end

return Prefab("rimuru_sword_slash", SlashFn, assets),
    Prefab("rimuru_ice_spring", SpringFn, assets)
