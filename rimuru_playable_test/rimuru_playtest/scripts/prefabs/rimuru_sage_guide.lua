local assets = {
    Asset("ANIM", "anim/rimuru_sage_guide.zip"),
    Asset("ATLAS", "images/inventoryimages/rimuru_sage_guide.xml"),
    Asset("IMAGE", "images/inventoryimages/rimuru_sage_guide.tex"),
}

local function OnPutInInventory(inst, owner)
    if inst._rimuru_owner_userid == nil and owner ~= nil and owner:HasTag("rimuru") then
        inst._rimuru_owner_userid = owner.userid
    end
end

local function fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()

    MakeInventoryPhysics(inst)
    MakeInventoryFloatable(inst, "med", nil, .75)

    inst.AnimState:SetBank("rimuru_sage_guide")
    inst.AnimState:SetBuild("rimuru_sage_guide")
    inst.AnimState:PlayAnimation("idle")
    inst.AnimState:SetScale(.72, .72)

    inst:AddTag("book")
    -- READ action is collected on clients from this pristine tag.  The server
    -- component below performs the actual callback.
    inst:AddTag("simplebook")
    inst:AddTag("nosteal")
    inst:AddTag("rimuru_sage_guide")

    inst.entity:SetPristine()
    if not TheWorld.ismastersim then
        return inst
    end

    inst:AddComponent("inventoryitem")
    inst.components.inventoryitem.imagename = "rimuru_sage_guide"
    inst.components.inventoryitem.atlasname = "images/inventoryimages/rimuru_sage_guide.xml"
    inst.components.inventoryitem.keepondeath = true
    inst.components.inventoryitem:SetOnPutInInventoryFn(OnPutInInventory)

    inst:AddComponent("inspectable")
    inst:AddComponent("simplebook")
    inst.components.simplebook.onreadfn = function(_book, reader)
        if reader ~= nil and reader._rimuru_open_guide ~= nil then
            reader._rimuru_open_guide:push()
        end
    end
    inst.OnSave = function(guide)
        return { rimuru_owner_userid = guide._rimuru_owner_userid }
    end
    inst.OnLoad = function(guide, data)
        guide._rimuru_owner_userid = data ~= nil and data.rimuru_owner_userid or nil
    end
    MakeHauntableLaunch(inst)
    return inst
end

return Prefab("rimuru_sage_guide", fn, assets)
