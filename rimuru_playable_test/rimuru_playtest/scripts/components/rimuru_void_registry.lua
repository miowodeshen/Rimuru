local VoidLayout = require "rimuru_void_layout"

local RimuruVoidRegistry = Class(function(self, inst)
    self.inst = inst
    self.users = {}
end)

function RimuruVoidRegistry:GetSlot(userid)
    if userid == nil then return nil end
    if self.users[userid] ~= nil then return self.users[userid] end
    local used = {}
    for _, slot in pairs(self.users) do used[slot] = true end
    for slot = 1, 4 do
        if not used[slot] then
            self.users[userid] = slot
            return slot
        end
    end
    return nil
end

function RimuruVoidRegistry:OnSave()
    return { users = self.users }
end

function RimuruVoidRegistry:OnLoad(data)
    if data ~= nil and type(data.users) == "table" then
        self.users = data.users
    end
end

return RimuruVoidRegistry
