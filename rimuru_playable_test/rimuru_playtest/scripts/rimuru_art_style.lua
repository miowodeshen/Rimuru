local M = {}

function M.Apply(inst, style, mode)
    if require("rimuru_flight_art").IsRiding(inst) then return end
    local ghost = mode == "ghost_skin" or (mode == nil and inst:HasTag("playerghost"))
    if not ghost and style == "newart" and require("rimuru_flight_art").Active(inst) then
        inst.AnimState:SetSkin("rimuru_flight", "rimuru_flight")
        inst.AnimState:SetBank(inst._rimuru_flight_bank or "rimuru_flight")
        inst.AnimState:SetBuild("rimuru_flight")
        inst._rimuru_flight_art_active = true
        return
    end
    inst._rimuru_flight_art_active = false
    if not ghost and style == "newart" then inst.AnimState:SetSkin("rimuru_newart", "rimuru_newart") end
    inst.AnimState:SetBank(ghost and "ghost" or style == "newart" and "rimuru_newart" or "wilson")
    inst.AnimState:SetBuild(ghost and "ghost_rimuru_playtest_build"
        or style == "newart" and "rimuru_newart" or "rimuru_playtest")
    if not ghost and style == "newart" then require("rimuru_flight_art").Refresh(inst, true) end
end

function M.Install(inst, style)
    -- Original art follows the unmodified native player/skinner lifecycle.
    if style ~= "newart" then return end
    local skinner = inst.components.skinner
    if skinner == nil or skinner._rimuru_art_installed then return end
    skinner._rimuru_art_installed = true
    local SetSkinMode = skinner.SetSkinMode
    skinner.SetSkinMode = function(self, mode, default_build)
        SetSkinMode(self, mode, default_build)
        M.Apply(inst, style, self.skintype)
    end
    M.Apply(inst, style, skinner.skintype)
end

return M
