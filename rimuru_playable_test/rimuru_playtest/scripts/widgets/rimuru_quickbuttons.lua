local L = require "rimuru_locale"
local Widget = require "widgets/widget"
local ImageButton = require "widgets/imagebutton"
local TextButton = require "widgets/textbutton"

local RimuruQuickButtons = Class(Widget, function(self, owner)
    Widget._ctor(self, "RimuruQuickButtons")
    self.owner = owner
    self:SetHAnchor(ANCHOR_LEFT)
    self:SetVAnchor(ANCHOR_BOTTOM)
    -- Keep the shortcuts above the inventory bar.  The whole strip is hidden
    -- while the vanilla crafting menu is open (see OnUpdate below).
    self:SetPosition(95, 118, 0)
    require("widgets/rimuru_ui_layout").Install(self, 382, 86, {hud=true, h="left", v="bottom", left=-43, right=339, bottom=-43, top=43})

    local function AddButton(name, label, x, onclick)
        local atlas = "images/rimuru_ui/" .. name .. ".xml"
        local texture = name .. ".tex"
        local button = self:AddChild(ImageButton(atlas, texture, texture, texture, texture))
        button:SetPosition(x, 0, 0)
        button:ForceImageSize(78, 78)
        button.scale_on_focus = false
        button:SetOnGainFocus(function() button.image:ScaleToSize(86, 86) end)
        button:SetOnLoseFocus(function() button.image:ScaleToSize(78, 78) end)
        button:SetHoverText(label, { offset_y = 50 })
        button:SetOnClick(onclick)
        return button
    end

    self.sage = AddButton("sage", L("大贤者"), 0, function()
        local panel = owner.HUD ~= nil and owner.HUD.controls ~= nil
            and owner.HUD.controls.rimuru_sagepanel or nil
        if panel ~= nil then panel:Toggle() end
    end)
    self.flight = AddButton("flight", L("飞行"), 74, function()
        SendModRPCToServer(MOD_RPC.rimuru_playtest.toggle_flight)
    end)
    self.mimic = AddButton("mimic", L("拟态"), 148, function()
        local wheel = owner.HUD ~= nil and owner.HUD.controls ~= nil
            and owner.HUD.controls.rimuru_mimicwheel or nil
        if wheel ~= nil then
            if wheel.shown then wheel:Hide() else wheel:Refresh() wheel:Show() end
        end
    end)
    self.magic = AddButton("magic", L("魔法"), 222, function()
        local wheel = owner.HUD ~= nil and owner.HUD.controls ~= nil
            and owner.HUD.controls.rimuru_magicwheel or nil
        if wheel ~= nil then wheel:Toggle() end
    end)

    self.ui_settings=self:AddChild(TextButton())
    self.ui_settings:SetText("UI");self.ui_settings:SetTextSize(24)
    self.ui_settings:SetPosition(296,0)
    self.ui_settings:SetHoverText(L("调整界面大小、重置位置"))
    self.ui_settings:SetOnClick(function()
        TheFrontEnd:PushScreen(require("widgets/rimuru_ui_settings")())
    end)
    self:StartUpdating()
end)

function RimuruQuickButtons:OnUpdate(_dt)
    local hud = self.owner ~= nil and self.owner.HUD or nil
    local crafting_open = hud ~= nil and hud.IsCraftingOpen ~= nil and hud:IsCraftingOpen()
    if self.owner ~= nil and self.owner.prefab == "rimuru_playtest"
        and not self.owner:HasTag("playerghost") and not crafting_open then
        if not self.shown then self:Show() end
    elseif self.shown then
        self:Hide()
    end
end

return RimuruQuickButtons
