local L = require "rimuru_locale"

return function(screen, control, down)
    local owner = screen.owner
    if owner == nil or not owner._rimuru_teleport_map_pending then return false end
    if not down and (control == CONTROL_MAP or control == CONTROL_CANCEL) then
        owner._rimuru_teleport_map_pending = nil
        return false
    end
    if control ~= CONTROL_SECONDARY or not down then return false end
    local x, _, z = screen:GetWorldPositionAtCursor()
    if owner:CanSeePointOnMiniMap(x, 0, z) then
        owner._rimuru_teleport_map_pending = nil
        SendModRPCToServer(MOD_RPC.rimuru_playtest.cast_magic,
            "rimuru_teleport", x, z)
        TheFrontEnd:PopScreen()
    elseif owner.components ~= nil and owner.components.talker ~= nil then
        owner.components.talker:Say(L("《告。请选择已探索的地点。》"))
    end
    return true
end
