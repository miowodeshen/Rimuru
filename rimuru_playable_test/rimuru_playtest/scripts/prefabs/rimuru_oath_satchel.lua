local function OnReplicated(inst)
    if inst.replica.container ~= nil then
        inst.replica.container:WidgetSetup("rimuru_oath_satchel")
    end
end

local function fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddNetwork()
    inst:AddTag("NOCLICK")
    inst:AddTag("NOBLOCK")
    inst:AddTag("rimuru_oath_satchel")
    inst.OnEntityReplicated = OnReplicated
    inst.entity:SetPristine()
    inst.persists = false
    if not TheWorld.ismastersim then return inst end
    inst:AddComponent("container")
    inst.components.container:WidgetSetup("rimuru_oath_satchel")
    return inst
end

return Prefab("rimuru_oath_satchel", fn)
