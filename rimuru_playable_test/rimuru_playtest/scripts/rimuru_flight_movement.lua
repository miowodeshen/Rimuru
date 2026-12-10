-- Airborne movement keeps equipment/ability speed, but ignores ground modifiers.
local M = {}
function M.SetGroundModifiers(inst, active)
    local locomotor = inst.components and inst.components.locomotor
    if locomotor == nil then return end
    if active then
        if locomotor._rimuru_flight_ground_enabled == nil then
            locomotor._rimuru_flight_ground_enabled = locomotor.enablegroundspeedmultiplier ~= false
        end
        locomotor:EnableGroundSpeedMultiplier(false)
    elseif locomotor._rimuru_flight_ground_enabled ~= nil then
        local enabled = locomotor._rimuru_flight_ground_enabled
        locomotor._rimuru_flight_ground_enabled = nil
        locomotor:EnableGroundSpeedMultiplier(enabled)
        if enabled then
            -- Same tile after landing still needs its native road/creep rule.
            locomotor:UpdateGroundSpeedMultiplier()
        end
    end
end
return M
