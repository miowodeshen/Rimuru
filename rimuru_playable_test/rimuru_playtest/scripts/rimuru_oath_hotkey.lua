local M = {}
function M.Toggle(player, canuse)
    if player == nil or player.prefab ~= "rimuru_playtest" then return false end
    local active = TheFrontEnd:GetActiveScreen()
    local panel = player._rimuru_oath_management_screen
    if panel ~= nil then
        if active ~= panel or (panel.search and panel.search.editing) then return false end
        panel:Close()
        return true
    end
    -- Modal screens (chat, console, map, wardrobe) must keep keyboard input.
    if active == nil or active.name ~= "HUD" or not canuse() then return false end
    local controls = player.HUD and player.HUD.controls
    local wheel = controls and controls.rimuru_magicwheel
    if wheel == nil then return false end
    wheel:OpenManagement()
    return true
end
return M
