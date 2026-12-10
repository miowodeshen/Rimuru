local SkillState = require "rimuru_skill_state"
local L = require "rimuru_locale"
local Widget = require "widgets/widget"
local Image = require "widgets/image"
local ImageButton = require "widgets/imagebutton"
local Text = require "widgets/text"
local TextButton = require "widgets/textbutton"
local MAGIC_DEFS = require "rimuru_magic_defs"
local OATH_RULES = require "rimuru_oath_defs"

local function TraceNaming(...)
    if TUNING.RIMURU_OATH_DEBUG then print("[RIMURU_OATH]", ...) end
end

local AVATAR_ATLAS = "images/avatars.xml"
local function MakeCircleButton(parent, size)
    local button = parent:AddChild(ImageButton(AVATAR_ATLAS,
        "avatar_frame_white.tex", "avatar_frame_white.tex",
        "avatar_frame_white.tex", "avatar_frame_white.tex"))
    button:ForceImageSize(size, size)
    button.scale_on_focus = false
    button.bg = button:AddChild(Image(AVATAR_ATLAS, "avatar_bg.tex"))
    button.bg:ScaleToSize(size - 8, size - 8)
    button.bg:MoveToBack()
    button.image:SetTint(.45, .72, 1, 1)
    button:SetOnGainFocus(function()
        button:SetScale(1.14)
        button.image:SetTint(.65, .9, 1, 1)
        button:MoveToFront()
    end)
    button:SetOnLoseFocus(function()
        button:SetScale(1)
        button.image:SetTint(.45, .72, 1, 1)
    end)
    return button
end

local RimuruMagicWheel = Class(Widget, function(self, owner)
    Widget._ctor(self, "RimuruMagicWheel")
    self.owner = owner
    self.selected_spell = nil
    self.world_reticule = nil
    self.world_endpoint = nil
    self.world_segments = {}
    self.area_segments = {}
    self:SetHAnchor(ANCHOR_MIDDLE)
    self:SetVAnchor(ANCHOR_MIDDLE)
    self:SetPosition(0, 0)
    require("widgets/rimuru_ui_layout").Install(self, 880, 650)

    self.title = self:AddChild(Text(UIFONT, 34, L("魔法选择"), { 1, .82, .35, 1 }))
    self.title:SetPosition(0, 282)
    self.hint = self:AddChild(Text(BODYTEXTFONT, 18, L("点击魔法后，将在鼠标所指地面释放"), { .8, .85, .95, 1 }))
    self.hint:SetPosition(0, -282)

    self.target_marker = self:AddChild(Image("images/rimuru_ui/magic.xml", "magic.tex"))
    self.target_marker:ScaleToSize(76, 76)
    self.target_marker:SetTint(.45, .75, 1, .72)
    self.target_marker:SetClickable(false)
    self.target_marker:Hide()

    self.buttons = {}
    self.oath_selected_id = nil
    self.oath_selected_prefab = nil
    self.menu_mode = "main"
    for _, spell in ipairs(MAGIC_DEFS.spells) do
            local button = MakeCircleButton(self, 96)
            button.label = button:AddChild(Text(UIFONT, 22, spell.name, {1,.9,.66,1}))
            button.label:SetPosition(0, 7)
            button.cost = button:AddChild(Text(BODYTEXTFONT, 16,
                spell.mana_per_shot ~= nil and (L("每束 ")..tostring(spell.mana_per_shot))
                    or spell.mana_per_second ~= nil
                    and (L("每秒 ")..tostring(spell.mana_per_second))
                    or (L("魔素 ")..tostring(spell.mana_cost or 0)), {.65,.85,1,1}))
            button.cost:SetPosition(0, -20)
            button:SetHoverText(spell.name.."（"..(spell.mana_per_shot ~= nil
                and (L("每束消耗")..tostring(spell.mana_per_shot))
                or spell.mana_per_second ~= nil
                and (L("每秒消耗")..tostring(spell.mana_per_second))
                or (L("消耗")..tostring(spell.mana_cost or 0)))..L("魔素）"),
                {offset_y=58})
            button:SetOnClick(function()
                if spell.target_mode == "roster" then
                    self:OpenManagement()
                elseif spell.target_mode == "map" then
                    self.owner._rimuru_teleport_map_pending = true
                    self:Hide()
                    if self.owner.HUD ~= nil and self.owner.HUD.controls ~= nil then
                        self.owner.HUD.controls:ShowMap()
                    end
                elseif spell.target_mode == "self" then
                    local x, _, z = self.owner.Transform:GetWorldPosition()
                    SendModRPCToServer(MOD_RPC.rimuru_playtest.cast_magic, spell.id, x, z)
                    self:Hide()
                else
                    self:BeginTargeting(spell)
                end
            end)
            table.insert(self.buttons, { widget = button, spell = spell })
    end

    self.recall_button = MakeCircleButton(self, 104)
    self.recall_button.label = self.recall_button:AddChild(Text(UIFONT, 22,
        L("召唤物品"), {1,.9,.66,1}))
    self.recall_button.label:SetPosition(0, 6)
    self.recall_button.cost = self.recall_button:AddChild(Text(BODYTEXTFONT, 15,
        L("展开"), {.65,.85,1,1}))
    self.recall_button.cost:SetPosition(0, -22)
    self.recall_button:SetHoverText(L("展开或收起召回魔法"), {offset_y=62})
    self.recall_button:SetOnClick(function()
        self.menu_mode = self.menu_mode == "recall" and "oath_group" or "recall"
        self:RefreshMenuLayout()
    end)
    self.element_button = MakeCircleButton(self, 104)
    self.element_button.label = self.element_button:AddChild(Text(UIFONT, 22,
        L("元素魔法"), {1,.9,.66,1}))
    self.element_button.label:SetPosition(0, 6)
    self.element_button.cost = self.element_button:AddChild(Text(BODYTEXTFONT, 15,
        L("展开"), {.65,.85,1,1}))
    self.element_button.cost:SetPosition(0, -22)
    self.element_button:SetHoverText(L("展开元素魔法"), {offset_y=62})
    self.element_button:SetOnClick(function()
        self.menu_mode = self.menu_mode == "element" and "main" or "element"
        self:RefreshMenuLayout()
    end)
    self.sword_button = MakeCircleButton(self, 104)
    self.sword_button.label = self.sword_button:AddChild(Text(UIFONT, 20,
        L("龙魔刀属性"), {1,.9,.66,1}))
    self.sword_button.label:SetPosition(0, 6)
    self.sword_button.cost = self.sword_button:AddChild(Text(BODYTEXTFONT, 15,
        L("展开"), {.65,.85,1,1}))
    self.sword_button.cost:SetPosition(0, -22)
    self.sword_button:SetOnClick(function()
        self.menu_mode = self.menu_mode == "sword_mode" and "element" or "sword_mode"
        self:RefreshMenuLayout()
    end)
    self.sword_modes = {}
    for _, entry in ipairs({
        { "random", L("随机") }, { "fire", L("火焰") },
        { "ice", L("寒冰") }, { "electric", L("雷电") },
    }) do
        local button = MakeCircleButton(self, 96)
        button.label = button:AddChild(Text(UIFONT, 21, entry[2], {1,.9,.66,1}))
        button.label:SetPosition(0, 7)
        button.cost = button:AddChild(Text(BODYTEXTFONT, 15,
            L("免费"), {.65,.85,1,1}))
        button.cost:SetPosition(0, -20)
        button:SetOnClick(function()
            SendModRPCToServer(MOD_RPC.rimuru_playtest.sword_slash_mode, entry[1])
            self:Hide()
        end)
        button:Hide()
        self.sword_modes[#self.sword_modes + 1] = { widget = button, mode = entry[1] }
    end
    self.oath_button = MakeCircleButton(self, 104)
    self.oath_button.label = self.oath_button:AddChild(Text(UIFONT, 21,
        L("誓约"), {1,.9,.66,1}))
    self.oath_button.label:SetPosition(0, 6)
    self.oath_button.cost = self.oath_button:AddChild(Text(BODYTEXTFONT, 15,
        L("展开"), {.65,.85,1,1}))
    self.oath_button.cost:SetPosition(0, -22)
    self.oath_button:SetOnClick(function()
        self.menu_mode = self.menu_mode == "oath_group" and "main" or "oath_group"
        self:RefreshMenuLayout()
    end)
    self.group_buttons = {}
    for _, def in ipairs({
        {"sage", "大贤者", "main"},
        {"management", "管理魔物", "oath_group"},
    }) do
        local button = MakeCircleButton(self, 104)
        button.label = button:AddChild(Text(UIFONT, 21, L(def[2]), {1,.9,.66,1}))
        button:SetOnClick(function()
            if def[1] == "management" then self:OpenManagement();return end
            self.menu_mode = def[1]
            self:RefreshMenuLayout()
        end)
        self.group_buttons[#self.group_buttons + 1] = {widget=button, mode=def[1], parent=def[3]}
    end
    self.destiny_button = MakeCircleButton(self, 104)
    self.destiny_button.label = self.destiny_button:AddChild(Text(UIFONT, 21,
        L("命运掌控"), {1,.9,.66,1}))
    self.destiny_button:SetOnClick(function()
        if self.owner ~= nil and self.owner._rimuru_destiny_unlocked ~= nil
            and self.owner._rimuru_destiny_unlocked:value() then
            self:Hide()
            TheFrontEnd:PushScreen(require("widgets/rimuru_destinycontrol")(self.owner))
        end
    end)
    self.menu_back = self:AddChild(TextButton())
    self.menu_back:SetText(L("返回"))
    self.menu_back:SetPosition(0, 0)
    self.menu_back:SetOnClick(function()
        if self.menu_mode == "oath_command" then self:Hide();return end
        local parents = {recall="oath_group", element="main", sword_mode="element",
            sage="main", oath_group="main"}
        self.menu_mode = parents[self.menu_mode] or "main"
        self:RefreshMenuLayout()
    end)
    self.oath_commands = {}
    for _, entry in ipairs({
        { "follow", L("跟随") }, { "stay", L("驻守") },
        { "recall", L("收回") }, { "openbag", L("查看背包") },
        { "mount", L("骑乘") },
    }) do
        local button = MakeCircleButton(self, 92)
        button.label = button:AddChild(Text(UIFONT, 19, entry[2], {1,.9,.66,1}))
        button.label:SetPosition(0, 0)
        button:SetOnClick(function()
            if self.oath_selected_id == nil then return end
            SendModRPCToServer(MOD_RPC.rimuru_playtest.oath_action,
                entry[1], self.oath_selected_id)
            self:Hide()
        end)
        button:Hide()
        self.oath_commands[entry[1]] = button
    end
    self:RefreshMenuLayout()

    self.mouse_handler = TheInput:AddMouseButtonHandler(function(button, down)
        if TUNING.RIMURU_OATH_DEBUG and button == MOUSEBUTTON_LEFT and down
            and self.selected_spell ~= nil and self.selected_spell.target_mode == "entity" then
            TraceNaming("mouse", "shown", tostring(self.shown),
                "spell", tostring(self.selected_spell.id))
        end
        if not down or self.selected_spell == nil or not self.shown then
            return
        end
        if button == MOUSEBUTTON_LEFT then
            if self.selected_spell.target_mode == "entity" then
                -- FrontEnd may consume CONTROL_PRIMARY before PlayerController,
                -- but Input:OnMouseButton always dispatches this handler.
                self:TrySelectNamingTarget()
                return
            end
            local point = TheInput:GetWorldPosition()
            if self.selected_spell.target_mode=="lumber" then
                if point~=nil then SendModRPCToServer(MOD_RPC.rimuru_playtest.lumber_assign_point,
                    self.selected_spell.roster_id,point.x,point.z) end
                self:CancelTargeting(true); return
            end
            if point ~= nil then
                -- Projectile magic selects a direction, not a destination.
                -- Send the far endpoint on that ray so clicking near Rimuru
                -- does not shorten the projectile's flight.
                if (self.selected_spell.id == "area_devour"
                    or self.selected_spell.id == "gluttony_devour")
                    and self.owner ~= nil and self.owner.Transform ~= nil then
                    local x, _, z = self.owner.Transform:GetWorldPosition()
                    local dx, dz = point.x - x, point.z - z
                    local length = math.sqrt(dx * dx + dz * dz)
                    if length > 10 then
                        point.x, point.z = x + dx / length * 10, z + dz / length * 10
                    end
                end
                if self.selected_spell.target_mode == "direction"
                    and self.owner ~= nil and self.owner.Transform ~= nil then
                    local x, _, z = self.owner.Transform:GetWorldPosition()
                    local dx, dz = point.x - x, point.z - z
                    local length = math.sqrt(dx * dx + dz * dz)
                    if length > .001 then
                        local range = self.selected_spell.range or 50
                        point.x = x + dx / length * range
                        point.z = z + dz / length * range
                    end
                end
                SendModRPCToServer(MOD_RPC.rimuru_playtest.cast_magic,
                    self.selected_spell.id, point.x, point.z)
            end
            self:CancelTargeting(true)
        elseif button == MOUSEBUTTON_RIGHT then
            self:CancelTargeting(true)
        end
    end)
    self:StartUpdating()
end)

function RimuruMagicWheel:TrySelectNamingTarget()
    if self.selected_spell == nil or self.selected_spell.target_mode ~= "entity"
        or not self.shown or self.owner == nil
        or self.owner._rimuru_oath_naming_pending_request ~= nil then
        TraceNaming("selection_skipped", "shown", tostring(self.shown),
            "pending", tostring(self.owner ~= nil
                and self.owner._rimuru_oath_naming_pending_request or nil))
        return
    end
    local target = TheInput:GetWorldEntityUnderMouse()
    local point = TheInput:GetWorldPosition()
    if target ~= nil and target:IsValid() and target.Transform ~= nil then
        local x, _, z = target.Transform:GetWorldPosition()
        point = Vector3(x, 0, z)
    end
    if point == nil then
        TraceNaming("selection_no_world_point", "target",
            target ~= nil and target.prefab or "nil")
        return
    end
    self.oath_request_id = (self.oath_request_id or 0) + 1
    local request_id = self.oath_request_id
    self.owner._rimuru_oath_naming_pending_request = request_id
    local guid = target ~= nil and target:IsValid() and target.GUID or 0
    TraceNaming("preview_sent", "request", request_id, "guid", guid,
        "target", target ~= nil and target.prefab or "nil",
        "x", point.x, "z", point.z)
    SendModRPCToServer(MOD_RPC.rimuru_playtest.oath_preview,
        request_id, guid, point.x, point.z)
    self.owner:DoTaskInTime(5, function()
        if self.owner ~= nil and self.owner:IsValid()
            and self.owner._rimuru_oath_naming_pending_request == request_id then
            TraceNaming("preview_timeout", "request", request_id)
            self.owner._rimuru_oath_naming_pending_request = nil
            SendModRPCToServer(MOD_RPC.rimuru_playtest.oath_cancel)
        end
    end)
end

function RimuruMagicWheel:OpenManagement()
    self:CancelTargeting(false)
    self:Hide()
    if self.owner ~= nil and self.owner._rimuru_oath_management_screen == nil then
        TheFrontEnd:PushScreen(require("widgets/rimuru_oath_management")(self.owner))
    end
end

-- Retained for old in-flight legacy RPC responses; never populate a command entry.
function RimuruMagicWheel:StartOathPage() end
function RimuruMagicWheel:AddOathEntry() end

function RimuruMagicWheel:RefreshMenuLayout()
    local mode = self.menu_mode
    local visible = {}
    for _, entry in ipairs(self.buttons) do
        entry.widget:Hide()
        local category = entry.spell.category
        if mode == "oath_group" and entry.spell.id == "name_monster"
            or category == mode and mode ~= "main"
            or mode == "main" and category == nil and entry.spell.id ~= "summon_monster" then
            visible[#visible + 1] = entry.widget
        end
    end
    for _, entry in ipairs(self.group_buttons) do
        entry.widget:Hide()
        if entry.parent == mode then visible[#visible + 1] = entry.widget end
    end
    self.recall_button:Hide()
    self.element_button:Hide()
    self.sword_button:Hide()
    self.oath_button:Hide()
    for _, entry in ipairs(self.sword_modes) do entry.widget:Hide() end
    for _, button in pairs(self.oath_commands) do button:Hide() end
    self.menu_back:Hide()
    self.destiny_button:Hide()
    local titles = {slime=L("史莱姆专属轮盘"), recall=L("召唤物品"),
        element=L("元素魔法"), sword_mode=L("龙魔刀属性切换"), sage=L("大贤者"),
        oath_group=L("誓约"), oath_command=L("指挥魔物")}
    self.title:SetString(titles[mode] or L("魔法选择"))
    self.hint:SetString(mode == "oath_command" and L("跟随可取消驻守；关闭直接返回游戏")
        or mode == "sword_mode" and L("选择随机或固定的剑气属性；切换不消耗魔素")
        or mode == "slime" and L("区域资源吞噬与范围生物吞噬独立；最远选点10，半径10")
        or L("选择分类或魔法；中央按钮返回上一级"))
    self.hint:SetPosition(0, -282)
    if mode == "main" then
        visible[#visible + 1] = self.element_button
        visible[#visible + 1] = self.oath_button
        visible[#visible + 1] = self.destiny_button
    elseif mode == "element" then visible[#visible + 1] = self.sword_button
    elseif mode == "oath_group" then visible[#visible + 1] = self.recall_button
    elseif mode == "sword_mode" then
        local inventory = self.owner ~= nil and self.owner.replica.inventory or nil
        local sword = inventory ~= nil and inventory:GetEquippedItem(EQUIPSLOTS.HANDS) or nil
        local selected = sword ~= nil and sword.GetRimuruSlashMode ~= nil
            and sword:GetRimuruSlashMode() or "random"
        for _, entry in ipairs(self.sword_modes) do
            entry.widget.cost:SetString(entry.mode == selected and L("当前") or L("免费"))
            visible[#visible + 1] = entry.widget
        end
    elseif mode == "oath_command" then
        for _, command in ipairs(OATH_RULES.GetCommands(self.oath_selected_prefab)) do
            if self.oath_commands[command] ~= nil then visible[#visible + 1] = self.oath_commands[command] end
        end
        if self.oath_selected_prefab == "beefalo" then
            visible[#visible + 1] = self.oath_commands.mount
        end
        visible[#visible + 1] = self.oath_commands.openbag
    end
    for index, button in ipairs(visible) do
        local angle = PI / 2 - (index - 1) * 2 * PI / math.max(#visible, 1)
        button:SetPosition(math.cos(angle) * 215, math.sin(angle) * 215)
        button:Show()
    end
    self.recall_button.cost:SetString(L("展开"))
    self.element_button.cost:SetString(L("展开"))
    self.sword_button.cost:SetString(L("展开"))
    self.oath_button.cost:SetString(L("展开"))
    self.menu_back:SetText(L(mode == "oath_command" and "关闭" or "返回"))
    if mode ~= "main" and mode ~= "slime" then self.menu_back:Show() end
end

function RimuruMagicWheel:SetMenuVisible(visible)
    if visible then
        self.title:Show()
        self:RefreshMenuLayout()
    else
        self.title:Hide()
        for _, entry in ipairs(self.buttons) do entry.widget:Hide() end
        self.menu_back:Hide()
        self.destiny_button:Hide()
        for _, entry in ipairs(self.group_buttons) do entry.widget:Hide() end
        self.recall_button:Hide()
        self.element_button:Hide()
        self.sword_button:Hide()
        for _, entry in ipairs(self.sword_modes) do entry.widget:Hide() end
        self.oath_button:Hide()
        for _, button in pairs(self.oath_commands) do button:Hide() end
    end
end

function RimuruMagicWheel:BeginTargeting(spell)
    self.selected_spell = spell
    if self.owner ~= nil then
        self.owner._rimuru_magic_targeting = true
    end
    self:SetMenuVisible(false)
    local mode_hint = spell.target_mode == "entity" and L("鼠标选择生物")
        or spell.target_mode == "direction" and L("鼠标选择方向")
        or L("鼠标选择落点")
    self.hint:SetString(L("正在瞄准：“") .. spell.name .. "”　" .. mode_hint .. L("，左键释放 / 右键取消"))
    self.hint:SetPosition(0, -80)
    self.target_marker:Show()
    if spell.target_mode == "direction" and self.world_reticule == nil then
        self.world_reticule = SpawnPrefab("rimuru_magic_aim_line_fx")
        self.world_endpoint = SpawnPrefab("rimuru_magic_aim_endpoint_fx")
        local segment_count = math.ceil((spell.range or 50) / 4)
        for _ = 1, segment_count do
            local segment = SpawnPrefab("rimuru_magic_aim_segment_fx")
            if segment ~= nil then table.insert(self.world_segments, segment) end
        end
    end
    if (spell.id == "area_devour" or spell.id == "gluttony_devour")
        and #self.area_segments == 0 then
        for _ = 1, 24 do
            local segment = SpawnPrefab("rimuru_magic_aim_segment_fx")
            if segment ~= nil then table.insert(self.area_segments, segment) end
        end
    end
end

function RimuruMagicWheel:CancelTargeting(close_widget)
    if self.selected_spell ~= nil and self.selected_spell.id == "name_monster"
        and self.owner ~= nil and self.owner._rimuru_oath_naming_pending_request ~= nil then
        self.owner._rimuru_oath_naming_pending_request = nil
        SendModRPCToServer(MOD_RPC.rimuru_playtest.oath_cancel)
    end
    self.selected_spell = nil
    if self.owner ~= nil then
        -- Keep the guard through the current input frame. Mouse-button and
        -- control callbacks are dispatched separately and their order varies
        -- with the active control scheme.
        local owner = self.owner
        owner:DoTaskInTime(0, function()
            if owner ~= nil and owner:IsValid() then
                owner._rimuru_magic_targeting = nil
            end
        end)
    end
    self.target_marker:Hide()
    if self.world_reticule ~= nil then
        if self.world_reticule:IsValid() then self.world_reticule:Remove() end
        self.world_reticule = nil
    end
    if self.world_endpoint ~= nil then
        if self.world_endpoint:IsValid() then self.world_endpoint:Remove() end
        self.world_endpoint = nil
    end
    for _, segment in ipairs(self.world_segments) do
        if segment:IsValid() then segment:Remove() end
    end
    self.world_segments = {}
    for _, segment in ipairs(self.area_segments) do
        if segment:IsValid() then segment:Remove() end
    end
    self.area_segments = {}
    self.hint:SetString(L("选择魔法后瞄准地面，左键释放，右键取消"))
    self.hint:SetPosition(0, -282)
    self:SetMenuVisible(true)
    if close_widget then self:Hide() end
end

function RimuruMagicWheel:OnUpdate(_dt)
    if self.selected_spell ~= nil and self.target_marker.shown then
        local mouse = TheInput:GetScreenPosition()
        local x, y = require("widgets/rimuru_ui_layout").ScreenToLocal(self, mouse.x, mouse.y)
        self.target_marker:SetPosition(x, y)
        if self.selected_spell.target_mode == "direction"
            and self.world_reticule ~= nil and self.world_reticule:IsValid()
            and self.owner ~= nil and self.owner:IsValid() then
            local point = TheInput:GetWorldPosition()
            if point ~= nil then
                local x, _, z = self.owner.Transform:GetWorldPosition()
                local dx, dz = point.x - x, point.z - z
                local length = math.sqrt(dx * dx + dz * dz)
                if length > .001 then
                    local range = self.selected_spell.range or 50
                    local end_x = x + dx / length * range
                    local end_z = z + dz / length * range
                    self.world_reticule.Transform:SetPosition(end_x, 0, end_z)
                    self.world_reticule.Transform:SetRotation(
                        self.owner:GetAngleToPoint(end_x, 0, end_z))
                    self.world_reticule:Show()
                    local angle = self.owner:GetAngleToPoint(end_x, 0, end_z)
                    for index, segment in ipairs(self.world_segments) do
                        local offset = math.min(range, index * 4 - 2)
                        segment.Transform:SetPosition(
                            x + dx / length * offset, 0,
                            z + dz / length * offset)
                        segment.Transform:SetRotation(angle)
                        segment:Show()
                    end
                    if self.world_endpoint ~= nil and self.world_endpoint:IsValid() then
                        self.world_endpoint.Transform:SetPosition(end_x, 0, end_z)
                        self.world_endpoint:Show()
                    end
                else
                    self.world_reticule:Hide()
                    if self.world_endpoint ~= nil and self.world_endpoint:IsValid() then
                        self.world_endpoint:Hide()
                    end
                    for _, segment in ipairs(self.world_segments) do segment:Hide() end
                end
            end
        end
        if self.selected_spell.id == "area_devour"
            or self.selected_spell.id == "gluttony_devour" then
            local point = TheInput:GetWorldPosition()
            if point ~= nil then
                local x, _, z = self.owner.Transform:GetWorldPosition()
                local dx, dz = point.x - x, point.z - z
                local length = math.sqrt(dx * dx + dz * dz)
                if length > 10 then
                    point.x, point.z = x + dx / length * 10, z + dz / length * 10
                end
                for index, segment in ipairs(self.area_segments) do
                    local angle = 2 * PI * (index - 1) / #self.area_segments
                    segment.Transform:SetPosition(point.x + 10 * math.cos(angle), 0,
                        point.z + 10 * math.sin(angle))
                    segment:Show()
                end
            end
        end
    end
end

function RimuruMagicWheel:Refresh()
    local destiny_unlocked = self.owner ~= nil and self.owner._rimuru_destiny_unlocked ~= nil
        and self.owner._rimuru_destiny_unlocked:value()
    destiny_unlocked = not not destiny_unlocked
    if self._destiny_button_enabled ~= destiny_unlocked then
        if destiny_unlocked then self.destiny_button:Enable() else self.destiny_button:Disable() end
        self._destiny_button_enabled = destiny_unlocked
    end
    local lucky_threshold, krampus_threshold = require("rimuru_destiny_control").GetRequirements()
    self.destiny_button:SetHoverText(destiny_unlocked and L("打开命运掌控")
        or string.format(L("需要吞噬%d只机缘兔子／兔王与%d只坎普斯解锁"),
            lucky_threshold, krampus_threshold), {offset_y=62})
    local mask = self.owner ~= nil and self.owner._rimuru_magic_unlock_mask ~= nil
        and self.owner._rimuru_magic_unlock_mask:value() or 0
    -- Item recall has its own spell unlocks; the parent remains accessible.
    self.oath_button:Enable()
    for _, entry in ipairs(self.group_buttons) do
        if entry.mode == "management" then
            if SkillState.Has(self.owner, "rimuru_skill_oath_1") then entry.widget:Enable()
            else entry.widget:Disable() end
        end
    end
    for _, entry in ipairs(self.buttons) do
        local unlocked = entry.spell.id == "area_devour"
            and SkillState.Has(self.owner, "rimuru_skill_predator_4")
            or math.floor(mask / entry.spell.mask) % 2 == 1
        if unlocked then entry.widget:Enable() else entry.widget:Disable() end
        if entry.spell.id == "constant_temperature" then
            local active = self.owner ~= nil and self.owner._rimuru_thermal_active ~= nil
                and self.owner._rimuru_thermal_active:value()
            entry.widget.cost:SetString(not unlocked and L("未解锁")
                or active and L("已开启") or L("已关闭"))
        end
        if entry.spell.id == "sage_proxy" or entry.spell.id == "demon_aura"
            or entry.spell.id == "thought_acceleration" or entry.spell.id == "megiddo" then
            local active = entry.spell.id == "sage_proxy"
                and self.owner._rimuru_proxy_active ~= nil and self.owner._rimuru_proxy_active:value()
                or entry.spell.id == "demon_aura"
                and self.owner._rimuru_aura_active ~= nil and self.owner._rimuru_aura_active:value()
                or entry.spell.id == "thought_acceleration"
                and self.owner._rimuru_thought_active ~= nil and self.owner._rimuru_thought_active:value()
                or entry.spell.id == "megiddo"
                and self.owner._rimuru_megiddo_active ~= nil and self.owner._rimuru_megiddo_active:value()
            entry.widget.cost:SetString(active and L("已开启")
                or entry.spell.id == "megiddo" and L("每束 10")
                or L("每秒 ") .. tostring(entry.spell.mana_per_second))
        end
        if entry.spell.id == "thought_acceleration" and entry.widget.label ~= nil then
            entry.widget.label:SetString(SkillState.Has(self.owner, "rimuru_skill_sage_6")
                and L("超速思考") or L("思考加速"))
        end
    end
end

function RimuruMagicWheel:ShowDirectOathCommand(id, prefab)
    self:CancelTargeting(false)
    self.oath_selected_id = id
    self.oath_selected_prefab = prefab
    self.menu_mode = "oath_command"
    self:RefreshMenuLayout()
    self:Show()
    self:SetMenuVisible(true)
end

function RimuruMagicWheel:Toggle()
    if self.shown then
        self:CancelTargeting(false)
        self:Hide()
    else
        self.menu_mode = self.owner ~= nil and (self.owner:HasTag("rimuru_slime")
            or self.owner._rimuru_slime ~= nil and self.owner._rimuru_slime:value())
            and "slime" or "main"
        self:CancelTargeting(false)
        self:Refresh()
        self:Show()
    end
end

return RimuruMagicWheel
