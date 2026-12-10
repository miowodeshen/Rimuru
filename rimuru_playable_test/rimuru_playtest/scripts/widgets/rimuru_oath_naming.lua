local L = require "rimuru_locale"
local Rules = require "rimuru_oath_defs"
local Screen = require "widgets/screen"
local Image = require "widgets/image"
local Text = require "widgets/text"
local TextEdit = require "widgets/textedit"
local TextButton = require "widgets/textbutton"

local PANEL_ATLAS = "images/rimuru_ui/oath_naming_panel.xml"
local PANEL_TEX = "oath_naming_panel.tex"

local RimuruOathNaming = Class(Screen, function(self, target_guid, target_name, cost, current_max)
    Screen._ctor(self, "RimuruOathNaming")
    self.target_guid = target_guid
    self.color = 1
    self.completed = false
    self:SetHAnchor(ANCHOR_MIDDLE)
    self:SetVAnchor(ANCHOR_MIDDLE)
    self:SetPosition(0, 0)
    require("widgets/rimuru_ui_layout").Install(self, 820, 547)

    self.panel = self:AddChild(Image(PANEL_ATLAS, PANEL_TEX))
    self.panel:ScaleToSize(820, 547)
    self.title = self:AddChild(Text(UIFONT, 38,
        L("告。请为魔物命名"), { .72, .92, 1, 1 }))
    self.title:SetPosition(0, 174)

    self.subject = self:AddChild(Text(BODYTEXTFONT, 26,
        L("目标：") .. (target_name or "?"), { .92, .95, 1, 1 }))
    self.subject:SetPosition(0, 115)
    self.cost = self:AddChild(Text(BODYTEXTFONT, 23,
        string.format(L("永久消耗 %d 魔素上限　当前上限 %d"),
            cost or 0, current_max or 0), { 1, .78, .42, 1 }))
    self.cost:SetPosition(0, 77)

    self.input_bg = self:AddChild(Image("images/global.xml", "square.tex"))
    self.input_bg:ScaleToSize(510, 54)
    self.input_bg:SetTint(.015, .055, .11, .9)
    self.input_bg:SetPosition(0, 25)
    self.edit = self:AddChild(TextEdit(BODYTEXTFONT, 29, ""))
    self.edit:SetPosition(0, 25)
    self.edit:SetRegionSize(480, 48)
    self.edit:SetTextLengthLimit(24)
    self.edit:SetForceEdit(true)
    self.edit:SetIdleTextColour(.96, .98, 1, 1)
    self.edit:SetEditTextColour(.96, .98, 1, 1)
    self.edit:SetEditCursorColour(.45, .9, 1, 1)
    self.edit:SetTextPrompt(L("在此输入名字"), { .55, .7, .8, 1 })
    self.default_focus = self.edit

    self.help = self:AddChild(Text(BODYTEXTFONT, 19,
        L("名字最多12个汉字或24个英文字母"), { .72, .82, .9, 1 }))
    self.help:SetPosition(0, -17)
    self.swatches = {}
    for i, color in ipairs(Rules.COLORS) do
        local chip = self:AddChild(TextButton())
        chip:SetText("●")
        chip:SetTextSize(38)
        chip:SetTextColour(color[1], color[2], color[3], 1)
        chip:SetPosition((i - 4.5) * 55, -68)
        chip:SetOnClick(function()
            self.color = i
            self.choice:SetString(L("已选颜色：") .. tostring(i))
            self.edit:SetEditing(true)
        end)
        table.insert(self.swatches, chip)
    end
    self.choice = self:AddChild(Text(BODYTEXTFONT, 19,
        L("已选颜色：1"), { .82, .92, 1, 1 }))
    self.choice:SetPosition(0, -109)

    self.confirm_bg = self:AddChild(Image("images/global.xml", "square.tex"))
    self.confirm_bg:ScaleToSize(174, 43)
    self.confirm_bg:SetTint(.12, .3, .43, .86)
    self.confirm_bg:SetPosition(-112, -161)
    self.confirm = self:AddChild(TextButton())
    self.confirm:SetText(L("立下誓约"))
    self.confirm:SetTextSize(27)
    self.confirm:SetPosition(-112, -161)
    self.confirm:SetOnClick(function()
        local name = Rules.CleanName(self.edit:GetLineEditString())
        if name == nil then
            self.status:SetString(L("告。名字无效，请重新输入。"))
            self.edit:SetEditing(true)
            return
        end
        SendModRPCToServer(MOD_RPC.rimuru_playtest.oath_name,
            self.target_guid, name, self.color)
        self.completed = true
        TheFrontEnd:PopScreen(self)
    end)

    self.cancel_bg = self:AddChild(Image("images/global.xml", "square.tex"))
    self.cancel_bg:ScaleToSize(174, 43)
    self.cancel_bg:SetTint(.11, .16, .24, .86)
    self.cancel_bg:SetPosition(112, -161)
    self.cancel = self:AddChild(TextButton())
    self.cancel:SetText(L("取消"))
    self.cancel:SetTextSize(27)
    self.cancel:SetPosition(112, -161)
    self.cancel:SetOnClick(function() self:Close() end)
    self.status = self:AddChild(Text(BODYTEXTFONT, 19, "", { 1, .56, .56, 1 }))
    self.status:SetPosition(0, -210)
end)

function RimuruOathNaming:OnBecomeActive()
    RimuruOathNaming._base.OnBecomeActive(self)
    self.edit:SetEditing(true)
end

function RimuruOathNaming:Close()
    TheFrontEnd:PopScreen(self)
end

function RimuruOathNaming:OnDestroy()
    if not self.completed then
        self.completed = true
        SendModRPCToServer(MOD_RPC.rimuru_playtest.oath_cancel)
    end
    RimuruOathNaming._base.OnDestroy(self)
end

function RimuruOathNaming:OnControl(control, down)
    if not down and control == CONTROL_CANCEL then
        self:Close()
        return true
    end
    return RimuruOathNaming._base.OnControl(self, control, down)
end

return RimuruOathNaming
