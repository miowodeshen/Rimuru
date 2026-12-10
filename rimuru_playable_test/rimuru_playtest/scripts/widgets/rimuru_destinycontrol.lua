local Screen = require "widgets/screen"
local Image = require "widgets/image"
local Text = require "widgets/text"
local TextEdit = require "widgets/textedit"
local TextButton = require "widgets/textbutton"
local function Value(owner, field, fallback)
    local net = owner["_rimuru_destiny_" .. field]
    return net ~= nil and net:value() or fallback
end
local function Finite(n)
    return n ~= nil and n == n and n ~= math.huge and n ~= -math.huge
end
local Destiny = Class(Screen, function(self, owner)
    Screen._ctor(self, "RimuruDestinyControl")
    self.owner = owner
    owner._rimuru_destiny_screen = self
    self:SetHAnchor(ANCHOR_MIDDLE)
    self:SetVAnchor(ANCHOR_MIDDLE)
    require("widgets/rimuru_ui_layout").Install(self, 820, 547)
    self.panel = self:AddChild(Image("images/rimuru_ui/oath_naming_panel.xml", "oath_naming_panel.tex"))
    self.panel:ScaleToSize(820, 547)
    self.title = self:AddChild(Text(UIFONT, 34, "《命运掌控》", {.72,.92,1,1}))
    self.title:SetPosition(0, 180)
    self.current = self:AddChild(Text(BODYTEXTFONT, 23, "", {.9,.95,1,1}))
    self.current:SetPosition(0, 115)
    self.edits = {}
    for i, label in ipairs({"幸运修正（-1～1）", "淘气值（整数）"}) do
        local y = 45 - (i-1)*70
        local text = self:AddChild(Text(BODYTEXTFONT, 24, label, {1,.85,.6,1}))
        text:SetPosition(-145,y)
        local bg = self:AddChild(Image("images/global.xml", "square.tex"))
        bg:ScaleToSize(220, 46); bg:SetPosition(155,y); bg:SetTint(.02,.06,.12,.9)
        local edit = self:AddChild(TextEdit(BODYTEXTFONT, 25, tostring(Value(owner,i==1 and "luck" or "naughtiness",0))))
        edit:SetPosition(155,y); edit:SetRegionSize(205,42); edit:SetTextLengthLimit(12)
        edit:SetForceEdit(true)
        edit:SetIdleTextColour(.95,.98,1,1); edit:SetEditTextColour(.95,.98,1,1)
        self.edits[i] = edit
    end
    self.help = self:AddChild(Text(BODYTEXTFONT,19,
        "告。每次确认消耗1000魔素。装备的幸运加成仍会叠加。\n淘气值继续自然变化，达到阈值会招来坎普斯。",{.72,.85,.95,1}))
    self.help:SetPosition(0,-95)
    self.status = self:AddChild(Text(BODYTEXTFONT,20,"",{1,.65,.45,1}))
    self.status:SetPosition(0,-145)
    self.confirm = self:AddChild(TextButton())
    self.confirm:SetText("改变命运"); self.confirm:SetTextSize(26); self.confirm:SetPosition(-120,-195)
    self.confirm:SetOnClick(function() self:Confirm() end)
    self.cancel = self:AddChild(TextButton())
    self.cancel:SetText("关闭"); self.cancel:SetTextSize(26); self.cancel:SetPosition(120,-195)
    self.cancel:SetOnClick(function() TheFrontEnd:PopScreen(self) end)
    self.default_focus = self.edits[1]
    self:RefreshCurrent()
end)
function Destiny:RefreshCurrent()
    local threshold = Value(self.owner,"threshold",0)
    self.current:SetString(string.format("总幸运值 %.2f　淘气值 %d　坎普斯阈值 %s",
        Value(self.owner,"total_luck",0),Value(self.owner,"naughtiness",0),
        threshold>0 and tostring(threshold) or "尚未确定"))
end
function Destiny:Confirm()
    if self.pending then return end
    local luck = tonumber(self.edits[1]:GetLineEditString())
    local naughty = tonumber(self.edits[2]:GetLineEditString())
    local max = math.max(0,(TUNING.KRAMPUS_THRESHOLD or 30)+(TUNING.KRAMPUS_THRESHOLD_VARIANCE or 20))
    if not Finite(luck) or luck < -1 or luck > 1 or not Finite(naughty)
        or naughty<0 or naughty>max or naughty~=math.floor(naughty) then
        self.status:SetString(string.format("告。幸运修正须在-1～1之间，淘气值须为0～%d的整数。",max))
        return
    end
    self.pending = true; self.confirm:Disable()
    self.status:SetString("告。正在改变命运。")
    SendModRPCToServer(MOD_RPC.rimuru_playtest.destiny_apply,luck,naughty)
end
function Destiny:ReceiveResult(message)
    self.pending = false; self.confirm:Enable()
    self.status:SetString(message)
    self:RefreshCurrent()
end
function Destiny:OnUpdate(dt)
    self.elapsed = (self.elapsed or 0)+dt
    if self.elapsed>=.5 then self.elapsed=0; self:RefreshCurrent() end
end
function Destiny:OnDestroy()
    if self.owner._rimuru_destiny_screen==self then self.owner._rimuru_destiny_screen=nil end
    Destiny._base.OnDestroy(self)
end
function Destiny:OnControl(control,down)
    if Destiny._base.OnControl(self,control,down) then return true end
    if not down and control==CONTROL_CANCEL then TheFrontEnd:PopScreen(self);return true end
end
return Destiny
