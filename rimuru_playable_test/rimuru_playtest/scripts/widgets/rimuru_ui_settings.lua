local Screen = require("widgets/screen")
local Image = require("widgets/image")
local Text = require("widgets/text")
local TextButton = require("widgets/textbutton")
local Preferences = require("rimuru_ui_preferences")
local Layout = require("widgets/rimuru_ui_layout")
local function L(zh, en) return TUNING.RIMURU_LANGUAGE == "en" and en or zh end

local Settings = Class(Screen, function(self)
    Screen._ctor(self, "RimuruUISettings")
    self:SetHAnchor(ANCHOR_MIDDLE);self:SetVAnchor(ANCHOR_MIDDLE)
    Layout.Install(self, 680, 420, {settings=true})
    self.bg = self:AddChild(Image("images/global.xml", "square.tex"))
    self.bg:ScaleToSize(680,420);self.bg:SetTint(.025,.045,.075,.97)
    self.title = self:AddChild(Text(UIFONT,30,L("界面设置","Interface settings"),{.7,.9,1,1}))
    self.title:SetPosition(0,165)
    local function Button(text,x,y,fn)
        local b=self:AddChild(TextButton())
        b:SetText(text);b:SetTextSize(24);b:SetPosition(x,y);b:SetOnClick(fn)
        return b
    end
    local function Change(group,delta)
        local value=math.max(.5,math.min(1.25,Preferences.Get(group)+delta))
        Preferences.Set(group,value);Layout.RefreshAll();self:RefreshLabels()
    end
    self.panel_label=self:AddChild(Text(BODYTEXTFONT,24,"",{.9,.95,1,1}))
    self.panel_label:SetPosition(-90,90)
    self.hud_label=self:AddChild(Text(BODYTEXTFONT,24,"",{.9,.95,1,1}))
    self.hud_label:SetPosition(-90,20)
    self.panel_smaller=Button("－",160,90,function()Change("panel",-.05)end)
    self.panel_larger=Button("＋",250,90,function()Change("panel",.05)end)
    self.hud_smaller=Button("－",160,20,function()Change("hud",-.05)end)
    self.hud_larger=Button("＋",250,20,function()Change("hud",.05)end)
    self.help=self:AddChild(Text(BODYTEXTFONT,20,
        L("50%～125%，仅影响自己的界面；大面板始终限制在屏幕内。",
            "50–125%, saved on this device. Large panels always fit the screen."),{.7,.8,.9,1}))
    self.help:SetRegionSize(620,48);self.help:EnableWordWrap(true);self.help:SetPosition(0,-55)
    self.defaults=Button(L("默认大小","Default size"),-175,-115,function()
        Preferences.Reset();Layout.RefreshAll();self:RefreshLabels()
    end)
    self.reset_position=Button(L("重置界面位置","Reset positions"),120,-115,function()Layout.ResetPositions()end)
    self.close=Button(L("关闭","Close"),0,-175,function()TheFrontEnd:PopScreen(self)end)
    self.status=self:AddChild(Text(BODYTEXTFONT,17,"",{.6,.8,.9,1}));self.status:SetPosition(0,-145)
    self.default_focus=self.close
    self:RefreshLabels();self:StartUpdating()
end)
function Settings:RefreshLabels()
    self.panel_label:SetString(string.format(L("窗口与轮盘：%d%%","Panels and wheels: %d%%"),math.floor(Preferences.Get("panel")*100+.5)))
    self.hud_label:SetString(string.format(L("快捷区与魔素：%d%%","Shortcuts and mana: %d%%"),math.floor(Preferences.Get("hud")*100+.5)))
    local status=Preferences.Status()
    self.status:SetString(status=="failed" and L("保存失败，本次游戏内仍然生效。","Could not save; changes still apply for this session.")
        or status=="saving" and L("正在保存到本机…","Saving locally…")
        or L("在本机保存，不影响其他玩家。","Saved locally; other players are unaffected."))
end
function Settings:OnUpdate()self:RefreshLabels()end
function Settings:OnControl(control,down)
    if Settings._base.OnControl(self,control,down)then return true end
    if not down and control==CONTROL_CANCEL then TheFrontEnd:PopScreen(self);return true end
    return false
end
return Settings
