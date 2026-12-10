local L = require "rimuru_locale"
local Widget = require "widgets/widget"
local Image = require "widgets/image"
local ImageButton = require "widgets/imagebutton"
local Text = require "widgets/text"
local TextButton = require "widgets/textbutton"
local UIAnim = require "widgets/uianim"

local MIMIC_THRESHOLD = TUNING.RIMURU_MIMIC_THRESHOLD or 10
local MIMIC_KEY_NAME = string.upper(string.char(TUNING.RIMURU_MIMIC_KEY or KEY_M))
local PAGE_SIZE, RADIUS = 10, 235
local AVATAR_ATLAS = "images/avatars.xml"
local CREATURE_ICON_SCALE = {
    hound=.22, firehound=.22, icehound=.22, catcoon=.24, beefalo=.12,
    koalefant_summer=.11, koalefant_winter=.11, tallbird=.13, pigman=.17,
    bunnyman=.17, deerclops=.055, bearger=.055, moose=.055, dragonfly=.05,
}
local MIMIC_DEFS = require "rimuru_mimic_defs"
local NORMAL_FORMS, BOSS_FORMS = {}, {}
for _, form in ipairs(MIMIC_DEFS.forms) do
    table.insert(form.is_boss and BOSS_FORMS or NORMAL_FORMS, form)
end

local function MakeCircleButton(parent, size)
    local button = parent:AddChild(ImageButton(
        AVATAR_ATLAS, "avatar_frame_white.tex", "avatar_frame_white.tex",
        "avatar_frame_white.tex", "avatar_frame_white.tex"))
    button:ForceImageSize(size, size)
    button.scale_on_focus = false
    button.bg = button:AddChild(Image(AVATAR_ATLAS, "avatar_bg.tex"))
    button.bg:ScaleToSize(size - 8, size - 8)
    button.bg:MoveToBack()
    button._rimuru_base_tint = {1, .86, .56, 1}
    button.SetRimuruBaseTint = function(self, r, g, b, a)
        self._rimuru_base_tint = {r, g, b, a}
        self.image:SetTint(r, g, b, a)
    end
    button:SetOnGainFocus(function()
        button:SetScale(1.14)
        button.image:SetTint(.55, 1, .65, 1)
        button:MoveToFront()
    end)
    button:SetOnLoseFocus(function()
        button:SetScale(1)
        button.image:SetTint(unpack(button._rimuru_base_tint))
    end)
    button.image:SetTint(unpack(button._rimuru_base_tint))
    return button
end

local RimuruMimicWheel = Class(Widget, function(self, owner)
    Widget._ctor(self, "RimuruMimicWheel")
    self.owner, self.page, self.boss_mode = owner, 1, false
    self:SetHAnchor(ANCHOR_MIDDLE)
    self:SetVAnchor(ANCHOR_MIDDLE)
    self:SetPosition(0, 0)
    require("widgets/rimuru_ui_layout").Install(self, 880, 650)

    self.title = self:AddChild(Text(UIFONT, 30, L("拟态选择"), {.75,.92,1,1}))
    self.title:SetPosition(0, 300)
    self.page_text = self:AddChild(Text(BODYTEXTFONT, 18, "", {.75,.85,.95,1}))
    self.page_text:SetPosition(0, 274)
    self.hint = self:AddChild(Text(BODYTEXTFONT, 18,
        MIMIC_KEY_NAME..L(" 关闭　中心切换人形/Boss轮盘"), {.7,.8,.9,1}))
    self.hint:SetPosition(0, -300)

    self.human = MakeCircleButton(self, 76)
    self.human:SetPosition(-46, 0)
    self.human_puppet = self.human:AddChild(UIAnim())
    self.human_puppet:SetClickable(false)
    local human_state = self.human_puppet:GetAnimState()
    human_state:SetBank("wilson")
    human_state:SetBuild("rimuru_playtest")
    human_state:PlayAnimation("idle_loop", true)
    self.human_puppet:SetScale(.17)
    self.human_puppet:SetPosition(0, -17)
    self.human:SetHoverText(L("恢复人形（不消耗魔素）"), {offset_y=48})
    self.human:SetOnClick(function()
        SendModRPCToServer(MOD_RPC.rimuru_playtest.set_mimic, "human")
        self:Hide()
    end)

    self.boss_toggle = MakeCircleButton(self, 76)
    self.boss_toggle:SetPosition(46, 0)
    self.boss_puppet = self.boss_toggle:AddChild(UIAnim())
    self.boss_puppet:SetClickable(false)
    local boss_state = self.boss_puppet:GetAnimState()
    boss_state:SetBank("deerclops")
    boss_state:SetBuild("deerclops_build")
    boss_state:PlayAnimation("idle_loop", true)
    self.boss_puppet:SetScale(.055)
    self.boss_puppet:SetPosition(0, -4)
    self.boss_toggle:SetOnClick(function()
        self.boss_mode = not self.boss_mode
        self:Refresh()
    end)

    self.human_label = self:AddChild(Text(BODYTEXTFONT, 17, L("人形"), {.9,.9,.82,1}))
    self.human_label:SetPosition(-46, -53)
    self.boss_label = self:AddChild(Text(BODYTEXTFONT, 17, "Boss", {.9,.9,.82,1}))
    self.boss_label:SetPosition(46, -53)

    self.buttons = {}
    for i = 1, PAGE_SIZE do
        local button = MakeCircleButton(self, 66)
        button.creature_icon = button:AddChild(UIAnim())
        button.creature_icon:SetClickable(false)
        button.creature_icon:Hide()
        button.item_icon = button:AddChild(Image())
        button.item_icon:SetClickable(false)
        button.item_icon:Hide()
        self.buttons[i] = button
    end

    self.previous = self:AddChild(TextButton())
    self.previous:SetText(L("◀ 上一页"))
    self.previous:SetPosition(-90, -255)
    self.previous:SetOnClick(function()
        self.page = math.max(1, self.page - 1)
        self:Refresh()
    end)
    self.next = self:AddChild(TextButton())
    self.next:SetText(L("下一页 ▶"))
    self.next:SetPosition(90, -255)
    self.next:SetOnClick(function()
        self.page = math.min(self:GetPageCount(), self.page + 1)
        self:Refresh()
    end)
end)

function RimuruMimicWheel:GetPageCount()
    return math.max(1, math.ceil(#NORMAL_FORMS / PAGE_SIZE))
end

function RimuruMimicWheel:IsUnlocked(form)
    local mask = self.owner._rimuru_mimic_mask ~= nil
        and self.owner._rimuru_mimic_mask:value() or 0
    return math.floor(mask / form.mask) % 2 == 1
end

function RimuruMimicWheel:SetButtonForm(button, form, slot, count)
    button.creature_icon:Hide()
    button.item_icon:Hide()
    if form.icon ~= nil then
        local tex = form.icon
        button.item_icon:SetTexture(form.atlas or GetInventoryItemAtlas(tex), tex)
        button.item_icon:ScaleToSize(44, 44)
        button.item_icon:Show()
    else
        local state = button.creature_icon:GetAnimState()
        state:SetBank(form.bank)
        state:SetBuild(form.build)
        state:PlayAnimation(form.idle, true)
        button.creature_icon:SetScale(CREATURE_ICON_SCALE[form.id] or .2)
        button.creature_icon:SetPosition(0, -5)
        button.creature_icon:Show()
    end

    local allowed = self:IsUnlocked(form)
    local global = self.owner._rimuru_mimic_unlocked ~= nil
        and self.owner._rimuru_mimic_unlocked:value() or false
    local label = allowed and form.label or (global and form.label..L("（尚未解析）")
        or string.format(L("%s（拟态需吞噬%d只生物）"), form.label, MIMIC_THRESHOLD))
    if form.is_boss then
        label = label..L("\n每秒消耗1%最大魔素，无法施法或装备武器")
    end
    button:SetHoverText(label, {offset_y=42})
    local angle = PI / 2 - (slot - 1) * 2 * PI / count
    button:SetPosition(math.cos(angle) * RADIUS, math.sin(angle) * RADIUS)
    button:SetOnClick(function()
        if allowed then
            SendModRPCToServer(MOD_RPC.rimuru_playtest.set_mimic, form.id)
            self:Hide()
        end
    end)
    button:SetRimuruBaseTint(allowed and 1 or .4, allowed and .86 or .4,
        allowed and .56 or .4, allowed and 1 or .72)
    if allowed then button:Enable() else button:Disable() end
    button:Show()
end

function RimuruMimicWheel:Refresh()
    self.page = math.min(self.page, self:GetPageCount())
    local forms = self.boss_mode and BOSS_FORMS or NORMAL_FORMS
    local first = self.boss_mode and 1 or ((self.page - 1) * PAGE_SIZE + 1)
    local count = self.boss_mode and #BOSS_FORMS
        or math.min(PAGE_SIZE, #NORMAL_FORMS - first + 1)
    for slot, button in ipairs(self.buttons) do
        local form = slot <= count and forms[first + slot - 1] or nil
        if form == nil then button:Hide() else self:SetButtonForm(button, form, slot, count) end
    end

    self.title:SetString(self.boss_mode and L("Boss 拟态") or L("拟态选择"))
    self.boss_toggle:SetHoverText(self.boss_mode and L("返回普通拟态轮盘") or L("打开Boss拟态轮盘"),
        {offset_y=48})
    self.boss_toggle:SetRimuruBaseTint(self.boss_mode and .55 or 1,
        self.boss_mode and 1 or .86, self.boss_mode and .65 or .56, 1)
    if self.boss_mode then
        self.page_text:SetString(L("再次点击中心Boss按钮返回"))
        self.previous:Hide()
        self.next:Hide()
    else
        local pages = self:GetPageCount()
        self.page_text:SetString(string.format("%d / %d", self.page, pages))
        if pages > 1 then self.previous:Show() self.next:Show()
        else self.previous:Hide() self.next:Hide() end
        if self.page <= 1 then self.previous:Disable() else self.previous:Enable() end
        if self.page >= pages then self.next:Disable() else self.next:Enable() end
    end
end

function RimuruMimicWheel:Toggle()
    if self.shown then self:Hide() else self:Refresh() self:Show() end
end

return RimuruMimicWheel
