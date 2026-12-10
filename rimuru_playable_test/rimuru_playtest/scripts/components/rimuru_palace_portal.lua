local RimuruPalacePortal = Class(function(self, inst)
    self.inst = inst
    self.mode = "enter"
end)

function RimuruPalacePortal:SetMode(mode)
    self.mode = mode == "exit" and "exit" or "enter"
end

function RimuruPalacePortal:Use(doer)
    local traveller = doer ~= nil and doer.components.rimuru_palace_traveller or nil
    if traveller == nil then
        return false
    end
    if self.mode == "exit" then
        return traveller:ExitPalace()
    end
    return traveller:EnterPalace(self.inst)
end

return RimuruPalacePortal
