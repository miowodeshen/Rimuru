local L = require "rimuru_locale"
local Widget = require "widgets/widget"
local Image = require "widgets/image"
local Text = require "widgets/text"
local TextButton = require "widgets/textbutton"

local RimuruDebugPanel = Class(Widget, function(self, owner, palace_callbacks)
    Widget._ctor(self, "RimuruDebugPanel")
    self.owner = owner
    self:SetHAnchor(ANCHOR_MIDDLE)
    self:SetVAnchor(ANCHOR_MIDDLE)
    require("widgets/rimuru_ui_layout").Install(self, 760, 720)

    self.bg = self:AddChild(Image("images/global.xml", "square.tex"))
    self.bg:SetTint(.025, .035, .05, .96)
    self.bg:ScaleToSize(720, 700)

    self.title = self:AddChild(Text(UIFONT, 34, L("利姆鲁测试控制台"), {.55, .9, 1, 1}))
    self.title:SetPosition(0, 305)
    self.hint = self:AddChild(Text(BODYTEXTFONT, 18, L("聊天输入栏键入 rim（无需发送）｜ESC 或右上角关闭"), {.65, .72, .8, 1}))
    self.hint:SetPosition(0, 272)

    self.close = self:AddChild(TextButton())
    self.close:SetText(L("关闭 ×"))
    self.close:SetTextSize(22)
    self.close:SetPosition(292, 305)
    self.close:SetOnClick(function() self:Hide() end)

    local function Send(action, value)
        SendModRPCToServer(MOD_RPC.rimuru_playtest.local_debug, action, value or "")
    end
    local function AddButton(label, column, row, action, value)
        local button = self:AddChild(TextButton())
        button:SetText(label)
        button:SetTextSize(24)
        button:SetPosition(-225 + column * 225, 212 - row * 58)
        button:SetOnClick(function() Send(action, value) end)
        return button
    end
    local function AddLocalButton(label, column, row, fn)
        local button = self:AddChild(TextButton())
        button:SetText(label)
        button:SetTextSize(22)
        button:SetPosition(-225 + column * 225, 212 - row * 58)
        button:SetOnClick(fn)
        return button
    end

    AddButton(L("湿浆果 ×5"), 0, 0, "wet_berries")
    AddButton(L("湿肉 ×5"), 1, 0, "wet_meat")
    AddButton(L("湿木头 ×5"), 2, 0, "wet_log")
    AddButton(L("齿轮 ×5"), 0, 1, "gears")
    AddButton(L("降温 20℃"), 1, 1, "temp", "-20")
    AddButton(L("升温 20℃"), 2, 1, "temp", "20")
    AddButton(L("下一时段"), 0, 2, "next_phase")
    AddButton(L("切到白天"), 1, 2, "set_phase", "day")
    AddButton(L("切到夜晚"), 2, 2, "set_phase", "night")
    AddButton(L("残血巨鹿"), 0, 3, "boss", "deerclops")
    AddButton(L("残血熊獾"), 1, 3, "boss", "bearger")
    AddButton(L("残血龙蝇"), 2, 3, "boss", "dragonfly")
    AddButton(L("残血蜂后"), 0, 4, "boss", "beequeen")
    AddButton(L("残血克劳斯"), 1, 4, "boss", "klaus")
    AddButton(L("恢复全部"), 2, 4, "restore")

    AddLocalButton(L("标定左边界"), 0, 5, function()
        palace_callbacks.start("left")
    end)
    AddLocalButton(L("标定右边界"), 1, 5, function()
        palace_callbacks.start("right")
    end)
    AddLocalButton(L("标定上边界"), 2, 5, function()
        palace_callbacks.start("top")
    end)
    AddLocalButton(L("标定下边界"), 0, 6, function()
        palace_callbacks.start("bottom")
    end)
    AddLocalButton(L("显示/隐藏碰撞线"), 1, 6, function()
        palace_callbacks.toggle_preview()
    end)
    AddLocalButton(L("输出精确坐标"), 2, 6, function()
        palace_callbacks.report()
    end)

    self.palace_status = self:AddChild(Text(BODYTEXTFONT, 19,
        L("寝宫碰撞：视觉左 -14.952｜视觉右 14.951｜视觉上 -7.759｜视觉下 12.018"),
        {.95, .72, .35, 1}))
    self.palace_status:SetPosition(0, -287)
end)

function RimuruDebugPanel:SetPalaceStatus(text)
    self.palace_status:SetString(L("寝宫碰撞：") .. text)
end

function RimuruDebugPanel:Toggle()
    if self.shown then self:Hide() else self:Show() self:MoveToFront() end
end

function RimuruDebugPanel:OnControl(control, down)
    if RimuruDebugPanel._base.OnControl(self, control, down) then return true end
    if not down and control == CONTROL_CANCEL then
        self:Hide()
        return true
    end
end

return RimuruDebugPanel
