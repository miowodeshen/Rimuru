-- Keep our page controls ahead of HUD-level container dragging handlers.
local M = {}
function M.Route(hud, env, control, down)
    if env.TheInput:ControllerAttached() or not (control == env.CONTROL_PRIMARY
        or control == env.CONTROL_ACCEPT and env.TheFrontEnd.isprimary) then return false end
    -- Keyboard/retained focus can still point at a page button while holding
    -- an inventory item. Only intercept an actual mouse hit on that button.
    local hit = env.TheInput:GetHUDEntityUnderMouse()
    local focus = hit ~= nil and hit.widget or nil
    while focus ~= nil do
        if focus._rimuru_stomach_page_control and focus:IsVisible() and focus.enabled ~= false then
            return focus:OnControl(control, down) == true
        end
        focus = focus.parent
    end
    return false
end
function M.Install(env)
    env.AddClassPostConstruct("screens/playerhud", function(hud)
        -- Capture the completed HUD wrapper chain, irrespective of mod load order.
        hud.inst:DoTaskInTime(0, function()
            if not hud.inst:IsValid() or hud._rimuru_page_input_installed then return end
            hud._rimuru_page_input_installed = true
            local old = hud.OnControl
            hud.OnControl = function(self, control, down, ...)
                if M.Route(self, env, control, down) then return true end
                return old(self, control, down, ...)
            end
        end)
    end)
end
return M
