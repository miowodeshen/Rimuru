local assets = {}

local function OnReplicated(inst)
    if inst.replica.container ~= nil then
        inst.replica.container:WidgetSetup("rimuru_oath_vault_page")
    end
end

local function FresheningRate(inst, item)
    return item ~= nil and item.components ~= nil
        and item.components.edible ~= nil and -1 or 1
end

local function fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddNetwork()
    inst:AddTag("NOCLICK")
    inst:AddTag("NOBLOCK")
    inst:AddTag("rimuru_oath_vault_page")
    inst._rimuru_vault_index = net_tinybyte(inst.GUID, "rimuru.vault_index")
    inst.OnEntityReplicated = OnReplicated
    inst.entity:SetPristine()
    inst.persists = false -- Serialized only by the owning player's vault.
    if not TheWorld.ismastersim then return inst end
    inst:AddComponent("container")
    inst.components.container:WidgetSetup("rimuru_oath_vault_page")
    -- This hidden page follows its owner; it is not a ground chest whose
    -- visibility/distance can drive closing. The vault owns its lifecycle.
    inst.components.container.skipautoclose = true
    inst:AddComponent("preserver")
    inst.components.preserver:SetPerishRateMultiplier(FresheningRate)
    return inst
end

return Prefab("rimuru_oath_vault_page", fn, assets)
