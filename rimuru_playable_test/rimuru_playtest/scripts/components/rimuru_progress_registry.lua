-- Progress that belongs to a player in this world, rather than to the
-- disposable character entity replaced by a Celestial Portal swap.
local RimuruProgressRegistry = Class(function(self, inst)
    self.inst = inst
    self.by_user = {}
end)

local function Copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for key, entry in pairs(value) do
        result[Copy(key)] = Copy(entry)
    end
    return result
end

function RimuruProgressRegistry:Capture(player, userid)
    userid = userid or (player ~= nil and player.userid)
    if userid == nil or userid == "" or player == nil
        or player.prefab ~= "rimuru_playtest" then
        return false
    end
    local book = player.components.rimuru_abilitybook
    if book == nil then return false end
    local oath = player.components.rimuru_oathbook
    local vault = player.components.rimuru_oath_vault
    self.by_user[userid] = {
        ability = Copy(book:OnSave()),
        oath = oath ~= nil and Copy(oath:OnSave()) or nil,
        vault = vault ~= nil and Copy(vault:OnSave()) or nil,
    }
    return true
end

function RimuruProgressRegistry:Restore(player, userid)
    userid = userid or (player ~= nil and player.userid)
    local saved = userid ~= nil and self.by_user[userid] or nil
    if saved == nil or player == nil or player.prefab ~= "rimuru_playtest"
        or player.components.rimuru_abilitybook == nil then
        return false
    end
    -- Keep this backup for later swaps. OnLoad may migrate old data in place,
    -- so use an independent copy for the new character.
    player.components.rimuru_abilitybook:OnLoad(Copy(saved.ability or saved))
    if saved.oath ~= nil and player.components.rimuru_oathbook ~= nil then
        player.components.rimuru_oathbook:OnLoad(Copy(saved.oath))
    end
    if saved.vault ~= nil and player.components.rimuru_oath_vault ~= nil then
        player.components.rimuru_oath_vault:OnLoad(Copy(saved.vault))
    end
    return true
end

function RimuruProgressRegistry:OnSave()
    return { by_user = self.by_user }
end

function RimuruProgressRegistry:OnLoad(data)
    self.by_user = data ~= nil and type(data.by_user) == "table"
        and Copy(data.by_user) or {}
end

return RimuruProgressRegistry
