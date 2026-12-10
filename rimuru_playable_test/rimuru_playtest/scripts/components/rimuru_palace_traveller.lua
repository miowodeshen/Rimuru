local PalaceLayout = require "rimuru_palace_layout"

local function GetRoomCenter()
    local width, height = TheWorld.Map:GetSize()
    return width * 2 - 32, height * 2 - 32
end

local RimuruPalaceTraveller = Class(function(self, inst)
    self.inst = inst
    self.inside = false
    self.return_x = nil
    self.return_z = nil
    -- Kept only for 0.18.50 saves made in the shared Master room. New visits
    -- always begin and end in the current shard.
    self.return_shard = nil
end)

local function SetNetworkState(self, inside)
    self.inside = inside == true
    if self.inst._rimuru_in_palace ~= nil then
        self.inst._rimuru_in_palace:set(self.inside)
    end
    local book = self.inst.components.rimuru_abilitybook
    if book ~= nil then
        book:RefreshNightVisionEffect()
    end
end

local function TeleportPlayer(player, x, z)
    if player.Physics ~= nil then
        player.Physics:Teleport(x, 0, z)
    else
        player.Transform:SetPosition(x, 0, z)
    end
    if player.SnapCamera ~= nil then
        player:SnapCamera()
    end
end

local function DropHostileTargets(player, x, z)
    for _, ent in ipairs(TheSim:FindEntities(x, 0, z, 28, { "_combat" })) do
        if ent.components.combat ~= nil and ent.components.combat:TargetIs(player) then
            ent.components.combat:DropTarget()
        end
    end
end

local function IsPhysicallyInsidePalace(player)
    local room_x, room_z = GetRoomCenter()
    local x, _, z = player.Transform:GetWorldPosition()
    return math.abs(x - (room_x + PalaceLayout.ART_OFFSET_X)) <= 45
        and math.abs(z - room_z) <= 40
end

function RimuruPalaceTraveller:EnterPalace(house)
    if house == nil or not house:IsValid() then
        return false
    end
    -- Console teleport and some admin mods move the player without using the
    -- palace exit.  Recover from that stale flag instead of leaving the
    -- visible entrance action permanently unable to execute.
    if self.inside then
        if IsPhysicallyInsidePalace(self.inst) then
            return false
        end
        SetNetworkState(self, false)
    end
    local x, _, z = house.Transform:GetWorldPosition()
    self.return_x = x
    self.return_z = z - 3.4
    self.return_shard = TheShard:GetShardId()
    DropHostileTargets(self.inst, x, z)
    SetNetworkState(self, true)
    local room_x, room_z = GetRoomCenter()
    local entry_x, entry_z = PalaceLayout.GetVisualBottomCenter(
        PalaceLayout.DEFAULT_BOUNDS, 2.5)
    TeleportPlayer(self.inst,
        room_x + PalaceLayout.ART_OFFSET_X + entry_x, room_z + entry_z)
    return true
end

function RimuruPalaceTraveller:ExitPalace()
    if not self.inside then
        return false
    end
    local x = self.return_x
    local z = self.return_z
    if x == nil or z == nil then
        local portal = TheSim:FindFirstEntityWithTag("multiplayer_portal")
        if portal ~= nil then
            x, _, z = portal.Transform:GetWorldPosition()
        else
            x, z = 0, 0
        end
    end
    local return_shard = self.return_shard
    -- One-time compatibility for a 0.18.50 player saved inside the Master
    -- room after entering from the Caves. New visits never use migration.
    if return_shard ~= nil
        and return_shard ~= TheShard:GetShardId() then
        if not Shard_IsWorldAvailable(return_shard) then
            return false
        end
        SetNetworkState(self, false)
        TheWorld:PushEvent("ms_playerdespawnandmigrate", {
            player = self.inst, portalid = nil, worldid = return_shard,
            x = x, y = 0, z = z,
        })
        return true
    end
    SetNetworkState(self, false)
    TeleportPlayer(self.inst, x, z)
    return true
end

function RimuruPalaceTraveller:OnSave()
    return {
        inside = self.inside,
        return_x = self.return_x,
        return_z = self.return_z,
        return_shard = self.return_shard,
    }
end

function RimuruPalaceTraveller:OnLoad(data)
    if data == nil then
        return
    end
    self.return_x = data.return_x
    self.return_z = data.return_z
    self.return_shard = data.return_shard or TheShard:GetShardId()
    SetNetworkState(self, data.inside == true)
    if self.inside then
        self.inst:DoTaskInTime(0, function(inst)
            local room_x, room_z = GetRoomCenter()
            local x, _, z = inst.Transform:GetWorldPosition()
            if math.abs(x - room_x) > 20 or math.abs(z - room_z) > 24 then
                local entry_x, entry_z = PalaceLayout.GetVisualBottomCenter(
                    PalaceLayout.DEFAULT_BOUNDS, 2.5)
                TeleportPlayer(inst,
                    room_x + PalaceLayout.ART_OFFSET_X + entry_x, room_z + entry_z)
            end
        end)
    end
end

return RimuruPalaceTraveller
