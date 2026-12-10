local L = require "rimuru_locale"
local Badge = require "widgets/badge"
local Image = require "widgets/image"
local Text = require "widgets/text"

local RimuruMagicBadge = Class(Badge, function(self, owner)
    Badge._ctor(self, nil, owner, { 0.18, 0.58, 1, 1 }, nil, nil, true, true)
    self:SetHAnchor(ANCHOR_RIGHT)
    self:SetVAnchor(ANCHOR_TOP)
    self:SetPosition(-115, -230, 0)
    require("widgets/rimuru_ui_layout").Install(self, 110, 115, {hud=true, h="right", v="top", bottom=-60, top=55})
    self.magicicon = self:AddChild(Image("images/rimuru_ui/magic.xml", "magic.tex"))
    self.magicicon:ScaleToSize(46, 46)
    self.magicicon:SetTint(1, 1, 1, .34)
    self.magicicon:SetClickable(false)
    self.num:SetSize(24)
    self.num:SetColour(1, 1, 1, 1)
    self.num:SetPosition(0, -40, 0)
    self.maxnum = self:AddChild(Text(BODYTEXTFONT, 25, "", {1, 1, 1, 1}))
    self.maxnum:SetPosition(0, 1, 0)
    self.maxnum:SetClickable(false)
    self.num:MoveToFront()
    self.maxnum:MoveToFront()
    self:SetTooltip(L("用于释放魔法"))
    self:StartUpdating()
end)

function RimuruMagicBadge:EndDrag()
    if self._drag_handler ~= nil then
        self._drag_handler:Remove()
        self._drag_handler = nil
    end
    if self._drag_control_handler ~= nil then
        self._drag_control_handler:Remove()
        self._drag_control_handler = nil
    end
    self._drag_origin = nil
    self._drag_mouse = nil
end

function RimuruMagicBadge:OnControl(control, down)
    if control == CONTROL_ACCEPT then
        if down and self._drag_handler == nil then
            self._drag_origin = require("widgets/rimuru_ui_layout").BeginDrag(self)
            self._drag_mouse = TheInput:GetScreenPosition()
            self._drag_handler = TheInput:AddMoveHandler(function(x, y)
                if self._drag_origin ~= nil then
                    require("widgets/rimuru_ui_layout").Drag(self, self._drag_origin,
                        x - self._drag_mouse.x, y - self._drag_mouse.y)
                end
            end)
            self._drag_control_handler = TheInput:AddGeneralControlHandler(function(released_control, released_down)
                if released_control == CONTROL_PRIMARY and not released_down then self:EndDrag() end
            end)
        elseif not down then
            self:EndDrag()
        end
        return true
    end
    return RimuruMagicBadge._base.OnControl(self, control, down)
end

function RimuruMagicBadge:OnHide()
    self:EndDrag()
    RimuruMagicBadge._base.OnHide(self)
end

function RimuruMagicBadge:OnUpdate(_dt)
    local value = self.owner._rimuru_magic ~= nil and self.owner._rimuru_magic:value() or 0
    local max = self.owner._rimuru_max_magic ~= nil and self.owner._rimuru_max_magic:value() or 100
    self:SetPercent(max > 0 and value / max or 0, max)
    -- Badge:SetPercent 会更新数字；每帧把数字重新置顶，避免自定义图标
    -- 或填充层在分辨率缩放/悬停刷新后遮住它。
    self.num:SetString(tostring(math.floor(value + .5)))
    self.num:Show()
    self.maxnum:SetString(tostring(math.floor(max + .5)))
    self.num:MoveToFront()
    self.maxnum:MoveToFront()
end

return RimuruMagicBadge
