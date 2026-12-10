local L = require "rimuru_locale"
local VoidLayout = require "rimuru_void_layout"

local RimuruVoidTraveller = Class(function(self, inst)
    self.inst = inst
    self.inside = false
    self.slot = 0
    self.return_x = nil
    self.return_z = nil
    self._sanity_task = inst:DoPeriodicTask(1, function()
        if self.inside and inst.components.sanity ~= nil
            and inst.components.health ~= nil and not inst.components.health:IsDead() then
            inst.components.sanity:DoDelta(inst.components.sanity.max * .03)
        end
    end)
    inst:ListenForEvent("death", function() self:Exit() end)
end)

local function Teleport(inst, x, z)
    if inst.Physics ~= nil then inst.Physics:Teleport(x, 0, z)
    else inst.Transform:SetPosition(x, 0, z) end
    if inst.SnapCamera ~= nil then inst:SnapCamera() end
end

local function SetInside(self, value)
    self.inside = value
    if self.inst._rimuru_void_slot ~= nil then
        self.inst._rimuru_void_slot:set(value and self.slot or 0)
    end
end

function RimuruVoidTraveller:Enter()
    if self.inside then return self:Exit() end
    local registry = TheWorld.components.rimuru_void_registry
    self.slot = registry ~= nil and registry:GetSlot(self.inst.userid) or nil
    if self.slot == nil then return false, L("虚数空间已满。") end
    local x, _, z = self.inst.Transform:GetWorldPosition()
    self.return_x, self.return_z = x, z
    SetInside(self, true)
    local cx, cz = VoidLayout.Center(self.slot)
    Teleport(self.inst, cx, cz)
    if self.inst.components.talker ~= nil then
        self.inst.components.talker:Say(L("《告。已进入个人虚数空间。》"))
    end
    return true
end

function RimuruVoidTraveller:Exit()
    if not self.inside then return false end
    if self.inst.components.rimuru_oath_vault ~= nil then
        self.inst.components.rimuru_oath_vault:CloseAll()
    end
    SetInside(self, false)
    if self.return_x ~= nil and self.return_z ~= nil then
        Teleport(self.inst, self.return_x, self.return_z)
    end
    if self.inst.components.talker ~= nil then
        self.inst.components.talker:Say(L("《告。已返回原位置。》"))
    end
    return true
end

function RimuruVoidTraveller:OnSave()
    return { inside = self.inside, slot = self.slot,
        return_x = self.return_x, return_z = self.return_z }
end

function RimuruVoidTraveller:OnLoad(data)
    if data == nil then return end
    self.slot = data.slot or 0
    self.return_x, self.return_z = data.return_x, data.return_z
    -- A reconnect always returns to the location from which the player entered.
    SetInside(self, false)
    if data.inside and self.return_x ~= nil and self.return_z ~= nil then
        self.inst:DoTaskInTime(0, function(inst)
            if inst:IsValid() then Teleport(inst, self.return_x, self.return_z) end
        end)
    end
end

return RimuruVoidTraveller
