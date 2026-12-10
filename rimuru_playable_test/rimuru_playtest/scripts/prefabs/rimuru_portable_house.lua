local L = require "rimuru_locale"
require "prefabutil"

local BUILD = "rimuru_palace"
local PalaceLayout = require "rimuru_palace_layout"

local function PalaceRoomName()
    return TheWorld:HasTag("cave") and L("魔王寝宫·里")
        or L("魔王寝宫·表")
end

local function PalaceExitName()
    return TheWorld:HasTag("cave") and L("魔王寝宫·里出口")
        or L("魔王寝宫·表出口")
end

local assets = {
    Asset("ANIM", "anim/rimuru_palace.zip"),
    Asset("ANIM", "anim/reticuleaoe.zip"),
}

local calibration_assets = {
    Asset("ANIM", "anim/reticuleline.zip"),
}

local function PlayStatic(inst, bank, scale)
    inst.AnimState:SetBank(bank)
    inst.AnimState:SetBuild(BUILD)
    inst.AnimState:PlayAnimation("idle", true)
    if scale ~= nil then
        inst.AnimState:SetScale(scale, scale, scale)
    end
end

local function OnBuilt(inst)
    inst.SoundEmitter:PlaySound("dontstarve/common/together/moonbase/moonstaff_place")
    if TheWorld.components.rimuru_palace_registry ~= nil then
        TheWorld.components.rimuru_palace_registry:MarkBuilt()
    end
end

local function HasPlacedPalace()
    local registry = TheWorld.components.rimuru_palace_registry
    if registry ~= nil and registry:RemoteHasPalace() then
        return true
    end
    for _, ent in pairs(Ents) do
        if ent:IsValid() and ent.prefab == "rimuru_portable_house" then
            return true
        end
    end
    return false
end

local function DeployPackedHouse(inst, pt, deployer)
    if deployer == nil or deployer.prefab ~= "rimuru_playtest" then
        return
    end
    if HasPlacedPalace() then
        if deployer ~= nil and deployer.components.talker ~= nil then
            deployer.components.talker:Say(L("《告。魔王寝宫已存在。》"))
        end
        return
    end
    local house = SpawnPrefab("rimuru_portable_house")
    if house ~= nil then
        house.Transform:SetPosition(pt:Get())
        OnBuilt(house)
        inst:Remove()
    end
end

local function packed_fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()
    MakeInventoryPhysics(inst)
    PlayStatic(inst, "rimuru_palace", .14)
    inst:AddTag("rimuru_palace_packed")
    inst.entity:SetPristine()
    if not TheWorld.ismastersim then return inst end
    inst:AddComponent("inspectable")
    inst:AddComponent("inventoryitem")
    inst.components.inventoryitem.atlasname = "images/inventoryimages/rimuru_portable_house.xml"
    inst.components.inventoryitem.imagename = "rimuru_portable_house"
    inst:AddComponent("deployable")
    inst.components.deployable:SetDeployMode(DEPLOYMODE.DEFAULT)
    inst.components.deployable.ondeploy = DeployPackedHouse
    inst.OnBuiltFn = function(item)
        if TheWorld.components.rimuru_palace_registry ~= nil then
            TheWorld.components.rimuru_palace_registry:MarkBuilt()
        end
    end
    return inst
end

local function palace_fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddSoundEmitter()
    inst.entity:AddNetwork()
    inst.entity:AddMiniMapEntity()

    -- The art is monumental, but the interaction point is the front door at
    -- the entity origin. A compact collider lets the player actually approach
    -- that door before the six-unit action becomes available.
    MakeObstaclePhysics(inst, 1.3)
    inst:SetDeploySmartRadius(6)
    -- 0.18.14: the entrance art is deliberately monumental.  The authored
    -- image was previously displayed at .85, so 2.55 is exactly three times
    -- the size the player tested.
    PlayStatic(inst, "rimuru_palace", 1.275)
    inst.MiniMapEntity:SetIcon("rimuru_portable_house.tex")

    inst:AddTag("structure")
    inst:AddTag("shelter")
    inst:AddTag("rimuru_palace_enter")

    inst.entity:SetPristine()
    if not TheWorld.ismastersim then
        return inst
    end

    inst:AddComponent("inspectable")
    inst:AddComponent("named")
    inst.components.named:SetName(PalaceRoomName())
    inst:AddComponent("rimuru_palace_portal")
    inst.components.rimuru_palace_portal:SetMode("enter")
    inst:ListenForEvent("onbuilt", OnBuilt)
    inst:DoTaskInTime(0, function()
        if TheWorld.components.rimuru_palace_registry ~= nil then
            TheWorld.components.rimuru_palace_registry:MarkBuilt()
        end
    end)
    MakeHauntable(inst)
    return inst
end

local function interior_fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()
    inst.entity:AddLight()
    -- Keep the authored one-piece room. Collision and interaction are separate
    -- entities, so splitting the painting would not improve either of them.
    -- Four-times scale leaves a generous painted margin outside the walkable
    -- trapezoid even when the camera follows a player near a wall.
    PlayStatic(inst, "rimuru_palace_interior", 4.0)
    -- The room is outside the generated map. WORLD_BACKGROUND is drawn behind
    -- the void there, which made the interior completely black. Keep it in the
    -- world layer, but behind players and the exit interaction.
    inst.AnimState:SetLayer(LAYER_WORLD)
    inst.AnimState:SetSortOrder(-100)
    inst.AnimState:SetFinalOffset(-1)
    inst.Light:SetIntensity(.8)
    inst.Light:SetRadius(22)
    inst.Light:SetFalloff(.8)
    inst.Light:SetColour(160 / 255, 190 / 255, 1)
    inst.Light:Enable(true)
    inst:AddTag("NOBLOCK")
    inst:AddTag("NOCLICK")
    inst:AddTag("shadecanopy")
    inst:AddTag("rimuru_palace_room")
    inst.entity:SetPristine()
    if not TheWorld.ismastersim then
        return inst
    end
    inst.persists = false
    return inst
end

local function exit_fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()
    -- The exit is an independent floor glyph over the slime emblem.  Keeping
    -- it separate from the one-piece room art gives the action an exact,
    -- visible hit area instead of making the whole palace clickable.
    inst.AnimState:SetBank("reticuleaoe")
    inst.AnimState:SetBuild("reticuleaoe")
    inst.AnimState:PlayAnimation("idle_summon_target", true)
    inst.AnimState:SetOrientation(ANIM_ORIENTATION.OnGround)
    inst.AnimState:SetLayer(LAYER_WORLD)
    inst.AnimState:SetSortOrder(15)
    inst.AnimState:SetScale(2.25, 2.25, 2.25)
    inst.AnimState:SetMultColour(.35, .75, 1, .82)
    inst:AddTag("NOBLOCK")
    inst:AddTag("rimuru_palace_exit")
    inst.entity:SetPristine()
    if not TheWorld.ismastersim then
        return inst
    end
    inst.persists = false
    inst:AddComponent("named")
    inst.components.named:SetName(PalaceExitName())
    inst:AddComponent("inspectable")
    inst:AddComponent("rimuru_palace_portal")
    inst.components.rimuru_palace_portal:SetMode("exit")
    return inst
end

local function airwall_fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddNetwork()
    MakeObstaclePhysics(inst, .6)
    inst:AddTag("blocker")
    inst:AddTag("NOCLICK")
    inst.Physics:SetDontRemoveOnSleep(true)
    inst.entity:SetPristine()
    inst.persists = false
    return inst
end

local function birdblocker_fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddNetwork()
    inst:AddTag("birdblocker")
    inst:AddTag("NOCLICK")
    inst:AddTag("NOBLOCK")
    inst.entity:SetPristine()
    inst.persists = false
    return inst
end

local function calibration_fx_fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:SetCanSleep(false)
    inst:AddTag("FX")
    inst:AddTag("NOCLICK")
    inst.persists = false
    inst.AnimState:SetBank("reticuleline")
    inst.AnimState:SetBuild("reticuleline")
    inst.AnimState:PlayAnimation("idle", true)
    inst.AnimState:SetOrientation(ANIM_ORIENTATION.OnGround)
    inst.AnimState:SetLayer(LAYER_WORLD)
    inst.AnimState:SetSortOrder(20)
    inst.AnimState:SetFinalOffset(3)
    inst.AnimState:SetScale(.8, .8)
    inst.AnimState:SetMultColour(1, .12, .08, 1)
    inst.AnimState:SetAddColour(.35, .02, 0, 0)
    return inst
end

local function SpawnAt(prefab, x, z)
    local ent = SpawnPrefab(prefab)
    if ent ~= nil then
        ent.Transform:SetPosition(x, 0, z)
    end
    return ent
end

local function room_anchor_fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddNetwork()
    inst:AddTag("NOCLICK")
    inst:AddTag("NOBLOCK")
    inst:AddTag("rimuru_palace_room_anchor")
    inst.entity:SetPristine()
    if not TheWorld.ismastersim then
        return inst
    end
    inst.persists = false

    local function ClearAirwalls()
        if inst._airwalls ~= nil then
            for _, wall in ipairs(inst._airwalls) do
                if wall:IsValid() then wall:Remove() end
            end
        end
        inst._airwalls = {}
    end

    local function SpawnCollision(bounds)
        ClearAirwalls()
        inst._collision_bounds = PalaceLayout.CopyBounds(bounds)
        local room_x, _, room_z = inst.Transform:GetWorldPosition()
        local art_x = room_x + PalaceLayout.ART_OFFSET_X
        local polygon = {
            { bounds.left, bounds.top }, { bounds.right, bounds.top },
            { bounds.right, bounds.bottom }, { bounds.left, bounds.bottom },
        }
        local function SpawnWallSegment(a, b)
            local dx, dz = b[1] - a[1], b[2] - a[2]
            local length = math.sqrt(dx * dx + dz * dz)
            local count = math.max(1, math.ceil(length / .85))
            for index = 0, count do
                local t = index / count
                local wall = SpawnAt("rimuru_palace_airwall",
                    art_x + a[1] + dx * t, room_z + a[2] + dz * t)
                if wall ~= nil then table.insert(inst._airwalls, wall) end
            end
        end
        for index, point in ipairs(polygon) do
            SpawnWallSegment(point, polygon[index % #polygon + 1])
        end
        if inst._palace_exit ~= nil and inst._palace_exit:IsValid() then
            inst._palace_exit.Transform:SetPosition(
                art_x + (TUNING.RIMURU_PALACE_EXIT_OFFSET_X or 0), 0,
                room_z + (TUNING.RIMURU_PALACE_EXIT_OFFSET_Z or -.65))
        end
    end

    function inst:ApplyCollisionBounds(left, right, top, bottom)
        local bounds = PalaceLayout.ValidateBounds(left, right, top, bottom)
        if bounds == nil then return false end
        SpawnCollision(bounds)
        return true
    end

    inst:DoTaskInTime(0, function()
        local room_x, _, room_z = inst.Transform:GetWorldPosition()
        local art_x = room_x + PalaceLayout.ART_OFFSET_X
        SpawnAt("rimuru_palace_interior", art_x, room_z)
        inst._palace_exit = SpawnAt("rimuru_palace_exit",
            art_x + (TUNING.RIMURU_PALACE_EXIT_OFFSET_X or 0),
            room_z + (TUNING.RIMURU_PALACE_EXIT_OFFSET_Z or -.65))

        SpawnCollision(PalaceLayout.DEFAULT_BOUNDS)

        -- BirdSpawner rejects landing points within four units of this tag.
        -- A grid covers the whole private room without altering world wildlife.
        for x = -10, 14, 6 do
            for z = -16, 16, 5 do
                SpawnAt("rimuru_palace_birdblocker", art_x + x, room_z + z)
            end
        end
        inst._bird_cleanup_task = inst:DoPeriodicTask(2, function()
            for _, bird in ipairs(TheSim:FindEntities(art_x, 0, room_z, 28,
                { "bird" }, { "INLIMBO", "player" })) do
                if bird.components.inventoryitem == nil
                    or not bird.components.inventoryitem:IsHeld() then
                    bird:Remove()
                end
            end
        end, 0)
    end)
    return inst
end

local function placer_postinit(inst)
    inst.AnimState:SetScale(1.275, 1.275, 1.275)
end

return Prefab("rimuru_portable_house", palace_fn, assets),
    Prefab("rimuru_portable_house_packed", packed_fn, assets),
    Prefab("rimuru_palace_interior", interior_fn, assets),
    Prefab("rimuru_palace_exit", exit_fn, assets),
    Prefab("rimuru_palace_airwall", airwall_fn),
    Prefab("rimuru_palace_birdblocker", birdblocker_fn),
    Prefab("rimuru_palace_calibration_fx", calibration_fx_fn, calibration_assets),
    Prefab("rimuru_palace_room_anchor", room_anchor_fn),
    MakePlacer("rimuru_portable_house_placer", "rimuru_palace", BUILD, "idle",
        nil, nil, nil, 1.275, nil, nil, placer_postinit)
