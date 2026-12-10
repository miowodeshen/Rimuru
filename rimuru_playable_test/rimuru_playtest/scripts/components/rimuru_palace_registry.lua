local RimuruPalaceRegistry = Class(function(self, inst)
    self.inst = inst
    self.ever_built = false
    self.remote = {}
end)

function RimuruPalaceRegistry:MarkBuilt()
    self.ever_built = true
end

function RimuruPalaceRegistry:CanBuild()
    if self.ever_built then return false end
    for _, state in pairs(self.remote) do
        if state.ever_built then return false end
    end
    for _, ent in pairs(Ents) do
        if ent:IsValid() and (ent.prefab == "rimuru_portable_house"
            or ent.prefab == "rimuru_portable_house_packed") then
            return false
        end
    end
    return true
end

function RimuruPalaceRegistry:SetRemoteState(shard_id, occupied, ever_built, has_entity)
    self.remote[tostring(shard_id)] = {
        occupied = occupied == true,
        ever_built = ever_built == true,
        has_entity = has_entity == true,
    }
    -- Once any shard has made the unique palace, keep that fact after a
    -- shard disconnects or the entrance is packed into a player's inventory.
    if ever_built then self.ever_built = true end
end

function RimuruPalaceRegistry:RemoteHasPalace()
    for shard_id in pairs(Shard_GetConnectedShards()) do
        local state = self.remote[tostring(shard_id)]
        if state == nil or state.has_entity then return true end
    end
    return false
end

function RimuruPalaceRegistry:HasOccupants()
    for _, player in ipairs(AllPlayers) do
        local traveller = player.components.rimuru_palace_traveller
        if traveller ~= nil and traveller.inside then return true end
    end
    local connected = Shard_GetConnectedShards()
    for shard_id in pairs(connected) do
        local state = self.remote[tostring(shard_id)]
        -- A newly connected shard has not yet reported its old room's
        -- occupants. Until it does, do not risk packing their only entrance.
        if state == nil or state.occupied then return true end
    end
    return false
end

function RimuruPalaceRegistry:OnSave()
    return { ever_built = self.ever_built }
end

function RimuruPalaceRegistry:OnLoad(data)
    self.ever_built = data ~= nil and data.ever_built == true
end

return RimuruPalaceRegistry
