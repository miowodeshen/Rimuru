local VoidLayout = require "rimuru_void_layout"

local assets = { Asset("ANIM", "anim/rimuru_void_floor.zip") }

local function backdrop_fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()
    inst.entity:AddLight()
    inst.AnimState:SetBank("rimuru_void_floor")
    inst.AnimState:SetBuild("rimuru_void_floor")
    inst.AnimState:PlayAnimation("idle", true)
    inst.AnimState:SetOrientation(ANIM_ORIENTATION.OnGround)
    inst.AnimState:SetLayer(LAYER_WORLD)
    inst.AnimState:SetSortOrder(-100)
    inst.AnimState:SetFinalOffset(-1)
    -- A solid plane hides the world void without preserving the silhouette
    -- of the palace painting. It extends far beyond the fixed camera view.
    inst.AnimState:SetScale(30, 30, 30)
    inst.Light:SetIntensity(.95)
    inst.Light:SetRadius(25)
    inst.Light:SetFalloff(.7)
    inst.Light:SetColour(1, 1, 1)
    inst.Light:Enable(true)
    inst:AddTag("NOCLICK")
    inst:AddTag("NOBLOCK")
    inst:AddTag("rimuru_void_room")
    inst.entity:SetPristine()
    inst.persists = false
    return inst
end

local function weather_dome_fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddNetwork()
    inst:AddTag("NOCLICK")
    inst:AddTag("NOBLOCK")
    -- The vanilla rain emitter respects raindomes on each client. The
    -- component also prevents moisture on players and stored room items.
    inst:AddComponent("raindome")
    inst.entity:SetPristine()
    inst.persists = false
    if not TheWorld.ismastersim then return inst end
    inst.components.raindome:SetRadius(32)
    inst.components.raindome:Enable()
    return inst
end

local function anchor_fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddNetwork()
    inst:AddTag("rimuru_void_room_anchor")
    inst:AddTag("NOCLICK")
    inst:AddTag("NOBLOCK")
    inst.entity:SetPristine()
    inst.persists = false
    if not TheWorld.ismastersim then return inst end
    inst.slot = nil
    inst.OnRemoveEntity = function(anchor)
        if anchor._chest ~= nil and anchor._chest:IsValid() then
            anchor._chest:Remove()
        end
    end
    function inst:SetSlot(slot)
        self.slot = slot
        local cx, cz = VoidLayout.Center(slot)
        self.Transform:SetPosition(cx, 0, cz)
        local backdrop = SpawnPrefab("rimuru_void_backdrop")
        if backdrop ~= nil then backdrop.Transform:SetPosition(cx, 0, cz) end
        local dome = SpawnPrefab("rimuru_void_weather_dome")
        if dome ~= nil then dome.Transform:SetPosition(cx, 0, cz) end
        if self._chest == nil or not self._chest:IsValid() then
            self._chest = SpawnPrefab("rimuru_void_chest")
        end
        if self._chest ~= nil then
            self._chest.vault_slot = slot
            self._chest.Transform:SetPosition(cx + 6, 0, cz - 2)
        end
        -- Passability is restricted by VoidLayout.Contains in modmain; avoid
        -- a ring of visible airwalls inside the camera's field of view.
        for dx = -18, 18, 6 do
            for dz = -18, 18, 6 do
                local blocker = SpawnPrefab("rimuru_palace_birdblocker")
                if blocker ~= nil then
                    blocker.Transform:SetPosition(cx + dx, 0, cz + dz)
                end
            end
        end
        self._bird_cleanup_task = self:DoPeriodicTask(2, function()
            for _, bird in ipairs(TheSim:FindEntities(cx, 0, cz, 30,
                { "bird" }, { "INLIMBO", "player" })) do
                if bird.components.inventoryitem == nil
                    or not bird.components.inventoryitem:IsHeld() then
                    bird:Remove()
                end
            end
        end, 0)
    end
    return inst
end

return Prefab("rimuru_void_room_anchor", anchor_fn),
    Prefab("rimuru_void_backdrop", backdrop_fn, assets),
    Prefab("rimuru_void_weather_dome", weather_dome_fn)
