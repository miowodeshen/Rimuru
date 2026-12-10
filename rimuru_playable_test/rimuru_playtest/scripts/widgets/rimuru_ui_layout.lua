-- Root layout is controlled once, in physical screen pixels. In DST,
-- proportional mode owns GetScale and overrides manual SetScale; do not mix them.
local Preferences = require("rimuru_ui_preferences")
local M = {}
local registered = setmetatable({}, {__mode="k"})

local function Viewport()
    local w, h = TheSim:GetScreenSize()
    if w <= 0 or h <= 0 then return end
    return w, h, math.min(w / 1920, h / 1080)
end
local function ParentScale(widget)
    -- Native GetScale already includes automatic scale. Never multiply another
    -- resolution ratio into this value (the 0.18.91 regression).
    local s = widget.parent ~= nil and widget.parent:GetScale() or nil
    return s ~= nil and s.x or 1, s ~= nil and s.y or 1
end
local function Anchor(c, w, h)
    return c.h == "left" and 0 or c.h == "right" and w or w / 2,
        c.v == "bottom" and 0 or c.v == "top" and h or h / 2
end
local function Base(c, w, h, scale)
    if c.hud then return c.base_x * scale, c.base_y * scale end
    return 0, 0
end
local function Place(widget, x, y)
    local sx, sy = ParentScale(widget)
    if sx <= 0 or sy <= 0 then return end
    local world, pos = widget:GetWorldPosition(), widget:GetPosition()
    -- GetWorldPosition excludes the render anchor, but already contains parent
    -- translation and scale. Solve the local position from this measured value.
    widget:SetPosition(pos.x + (x - world.x) / sx, pos.y + (y - world.y) / sy, pos.z)
end
function M.ClampPosition(widget, x, y)
    local c = widget._rimuru_layout
    if c == nil then return x, y end -- preserve native container layout
    local w, h = Viewport()
    if w == nil then return x, y end
    local ox, oy = Anchor(c, w, h)
    local s = widget:GetScale()
    local margin = math.max(12, math.min(w / 1920, h / 1080) * 12)
    local left, right = (c.left or -c.width / 2) * s.x, (c.right or c.width / 2) * s.x
    local bottom, top = (c.bottom or -c.height / 2) * s.y, (c.top or c.height / 2) * s.y
    local minx, maxx = margin - ox - left, w - ox - margin - right
    local miny, maxy = margin - oy - bottom, h - oy - margin - top
    return math.max(minx, math.min(maxx, x)), math.max(miny, math.min(maxy, y))
end
function M.Refresh(widget)
    local w, h, reference = Viewport()
    if w == nil then return end
    local sx, sy = ParentScale(widget)
    if sx <= 0 or sy <= 0 then return end
    local c = widget._rimuru_layout
    local preferred
    if c.hud then
        preferred = math.min(w / RESOLUTION_X, h / RESOLUTION_Y, MAX_HUD_SCALE)
            * TheFrontEnd:GetHUDScale() * Preferences.Get("hud")
    else
        preferred = reference * (c.settings and 1 or Preferences.Get("panel"))
    end
    local scale = math.min(preferred, w * .86 / c.width, h * (c.hud and .9 or .76) / c.height)
    scale = math.max(.01, scale)
    widget:SetScale(scale / sx, scale / sy, 1)
    local x, y = Base(c, w, h, scale)
    x, y = M.ClampPosition(widget, x + (c.drag_x or 0) * reference, y + (c.drag_y or 0) * reference)
    Place(widget, x, y)
end
function M.Install(widget, width, height, config)
    if widget._rimuru_layout ~= nil then return end
    config = config or {}
    config.width, config.height = width, height
    local pos = widget:GetPosition()
    config.base_x, config.base_y = pos.x, pos.y
    widget._rimuru_layout = config
    registered[widget] = true
    local kill = widget.Kill
    widget.Kill = function(self, ...)
        registered[self] = nil
        return kill(self, ...)
    end
    -- Native automatic scaling must not overwrite this root's explicit scale.
    widget:SetScaleMode(SCALEMODE_NONE)
    local show = widget.OnShow
    widget.OnShow = function(self, ...)
        M.Refresh(self)
        if show ~= nil then return show(self, ...) end
    end
    M.Refresh(widget)
    widget.inst:DoPeriodicTask(.25, function() M.Refresh(widget) end)
end
function M.BeginDrag(widget) return widget:GetWorldPosition() end
function M.Drag(widget, origin, dx, dy)
    local w, h, reference = Viewport()
    if w == nil then return end
    local x, y = M.ClampPosition(widget, origin.x + dx, origin.y + dy)
    Place(widget, x, y)
    local c = widget._rimuru_layout
    if c ~= nil then
        local scale = widget:GetScale().x
        local bx, by = Base(c, w, h, scale)
        c.drag_x, c.drag_y = (x - bx) / reference, (y - by) / reference
    end
end
function M.ScreenToLocal(widget, x, y)
    local w, h = Viewport()
    if w == nil then return 0, 0 end
    local ox, oy = Anchor(widget._rimuru_layout, w, h)
    local pos, scale = widget:GetWorldPosition(), widget:GetScale()
    if scale.x <= 0 or scale.y <= 0 then return 0, 0 end
    return (x - ox - pos.x) / scale.x, (y - oy - pos.y) / scale.y
end
function M.RefreshAll()
    for widget in pairs(registered) do M.Refresh(widget) end
end
function M.ResetPositions()
    for widget in pairs(registered) do
        widget._rimuru_layout.drag_x, widget._rimuru_layout.drag_y = nil, nil
        M.Refresh(widget)
    end
end
return M
