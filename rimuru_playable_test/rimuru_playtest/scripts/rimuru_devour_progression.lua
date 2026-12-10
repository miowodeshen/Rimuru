-- Keep native death handlers, SG loot and linked portals for progression targets.
local M = {}
M.NATIVE_DEATH = { minotaur = true, tentacle_pillar = true, stalker_atrium = true }
function M.Finish(target)
    if M.NATIVE_DEATH[target.prefab] then
        -- Do not spawn duplicate rewards or remove the body: native death owns it.
        target.components.health:Kill()
    else
        target:Remove()
    end
end
return M
