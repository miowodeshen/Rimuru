local ImageButton = require "widgets/imagebutton"
local Layout = require "widgets/rimuru_ui_layout"

-- Add immediately after the page background. Controls added later sit above it.
local function AddPageDragSurface(panel, width, height)
    local surface = panel:AddChild(ImageButton("images/ui.xml", "white.tex",
        "white.tex", "white.tex", "white.tex"))
    surface:ForceImageSize(width, height)
    surface:SetImageNormalColour(1, 1, 1, .01)
    surface:SetImageFocusColour(1, 1, 1, .01)
    surface.scale_on_focus = false
    surface.clickoffset = Vector3(0, 0, 0)
    surface.stopclicksound = true
    surface:SetControl(CONTROL_PRIMARY)
    local old_control = surface.OnControl
    surface.OnControl = function(button, control, down)
        -- Retained focus is not a mouse hit. Inventory slots and other buttons
        -- must keep their original input, even if several widgets have focus.
        if control == CONTROL_PRIMARY then
            local hit = TheInput:GetHUDEntityUnderMouse()
            local target = hit ~= nil and hit.widget or nil
            local belongs = false
            while target ~= nil do
                if target == button then belongs = true;break end
                if target == panel then belongs = true;break end
                if target.onclick ~= nil or target.num ~= nil and target.container ~= nil then
                    return false
                end
                target = target.parent
            end
            if not belongs then return false end
        end
        return old_control(button, control, down)
    end
    surface:SetOnDown(function()
        surface._drag_mouse = TheInput:GetScreenPosition()
        surface._drag_origin = Layout.BeginDrag(panel)
        TheFrontEnd:LockFocus(true)
    end)
    surface:SetWhileDown(function()
        if surface._drag_mouse == nil then return end
        local mouse = TheInput:GetScreenPosition()
        Layout.Drag(panel, surface._drag_origin,
            mouse.x - surface._drag_mouse.x, mouse.y - surface._drag_mouse.y)
    end)
    local function StopDrag()
        surface._drag_mouse = nil
        TheFrontEnd:LockFocus(false)
    end
    surface:SetOnClick(StopDrag)
    local old_lose_focus = surface.OnLoseFocus
    surface.OnLoseFocus = function(button, ...)
        if surface._drag_mouse ~= nil then StopDrag() end
        if old_lose_focus ~= nil then return old_lose_focus(button, ...) end
    end
    return surface
end

return AddPageDragSurface
