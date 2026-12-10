local assets = {
    Asset("ATLAS", "images/inventoryimages/rimuru_stomach_space.xml"),
    Asset("IMAGE", "images/inventoryimages/rimuru_stomach_space.tex"),
}

local function GetPerishRate(inst, item)
    -- Tooltip mods may ask a preserver for its generic rate without an item.
    if item ~= nil and inst._rimuru_freshening_unlocked
        and item.components ~= nil and item.components.edible ~= nil then
        return -1
    end
    return inst._rimuru_preservation_unlocked and 0 or 1
end

local function RepairContents(inst)
    if not inst._rimuru_repair_unlocked then return end
    local container = inst.components.container
    if container == nil then return end
    local gain = 5 * .2 / TUNING.TOTAL_DAY_TIME
    for _, item in pairs(container.slots) do
        if item ~= nil and item:IsValid() and item.prefab ~= "rimuru_sword"
            and item.components.fueled == nil then
            local uses = item.components.finiteuses
            local armor = item.components.armor
            local perish = item.components.perishable
            if uses ~= nil and (item.components.weapon ~= nil
                    or item.components.tool ~= nil)
                and uses:GetPercent() > 0 and uses:GetPercent() < 1 then
                uses:SetPercent(math.min(1, uses:GetPercent() + gain))
            elseif armor ~= nil and armor:GetPercent() > 0 and armor:GetPercent() < 1 then
                armor:SetPercent(math.min(1, armor:GetPercent() + gain))
            elseif item.components.weapon ~= nil and item.components.edible == nil
                and perish ~= nil and perish:GetPercent() > 0
                and perish:GetPercent() < 1 then
                perish:SetPercent(math.min(1, perish:GetPercent() + gain))
            end
        end
    end
end

local function OnEntityReplicated(inst)
    if inst.replica.container ~= nil then
        inst.replica.container:WidgetSetup("rimuru_stomach_space")
    end
end

local function OnPutInInventory(inst, owner)
    if inst._rimuru_owner_userid == nil and owner ~= nil and owner:HasTag("rimuru") then
        inst._rimuru_owner_userid = owner.userid
    end
end

local function fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddSoundEmitter()
    inst.entity:AddNetwork()

    MakeInventoryPhysics(inst)
    inst.AnimState:SetBank("nightmarefuel")
    inst.AnimState:SetBuild("nightmarefuel")
    inst.AnimState:PlayAnimation("idle_loop", true)
    inst.AnimState:SetMultColour(0.45, 0.8, 1, 1)
    inst.Transform:SetScale(0.8, 0.8, 0.8)

    -- Do not use the stock "irreplaceable" tag here. Player OnDespawn
    -- deliberately drops every inventory item with that tag, including during
    -- reconnects and shard migration. This personal container must instead be
    -- serialized with the player's inventory so its nested contents travel to
    -- caves/ruins with the owner.
    inst:AddTag("nosteal")
    inst:AddTag("rimuru_stomach_space")
    inst.OnEntityReplicated = OnEntityReplicated
    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst:AddComponent("inspectable")
    inst:AddComponent("inventoryitem")
    inst.components.inventoryitem.imagename = "rimuru_stomach_space"
    inst.components.inventoryitem.atlasname = "images/inventoryimages/rimuru_stomach_space.xml"
    inst.components.inventoryitem:SetOnPutInInventoryFn(OnPutInInventory)
    inst.components.inventoryitem.keepondeath = true

    inst:AddComponent("container")
    inst.components.container:WidgetSetup("rimuru_stomach_space")
    inst.components.container.skipclosesnd = true
    inst.components.container.skipopensnd = true
    local old_container_onload = inst.components.container.OnLoad
    inst.components.container.OnLoad = function(container, data, newents)
        -- See the matching itemtestfn guard in modmain.lua. Without this flag,
        -- slots 10-30 are rejected before the owner and skill tags exist.
        inst._rimuru_loading_contents = true
        old_container_onload(container, data, newents)
        inst._rimuru_loading_contents = nil
    end
    -- The stock specific-slot search returns the first matching slot even when
    -- it is occupied.  Our capacity rule allows a range of slots, so choose a
    -- compatible partial stack first, then the first empty unlocked slot.
    inst.components.container.GetSpecificSlotForItem = function(container, item)
        if not container.usespecificslotsforitems or container.itemtestfn == nil then
            return nil
        end
        if item.components.stackable ~= nil then
            for slot = 1, container:GetNumSlots() do
                local existing = container.slots[slot]
                if container:itemtestfn(item, slot) and existing ~= nil
                    and item.components.stackable:CanStackWith(existing)
                    and not existing.components.stackable:IsFull() then
                    return slot
                end
            end
        end
        for slot = 1, container:GetNumSlots() do
            if container.slots[slot] == nil and container:itemtestfn(item, slot) then
                return slot
            end
        end
        return nil
    end

    inst:AddComponent("preserver")
    inst.components.preserver:SetPerishRateMultiplier(GetPerishRate)
    inst:DoPeriodicTask(5, RepairContents)

    inst.SetPreservationUnlocked = function(stomach, enabled)
        stomach._rimuru_preservation_unlocked = enabled == true
    end
    inst.SetFresheningUnlocked = function(stomach, enabled)
        stomach._rimuru_freshening_unlocked = enabled == true
    end
    inst.SetRepairUnlocked = function(stomach, enabled)
        stomach._rimuru_repair_unlocked = enabled == true
    end
    inst.OnSave = function(stomach)
        return {
            preservation_unlocked = stomach._rimuru_preservation_unlocked == true,
            freshening_unlocked = stomach._rimuru_freshening_unlocked == true,
            repair_unlocked = stomach._rimuru_repair_unlocked == true,
            rimuru_owner_userid = stomach._rimuru_owner_userid,
        }
    end
    inst.OnLoad = function(stomach, data)
        stomach._rimuru_preservation_unlocked = data ~= nil and data.preservation_unlocked == true
        stomach._rimuru_freshening_unlocked = data ~= nil and data.freshening_unlocked == true
        stomach._rimuru_repair_unlocked = data ~= nil and data.repair_unlocked == true
        stomach._rimuru_owner_userid = data ~= nil and data.rimuru_owner_userid or nil
    end

    MakeHauntableLaunch(inst)
    return inst
end

return Prefab("rimuru_stomach_space", fn, assets)
