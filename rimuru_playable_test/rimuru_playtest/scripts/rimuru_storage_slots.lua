-- Specific-slot containers normally pick the first permitted slot, even when
-- occupied. The stomach has a reserved sword slot and capacity-locked slots,
-- so keep native GiveItem/transfer RPCs and supply a usable specific slot.
local M = {}

local function Stackable(item, server)
    local parts = server and item.components or item.replica
    return parts ~= nil and parts.stackable or nil
end

function M.Install(container, server)
    if container == nil or container._rimuru_storage_slots then return end
    container._rimuru_storage_slots = true
    container.GetSpecificSlotForItem = function(self, item)
        if item == nil or not self.usespecificslotsforitems then return nil end
        local empty = nil
        local stackable = Stackable(item, server)
        for slot = 1, self:GetNumSlots() do
            if self:CanTakeItemInSlot(item, slot) then
                local existing = self:GetItemInSlot(slot)
                if existing == nil then
                    empty = empty or slot
                elseif stackable ~= nil and self:AcceptsStacks() then
                    local existing_stack = Stackable(existing, server)
                    if existing_stack ~= nil and stackable:CanStackWith(existing)
                        and not existing_stack:IsFull() then
                        return slot
                    end
                end
            end
        end
        return empty
    end
end

return M
