local Rules = require "rimuru_oath_defs"

local function Refresh(inst)
    local color = Rules.COLORS[inst._color:value()] or Rules.COLORS[1]
    inst.Label:SetText(inst._name:value())
    inst.Label:SetColour(color[1], color[2], color[3])
end

local function SetOathName(inst, name, color)
    inst._name:set(name)
    inst._color:set(color)
    Refresh(inst)
end

local function fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddNetwork()
    inst.entity:AddLabel()
    inst.Label:SetFont(DEFAULTFONT)
    inst.Label:SetFontSize(32)
    inst.Label:SetWorldOffset(0, 2.5, 0)
    inst.Label:Enable(true)
    inst:AddTag("FX")
    inst:AddTag("NOCLICK")
    inst._name = net_string(inst.GUID, "rimuru_oath.name", "rimuru_oath_name_dirty")
    inst._color = net_tinybyte(inst.GUID, "rimuru_oath.color", "rimuru_oath_name_dirty")
    inst:ListenForEvent("rimuru_oath_name_dirty", Refresh)
    inst.entity:SetPristine()
    if not TheWorld.ismastersim then return inst end
    inst.persists = false
    inst.SetOathName = SetOathName
    return inst
end

return Prefab("rimuru_oath_name_fx", fn)
