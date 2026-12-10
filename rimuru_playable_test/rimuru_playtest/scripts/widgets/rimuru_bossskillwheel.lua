local L = require "rimuru_locale"
local Widget = require "widgets/widget"
local Image = require "widgets/image"
local ImageButton = require "widgets/imagebutton"
local Text = require "widgets/text"

local MIMIC_DEFS = require "rimuru_mimic_defs"
local ATLAS = "images/avatars.xml"
local SKILLS = {
    deerclops = { {"attack",L("强制寒冰攻击")}, {"primary",L("环形冰震")}, {"secondary",L("直线冰刺")} },
    bearger = { {"attack",L("强制拍击")}, {"primary",L("震地粉碎")}, {"secondary",L("连续挥击二")} },
    moose = { {"attack",L("强制击退")}, {"primary",L("缴械鸣叫")}, {"secondary",L("风压冲击")} },
    dragonfly = { {"attack",L("强制火焰挥击")}, {"primary",L("燃烧震地")}, {"secondary",L("喷吐火焰")} },
}

local function GetSkills(form)
    local result = {}
    for _, skill in ipairs(form ~= nil and SKILLS[form.id] or {}) do
        table.insert(result, skill)
    end
    for index, skill in ipairs(form ~= nil and form.extra_skills or {}) do
        table.insert(result, { "extra:"..tostring(index), skill.label })
    end
    return #result > 0 and result or nil
end

local function Circle(parent, size)
    local b = parent:AddChild(ImageButton(ATLAS, "avatar_frame_white.tex",
        "avatar_frame_white.tex", "avatar_frame_white.tex", "avatar_frame_white.tex"))
    b:ForceImageSize(size, size)
    b.scale_on_focus = false
    b.bg = b:AddChild(Image(ATLAS, "avatar_bg.tex"))
    b.bg:ScaleToSize(size - 8, size - 8)
    b.bg:MoveToBack()
    b.image:SetTint(1, .48, .25, 1)
    b:SetOnGainFocus(function() b:SetScale(1.14) b.image:SetTint(1,.8,.35,1) end)
    b:SetOnLoseFocus(function() b:SetScale(1) b.image:SetTint(1,.48,.25,1) end)
    return b
end

local RimuruBossSkillWheel = Class(Widget, function(self, owner)
    Widget._ctor(self, "RimuruBossSkillWheel")
    self.owner = owner
    self:SetHAnchor(ANCHOR_MIDDLE)
    self:SetVAnchor(ANCHOR_MIDDLE)
    require("widgets/rimuru_ui_layout").Install(self, 880, 630)
    self.title = self:AddChild(Text(UIFONT, 32, L("Boss技能"), {1,.75,.35,1}))
    self.title:SetPosition(0, 278)
    self.hint = self:AddChild(Text(BODYTEXTFONT, 18, L("点击释放　F强制普通攻击"), {.8,.85,.95,1}))
    self.hint:SetPosition(0, -278)
    self.buttons = {}
    for i = 1, 6 do
        local b = Circle(self, 108)
        b.label = b:AddChild(Text(UIFONT, 21, "", {1,.9,.72,1}))
        b.label:SetRegionSize(88, 64)
        b.label:EnableWordWrap(true)
        self.buttons[i] = b
    end
end)

function RimuruBossSkillWheel:Refresh()
    local form_id = self.owner ~= nil and self.owner._rimuru_mimic_form_id ~= nil
        and self.owner._rimuru_mimic_form_id:value() or 0
    local form = MIMIC_DEFS.forms[form_id]
    local skills = GetSkills(form)
    self.title:SetString(form ~= nil and form.is_boss and (form.label..L("技能")) or L("Boss技能"))
    for i, button in ipairs(self.buttons) do
        local skill = skills ~= nil and skills[i] or nil
        if skill == nil then
            button:Hide()
        else
            local angle = PI / 2 - (i - 1) * 2 * PI / #skills
            button:SetPosition(math.cos(angle) * 190, math.sin(angle) * 190)
            button.label:SetString(skill[2])
            button:SetHoverText(skill[2], {offset_y=62})
            button:SetOnClick(function()
                SendModRPCToServer(MOD_RPC.rimuru_playtest.boss_mimic_wheel_skill, skill[1])
                self:Hide()
            end)
            button:Show()
        end
    end
    return skills ~= nil
end

function RimuruBossSkillWheel:Toggle()
    if self.shown then self:Hide()
    elseif self:Refresh() then self:Show()
    elseif self.owner ~= nil and self.owner.components ~= nil
        and self.owner.components.talker ~= nil then
        self.owner.components.talker:Say(L("《告。当前并非Boss拟态。》"))
    end
end

return RimuruBossSkillWheel
