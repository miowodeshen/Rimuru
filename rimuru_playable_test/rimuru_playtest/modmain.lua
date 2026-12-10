PrefabFiles = {
    "rimuru_production_sites",
    "rimuru_lumberyard",
    "rimuru_oath_name_fx",
    "rimuru_oath_vault_page",
    "rimuru_oath_satchel",
    "rimuru_void_chest",
	"rimuru_playtest",
	"rimuru_playtest_none",
    "rimuru_stomach_space",
    "rimuru_bat_wings",
	"rimuru_slime_form",
    "rimuru_sword",
    "rimuru_dragon_core",
    "rimuru_demon_aura_fx",
    "rimuru_megiddo_beam_fx",
    "rimuru_sword_slash",
	"rimuru_mimic_spider",
	"rimuru_sage_guide",
	"rimuru_magic_vfx",
	"rimuru_magic_aim_fx",
	"rimuru_portable_house",
	"rimuru_void_room",
	"rimuru_tornado",
}

local setmetatable = GLOBAL.setmetatable
local rawget = GLOBAL.rawget
setmetatable(env, { __index = function(_, key) return rawget(GLOBAL, key) end })
local SWORD_ELEMENTS = require "rimuru_sword_elements"
TUNING.RIMURU_LANGUAGE = GetModConfigData("rimuru_language") or "zh"
TUNING.RIMURU_ART_STYLE = GetModConfigData("rimuru_art_style") == "original" and "original" or "newart"
TUNING.RIMURU_UI_PANEL_SCALE = GetModConfigData("rimuru_ui_panel_scale", true) or 1
TUNING.RIMURU_UI_HUD_SCALE = GetModConfigData("rimuru_ui_hud_scale", true) or 1
local L = require "rimuru_locale"
local OATH_COMMAND = require "rimuru_oath_command_integration"
OATH_COMMAND.Install(env)
require("rimuru_site_management").Install(env)
require("rimuru_oath_management_integration").Install(env)

-- 0.17.x 曾用 AddComponentAction 把吞噬动作挂到生物组件上。新版已经
-- 改由 playeractionpicker 直接生成动作，但旧实体/旧网络快照仍可能保留
-- 当前模组名对应的 modactioncomponents。原版在移除 highlight 等任意
-- 组件时会遍历这些记录；若当前版本已没有对应的动作 ID 表，就会在
-- componentactions.lua:3160 对 nil 取下标。这里只清理本模组自己的旧
-- 记录，绝不改动基地投影等其他模组注册的动作。
if EntityScript ~= nil and not EntityScript._rimuru_unregister_actions_compat then
    EntityScript._rimuru_unregister_actions_compat = true
    local old_UnregisterComponentActions = EntityScript.UnregisterComponentActions
    EntityScript.UnregisterComponentActions = function(inst, name, ...)
        if inst.modactioncomponents ~= nil and inst.modactioncomponents[modname] ~= nil then
            if inst.actionreplica ~= nil
                and inst.actionreplica.modactioncomponents ~= nil
                and inst.actionreplica.modactioncomponents[modname] ~= nil then
                inst.actionreplica.modactioncomponents[modname]:set({})
            end
            inst.modactioncomponents[modname] = nil
        end
        return old_UnregisterComponentActions(inst, name, ...)
    end
end

Assets = {
    Asset("ATLAS", "images/scrapbook_icons1.xml"),
    Asset("ATLAS", "images/scrapbook_icons2.xml"),
    Asset("ATLAS", "images/scrapbook_icons3.xml"),
    Asset( "IMAGE", "images/saveslot_portraits/rimuru_playtest.tex" ),
    Asset( "ATLAS", "images/saveslot_portraits/rimuru_playtest.xml" ),

    Asset( "IMAGE", "images/selectscreen_portraits/rimuru_playtest.tex" ),
    Asset( "ATLAS", "images/selectscreen_portraits/rimuru_playtest.xml" ),
	
    Asset( "IMAGE", "images/selectscreen_portraits/rimuru_playtest_silho.tex" ),
    Asset( "ATLAS", "images/selectscreen_portraits/rimuru_playtest_silho.xml" ),

    Asset( "IMAGE", "bigportraits/rimuru_playtest.tex" ),
    Asset( "ATLAS", "bigportraits/rimuru_playtest.xml" ),
	
	Asset( "IMAGE", "images/map_icons/rimuru_playtest.tex" ),
	Asset( "ATLAS", "images/map_icons/rimuru_playtest.xml" ),
	
	Asset( "IMAGE", "images/avatars/avatar_rimuru_playtest.tex" ),
    Asset( "ATLAS", "images/avatars/avatar_rimuru_playtest.xml" ),
	
	Asset( "IMAGE", "images/avatars/avatar_ghost_rimuru_playtest.tex" ),
    Asset( "ATLAS", "images/avatars/avatar_ghost_rimuru_playtest.xml" ),
	
	Asset( "IMAGE", "images/avatars/self_inspect_rimuru_playtest.tex" ),
    Asset( "ATLAS", "images/avatars/self_inspect_rimuru_playtest.xml" ),
	
	Asset( "IMAGE", "images/names_rimuru_playtest.tex" ),
    Asset( "ATLAS", "images/names_rimuru_playtest.xml" ),
	
    Asset( "IMAGE", "images/names_gold_rimuru_playtest.tex" ),
    Asset( "ATLAS", "images/names_gold_rimuru_playtest.xml" ),

    Asset( "IMAGE", "images/rimuru_ui/sage.tex" ),
    Asset( "ATLAS", "images/rimuru_ui/sage.xml" ),
    Asset( "IMAGE", "images/rimuru_ui/flight.tex" ),
    Asset( "ATLAS", "images/rimuru_ui/flight.xml" ),
    Asset( "IMAGE", "images/rimuru_ui/mimic.tex" ),
    Asset( "ATLAS", "images/rimuru_ui/mimic.xml" ),
    Asset( "IMAGE", "images/rimuru_ui/magic.tex" ),
    Asset( "ATLAS", "images/rimuru_ui/magic.xml" ),
    Asset( "ANIM", "anim/rimuru_magic_vfx.zip" ),
    Asset( "SOUNDPACKAGE", "sound/rimuru_black_thunder.fev" ),
    Asset( "SOUND", "sound/rimuru_black_thunder.fsb" ),
    Asset( "SOUNDPACKAGE", "sound/rimuru_black_flame.fev" ),
    Asset( "SOUND", "sound/rimuru_black_flame.fsb" ),
    Asset( "SOUNDPACKAGE", "sound/rimuru_water_ice_spear.fev" ),
    Asset( "SOUND", "sound/rimuru_water_ice_spear.fsb" ),
    Asset( "SOUNDPACKAGE", "sound/rimuru_devour.fev" ),
    Asset( "SOUND", "sound/rimuru_devour.fsb" ),
    Asset( "SOUNDPACKAGE", "sound/rimuru_sword_fire.fev" ),
    Asset( "SOUND", "sound/rimuru_sword_fire.fsb" ),
    Asset( "SOUNDPACKAGE", "sound/rimuru_sword_ice.fev" ),
    Asset( "SOUND", "sound/rimuru_sword_ice.fsb" ),
    Asset( "SOUNDPACKAGE", "sound/rimuru_sword_electric.fev" ),
    Asset( "SOUND", "sound/rimuru_sword_electric.fsb" ),
    Asset( "SOUNDPACKAGE", "sound/rimuru_demon_aura.fev" ),
    Asset( "SOUND", "sound/rimuru_demon_aura.fsb" ),
    Asset( "SOUNDPACKAGE", "sound/rimuru_megiddo.fev" ),
    Asset( "SOUND", "sound/rimuru_megiddo.fsb" ),

    -- 选人界面初始携带物需要在角色 prefab 生成前即可读取图标。
    Asset( "IMAGE", "images/inventoryimages/rimuru_stomach_space.tex" ),
    Asset( "ATLAS", "images/inventoryimages/rimuru_stomach_space.xml" ),

    Asset( "IMAGE", "images/inventoryimages/rimuru_sword.tex" ),
    Asset( "ATLAS", "images/inventoryimages/rimuru_sword.xml" ),
    Asset( "IMAGE", "images/inventoryimages/rimuru_dragon_core.tex" ),
    Asset( "ATLAS", "images/inventoryimages/rimuru_dragon_core.xml" ),
    Asset( "IMAGE", "images/inventoryimages/rimuru_sage_guide.tex" ),
    Asset( "ATLAS", "images/inventoryimages/rimuru_sage_guide.xml" ),
    Asset( "IMAGE", "images/inventoryimages/rimuru_portable_house.tex" ),
    Asset( "ATLAS", "images/inventoryimages/rimuru_portable_house.xml" ),
    Asset( "IMAGE", "images/map_icons/rimuru_portable_house.tex" ),
    Asset( "ATLAS", "images/map_icons/rimuru_portable_house.xml" ),
    Asset( "ANIM", "anim/rimuru_palace.zip" ),
    Asset( "IMAGE", "images/rimuru_ui/rimuru_playtest_background.tex" ),
    Asset( "ATLAS", "images/rimuru_ui/rimuru_playtest_background.xml" ),
    Asset( "IMAGE", "images/rimuru_ui/rimuru_skilltree_info.tex" ),
    Asset( "ATLAS", "images/rimuru_ui/rimuru_skilltree_info.xml" ),
    Asset( "IMAGE", "images/rimuru_ui/sage_panel.tex" ),
    Asset( "ATLAS", "images/rimuru_ui/sage_panel.xml" ),
    Asset( "ATLAS", "images/rimuru_ui/oath_naming_panel.xml" ),
    Asset( "ATLAS", "images/rimuru_ui/production_panel.xml" ),
    Asset( "IMAGE", "images/rimuru_ui/production_panel.tex" ),
    Asset( "IMAGE", "images/rimuru_ui/guide_panel.tex" ),
    Asset( "ATLAS", "images/rimuru_ui/guide_panel.xml" ),
    Asset( "IMAGE", "images/rimuru_ui/stomach_panel.tex" ),
    Asset( "ATLAS", "images/rimuru_ui/stomach_panel.xml" ),
    Asset( "IMAGE", "images/rimuru_ui/void_vault_panel.tex" ),
    Asset("ATLAS", "images/inventoryimages/rimuru_void_space.xml"),
    Asset("IMAGE", "images/inventoryimages/rimuru_void_space.tex"),
    Asset( "ATLAS", "images/rimuru_ui/void_vault_panel.xml" ),
    Asset( "ATLAS", "images/inventoryimages/rimuru_void_chest.xml" ),
    Asset( "IMAGE", "images/inventoryimages/rimuru_void_chest.tex" ),
}

AddMinimapAtlas("images/map_icons/rimuru_playtest.xml")
AddMinimapAtlas("images/map_icons/rimuru_portable_house.xml")

local containers = require "containers"
local stomach_slot_layouts = {}
local function MakeStomachLayout(columns, rows)
    local result = {}
    for y = 0, rows - 1 do
        for x = 0, columns - 1 do
            table.insert(result, Vector3(
                (x - (columns - 1) / 2) * 72,
                ((rows - 1) / 2 - y) * 70,
                0
            ))
        end
    end
    return result
end
local function AddSwordSlot(layout, x, y)
    table.insert(layout, Vector3(x, y, 0))
    return layout
end
local function FillLockedStomachSlots(layout)
    while #layout < 30 do
        table.insert(layout, Vector3(0, 0, 0))
    end
    return layout
end
stomach_slot_layouts[9] = AddSwordSlot(FillLockedStomachSlots(MakeStomachLayout(3, 3)), 180, 70)
stomach_slot_layouts[15] = AddSwordSlot(FillLockedStomachSlots(MakeStomachLayout(5, 3)), 252, 70)
stomach_slot_layouts[30] = AddSwordSlot(MakeStomachLayout(5, 6), 252, 175)
stomach_slot_layouts[50] = AddSwordSlot(MakeStomachLayout(5, 6), 252, 175)
for _, pos in ipairs(MakeStomachLayout(5, 4)) do
    table.insert(stomach_slot_layouts[50], pos)
end

local function GetStomachOwner(container_inst)
    if container_inst == nil then
        return nil
    end
    -- itemtestfn runs on both sides. The previous implementation only queried
    -- the server component, so the client could draw 15/30 slots via `doer`
    -- but still treated every direct slot test as the 9-slot fallback.
    if container_inst.components.inventoryitem ~= nil then
        return container_inst.components.inventoryitem:GetGrandOwner()
    end
    local replica_container = container_inst.replica ~= nil and container_inst.replica.container or nil
    if replica_container ~= nil and replica_container._owner ~= nil then
        return replica_container._owner
    end
    local replica_item = container_inst.replica ~= nil and container_inst.replica.inventoryitem or nil
    -- inventoryitem_replica intentionally exposes IsGrandOwner, not
    -- GetGrandOwner. For a client-side slot click the only relevant owner is
    -- the local player.
    if replica_item ~= nil and replica_item.IsGrandOwner ~= nil
        and ThePlayer ~= nil and replica_item:IsGrandOwner(ThePlayer) then
        return ThePlayer
    end
    return nil
end

local function GetStomachCapacity(container_inst, doer)
    local owner = doer or GetStomachOwner(container_inst)
    if owner ~= nil and owner._rimuru_stomach_capacity ~= nil then
        local capacity = owner._rimuru_stomach_capacity:value()
        return capacity >= 50 and 50 or capacity >= 30 and 30 or capacity >= 15 and 15 or 9
    end
    if owner ~= nil and owner.components.rimuru_abilitybook ~= nil then
        return owner.components.rimuru_abilitybook:GetStomachCapacity()
    end
    return 9
end

containers.params.rimuru_stomach_space = {
    widget = {
        numslots = 51,
        slotposfn = function(container, doer)
            return stomach_slot_layouts[GetStomachCapacity(container, doer)]
        end,
        animbank = "ui_bookstation_4x5",
        animbuild = "ui_bookstation_4x5",
        pos = Vector3(0, 210, 0),
        side_align_tip = 180,
        bgatlas = "images/rimuru_ui/stomach_panel.xml",
        bgimage = "stomach_panel.tex",
    },
    type = "chest",
    openlimit = 1,
    usespecificslotsforitems = true,
    itemtestfn = function(container, item, slot)
        if item == nil or (item:HasTag("_container") and item.prefab ~= "rimuru_sword") then return false end
        if slot == nil then return container:GetSpecificSlotForItem(item) ~= nil end
        if item.prefab == "rimuru_sword" then return slot == 31 end
        -- Nested containers are restored before the stomach is placed back in
        -- its player's inventory and before skill-tree tags are restored.  At
        -- that moment owner-based capacity necessarily falls back to 9.  Only
        -- bypass that transient check while container:OnLoad is restoring the
        -- exact saved slot; normal insertion still obeys the learned capacity.
        if container.inst._rimuru_loading_contents then
            return slot <= 30 or (slot >= 32 and slot <= 51)
        end
        local capacity = GetStomachCapacity(container.inst)
        return slot <= math.min(capacity, 30)
            or (capacity >= 50 and slot >= 32 and slot <= 51)
    end,
}
containers.params.rimuru_sword = {
    widget = {
        slotpos = { Vector3(0, 0, 0) },
        animbank = "ui_chest_1x1",
        animbuild = "ui_chest_1x1",
        pos = Vector3(0, 160, 0),
        side_align_tip = 100,
    },
    type = "rimuru_sword_socket",
    openlimit = 1,
    acceptsstacks = false,
    itemtestfn = function(_, item)
        return item ~= nil and SWORD_ELEMENTS.GEMS[item.prefab] ~= nil
    end,
}
containers.params.rimuru_oath_vault_page = {
    widget = {
        numslots = 30,
        slotpos = MakeStomachLayout(5, 6),
        animbank = "ui_bookstation_4x5",
        animbuild = "ui_bookstation_4x5",
        pos = Vector3(0, 210, 0),
        side_align_tip = 180,
        bgatlas = "images/rimuru_ui/void_vault_panel.xml",
        bgimage = "void_vault_panel.tex",
    },
    type = "chest",
    openlimit = 1,
    itemtestfn = function(_, item)
        return item ~= nil and item.replica ~= nil and item.replica.inventoryitem ~= nil
            and not item:HasTag("_container")
    end,
}
containers.params.rimuru_oath_satchel = {
    widget = {
        numslots = 9,
        slotpos = MakeStomachLayout(3, 3),
        animbank = "ui_chest_3x3",
        animbuild = "ui_chest_3x3",
        pos = Vector3(0, 190, 0),
        side_align_tip = 100,
    },
    type = "chest",
    openlimit = 1,
    itemtestfn = function(_, item)
        return item ~= nil and item.components.inventoryitem ~= nil
            and not item:HasTag("_container")
    end,
}
containers.MAXITEMSLOTS = math.max(containers.MAXITEMSLOTS, 51)

local StorageSlots = require "rimuru_storage_slots"
AddPrefabPostInit("rimuru_stomach_space", function(inst)
    local old_replicated = inst.OnEntityReplicated
    inst.OnEntityReplicated = function(stomach, ...)
        if old_replicated ~= nil then old_replicated(stomach, ...) end
        StorageSlots.Install(stomach.replica.container, false)
    end
    StorageSlots.Install(inst.replica.container, false)
    if TheWorld.ismastersim then
        StorageSlots.Install(inst.components.container, true)
    end
end)

if not TheNet:IsDedicated() then
    local ImageButton = require "widgets/imagebutton"
    local Text = require "widgets/text"
    local AddPageDragSurface = require "widgets/rimuru_draghandle"
    require("rimuru_page_input").Install(env)
    AddClassPostConstruct("widgets/containerwidget", function(self)
        -- Native slots/buttons sit above this background-only drag surface.
        self._rimuru_stomach_drag_surface = AddPageDragSurface(self, 1024, 1024)
        self._rimuru_stomach_drag_surface:Hide()
        local old_open = self.Open
        local old_close = self.Close
        local function ShowStomachPage(widget)
            if widget._rimuru_stomach_page == nil then return end
            local page = widget._rimuru_stomach_page
            local capacity = widget._rimuru_stomach_capacity or 9
            for slot, view in pairs(widget.inv) do
                if slot == 31 or (page == 1 and slot <= math.min(capacity, 30))
                    or (page == 2 and slot >= 32 and slot <= 51) then
                    view:Show()
                else
                    view:Hide()
                end
            end
            if widget._rimuru_page_button ~= nil then
                widget._rimuru_page_button:SetText(page == 1 and L("第1/2页  ▶") or L("◀  第2/2页"))
            end
        end
        self.Close = function(widget, ...)
            if widget._rimuru_stomach_drag_surface ~= nil then
                if widget._rimuru_stomach_page ~= nil then
                    widget._rimuru_stomach_saved_pos = widget:GetPosition()
                end
                widget._rimuru_stomach_drag_surface:Hide()
            end
            if widget._rimuru_page_button ~= nil then
                widget._rimuru_page_button:Kill()
                widget._rimuru_page_button = nil
            end
            if widget._rimuru_vault_controls ~= nil then
                for _, control in ipairs(widget._rimuru_vault_controls) do
                    control:Kill()
                end
                widget._rimuru_vault_controls = nil
            end
            if widget._rimuru_sword_label ~= nil then
                widget._rimuru_sword_label:Kill()
                widget._rimuru_sword_label = nil
            end
            if widget._rimuru_stomach_close ~= nil then
                widget._rimuru_stomach_close:Kill()
                widget._rimuru_stomach_close = nil
            end
            widget._rimuru_stomach_page = nil
            widget._rimuru_stomach_capacity = nil
            return old_close(widget, ...)
        end
        self.Open = function(widget, container, doer, ...)
            local result = old_open(widget, container, doer, ...)
            if container ~= nil and container.prefab == "rimuru_oath_vault_page" then
                local netindex = container._rimuru_vault_index
                local current = netindex ~= nil and netindex:value() or 1
                widget._rimuru_vault_controls = {}
                local label = widget:AddChild(Text(BODYTEXTFONT, 27,
                    L("虚空宝箱") .. "  " .. tostring(current) .. "/10",
                    { .84, .76, 1, 1 }))
                label:SetPosition(0, 285)
                table.insert(widget._rimuru_vault_controls, label)
                for _, direction in ipairs({ -1, 1 }) do
                    local nextpage = current + direction
                    local button = widget:AddChild(ImageButton("images/ui.xml",
                        "button_small.tex", "button_small_over.tex",
                        "button_small_disabled.tex"))
                    button:SetPosition(direction * 95, -250)
                    button:SetText(direction < 0 and L("上一页") or L("下一页"))
                    if nextpage < 1 or nextpage > 10 then
                        button:Disable()
                    else
                        button:SetOnClick(function()
                            SendModRPCToServer(MOD_RPC.rimuru_playtest.oath_vault_page,
                                nextpage)
                        end)
                    end
                    table.insert(widget._rimuru_vault_controls, button)
                end
                local closebutton = widget:AddChild(ImageButton("images/ui.xml",
                    "button_small.tex", "button_small_over.tex", "button_small_disabled.tex"))
                closebutton:SetPosition(245, 285)
                closebutton:SetText(L("关闭"))
                closebutton:SetOnClick(function()
                    SendModRPCToServer(MOD_RPC.rimuru_playtest.oath_vault_close)
                end)
                table.insert(widget._rimuru_vault_controls, closebutton)
                return result
            end
            if container == nil or container.prefab ~= "rimuru_stomach_space" then
                return result
            end
            if widget._rimuru_stomach_saved_pos ~= nil then
                widget:SetPosition(widget._rimuru_stomach_saved_pos)
            end
            widget._rimuru_stomach_drag_surface:Show()
            widget._rimuru_stomach_close = widget:AddChild(ImageButton("images/ui.xml",
                "button_small.tex", "button_small_over.tex", "button_small_disabled.tex"))
            widget._rimuru_stomach_close:SetPosition(285, 285)
            widget._rimuru_stomach_close:SetText("×")
            widget._rimuru_stomach_close:SetTextSize(30)
            widget._rimuru_stomach_close:SetHoverText(L("关闭胃袋"))
            widget._rimuru_stomach_close._rimuru_stomach_page_control = true
            widget._rimuru_stomach_close:SetOnClick(function()
                if container:IsValid() and container.replica.container ~= nil then
                    container.replica.container:Close()
                end
            end)
            widget._rimuru_sword_label = widget:AddChild(Text(BODYTEXTFONT, 21,
                L("龙魔刀槽位"), { .85, .78, .62, 1 }))
            widget._rimuru_stomach_capacity = GetStomachCapacity(container, doer)
            widget._rimuru_sword_label:SetPosition(
                widget._rimuru_stomach_capacity == 9 and 180 or 252, 119)
            widget._rimuru_stomach_page = 1
            if widget._rimuru_stomach_capacity >= 50 then
                widget._rimuru_page_button = widget:AddChild(ImageButton("images/ui.xml",
                    "button_small.tex", "button_small_over.tex", "button_small_disabled.tex"))
                -- The lower edge overlaps expanded equipment HUDs. Keep paging
                -- in the upper margin and route it before external drag handlers.
                widget._rimuru_page_button:SetPosition(0, 285)
                widget._rimuru_page_button._rimuru_stomach_page_control = true
                widget._rimuru_page_button:MoveToFront()
                widget._rimuru_page_button:SetOnClick(function()
                    widget._rimuru_stomach_page = widget._rimuru_stomach_page == 1 and 2 or 1
                    ShowStomachPage(widget)
                end)
            end
            ShowStomachPage(widget)
            return result
        end
    end)

end

local require = GLOBAL.require
local STRINGS = GLOBAL.STRINGS
local MIMIC_DEFS = require "rimuru_mimic_defs"
TUNING.RIMURU_MODNAME = modname

-- Some container-install actions can survive for one UI frame after their
-- active inventory item disappears (for example when damage interrupts a
-- restricted mimic action). Vanilla's label callback assumes invobject still
-- exists and crashes in actions.lua. Treat that stale action as label-less;
-- the picker will replace it on its next update.
if ACTIONS.CONTAINER_INSTALL_ITEM ~= nil
    and ACTIONS.CONTAINER_INSTALL_ITEM.strfn ~= nil
    and not ACTIONS.CONTAINER_INSTALL_ITEM._rimuru_nil_guard then
    ACTIONS.CONTAINER_INSTALL_ITEM._rimuru_nil_guard = true
    local old_container_install_strfn = ACTIONS.CONTAINER_INSTALL_ITEM.strfn
    ACTIONS.CONTAINER_INSTALL_ITEM.strfn = function(act, ...)
        if act == nil or act.invobject == nil then
            return nil
        end
        return old_container_install_strfn(act, ...)
    end
end

-- 所有服务端能力阈值都从模组配置读取；组件只使用 TUNING，保证
-- 新建世界、专用服务器和客户端显示共享同一套数值。
TUNING.RIMURU_FLIGHT_THRESHOLD = GetModConfigData("flight_threshold") or 5
TUNING.RIMURU_REGEN_FOOD_THRESHOLD = GetModConfigData("regen_food_threshold") or 5
TUNING.RIMURU_REGEN_MEAT_THRESHOLD = GetModConfigData("regen_meat_threshold") or 20
TUNING.RIMURU_REGEN_DISH_THRESHOLD = GetModConfigData("regen_dish_threshold") or 50
TUNING.RIMURU_WATER_THRESHOLD = GetModConfigData("water_threshold") or 10
TUNING.RIMURU_AWAKENED_ATTACK_MULTIPLIER = GetModConfigData("awakened_attack_multiplier") or 10
TUNING.RIMURU_AWAKENED_SPEED_MULTIPLIER = GetModConfigData("awakened_speed_multiplier") or 2
TUNING.RIMURU_BIO_ARMOR_1_FIXED = GetModConfigData("bio_armor_1_fixed") or 30
TUNING.RIMURU_BIO_ARMOR_1_RATIO = GetModConfigData("bio_armor_1_ratio") or 0
TUNING.RIMURU_BIO_ARMOR_2_FIXED = GetModConfigData("bio_armor_2_fixed") or 50
TUNING.RIMURU_BIO_ARMOR_2_RATIO = GetModConfigData("bio_armor_2_ratio") or 0
TUNING.RIMURU_BIO_ARMOR_3_FIXED = GetModConfigData("bio_armor_3_fixed") or 50
TUNING.RIMURU_BIO_ARMOR_3_RATIO = GetModConfigData("bio_armor_3_ratio") or 0.8
TUNING.RIMURU_MAX_HEALTH_LIMIT = GetModConfigData("max_health_limit") or 1000
TUNING.RIMURU_MAX_MAGIC_LIMIT = GetModConfigData("max_magic_limit") or 10000
TUNING.RIMURU_DESTINY_LUCKY_THRESHOLD = GetModConfigData("destiny_lucky_threshold") or 5
TUNING.RIMURU_DESTINY_KRAMPUS_THRESHOLD = GetModConfigData("destiny_krampus_threshold") or 5
TUNING.RIMURU_ELECTRIC_THRESHOLD = GetModConfigData("electric_threshold") or 10
TUNING.RIMURU_DEMON_AURA_VISUAL = GetModConfigData("demon_aura_visual", true) ~= false
TUNING.RIMURU_ICEHOUND_THRESHOLD = GetModConfigData("icehound_threshold") or 10
TUNING.RIMURU_FIREHOUND_THRESHOLD = GetModConfigData("firehound_threshold") or 10
TUNING.RIMURU_RABBIT_THRESHOLD = GetModConfigData("rabbit_threshold") or 5
TUNING.RIMURU_MIMIC_THRESHOLD = GetModConfigData("mimic_threshold") or 10
TUNING.RIMURU_DEVOUR_EXECUTE_PERCENT = (GetModConfigData("devour_execute_percent") or 15) / 100
TUNING.RIMURU_DEVOUR_EXECUTE_HEALTH = GetModConfigData("devour_execute_health") or 100
local function NormalizeConfiguredKey(key, fallback)
    key = type(key) == "number" and key or fallback
    -- 兼容0.15.0错误写入的ASCII大写键码及玩家已经保存的配置。
    return key >= 65 and key <= 90 and key + 32 or key
end
TUNING.RIMURU_SAGE_KEY = NormalizeConfiguredKey(GetModConfigData("sage_key"), KEY_V)
TUNING.RIMURU_FLIGHT_KEY = NormalizeConfiguredKey(GetModConfigData("flight_key"), KEY_R)
TUNING.RIMURU_MIMIC_KEY = NormalizeConfiguredKey(GetModConfigData("mimic_key"), KEY_M)
TUNING.RIMURU_OATH_MANAGEMENT_KEY = NormalizeConfiguredKey(GetModConfigData("oath_management_key"), KEY_F1)
TUNING.RIMURU_MAGIC_KEY = NormalizeConfiguredKey(GetModConfigData("magic_key"), KEY_C)
TUNING.RIMURU_BOSS_SKILL_KEY = NormalizeConfiguredKey(GetModConfigData("boss_skill_key"), KEY_B)
TUNING.RIMURU_BOSS_SECONDARY_SKILL_KEY = NormalizeConfiguredKey(GetModConfigData("boss_secondary_skill_key"), KEY_H)
TUNING.RIMURU_NIGHTVISION_KEY = NormalizeConfiguredKey(GetModConfigData("nightvision_key"), KEY_N)
TUNING.RIMURU_NIGHTVISION_RADIUS = GetModConfigData("nightvision_radius") or 24
TUNING.RIMURU_NIGHTVISION_INTENSITY = GetModConfigData("nightvision_intensity") or .82
TUNING.RIMURU_GUIDE_FONT_SCALE = GetModConfigData("guide_font_scale") or 1.15
TUNING.RIMURU_STARTING_SKILL_POINTS = math.min(9, math.max(0,
    tonumber(GetModConfigData("starting_skill_points")) or 3))
TUNING.RIMURU_PALACE_EXIT_OFFSET_X = GetModConfigData("palace_exit_offset_x") or 0
TUNING.RIMURU_PALACE_EXIT_OFFSET_Z = GetModConfigData("palace_exit_offset_z") or -.65
-- 本地开发目录默认开放三种测试魔法；Steam 下载目录名为
-- workshop-<id>，因此工坊版仍严格使用技能树和事件解锁条件。
TUNING.RIMURU_LOCAL_TEST_MAGIC = modname == "rimuru_playtest"
modimport("modmain_local_debug.lua")

-- The character select screen lines
local rimuru_text = require "rimuru_text_config"
STRINGS.CHARACTER_TITLES.rimuru_playtest = rimuru_text.title
STRINGS.CHARACTER_NAMES.rimuru_playtest = rimuru_text.name
STRINGS.CHARACTER_DESCRIPTIONS.rimuru_playtest = rimuru_text.description
STRINGS.CHARACTER_QUOTES.rimuru_playtest = rimuru_text.quote
STRINGS.CHARACTER_SURVIVABILITY.rimuru_playtest = rimuru_text.survivability

-- Custom speech strings
-- 只保存利姆鲁专属中文台词；尚未定制的项目继承当前语言下的
-- 通用角色台词，避免整份 Wilson 英文模板覆盖中文本地化。
local rimuru_speech = require "speech_rimuru_cn"
local function ApplySpeechFallback(overrides, defaults)
    if defaults == nil then
        return overrides
    end
    for key, value in pairs(overrides) do
        if type(value) == "table" and type(defaults[key]) == "table" then
            ApplySpeechFallback(value, defaults[key])
        end
    end
    return setmetatable(overrides, { __index = defaults })
end
ApplySpeechFallback(rimuru_speech, STRINGS.CHARACTERS.GENERIC)
STRINGS.CHARACTERS.RIMURU_PLAYTEST = rimuru_speech

-- The character's name as appears in-game 
STRINGS.NAMES.RIMURU_PLAYTEST = L("利姆鲁·特恩佩斯特")
STRINGS.NAMES.RIMURU_STOMACH_SPACE = L("胃袋·星界囊")
STRINGS.NAMES.RIMURU_VOID_CHEST = L("虚空宝箱")
STRINGS.NAMES.RIMURU_OATH_SATCHEL = L("魔物背包")
STRINGS.NAMES.RIMURU_SWORD = L("龙魔刀")
STRINGS.NAMES.RIMURU_DRAGON_CORE = L("龙魔核")
STRINGS.RECIPE_DESC.RIMURU_DRAGON_CORE = L("六色宝石与彩虹宝石凝成的刀核。")
STRINGS.NAMES.RIMURU_SAGE_GUIDE = L("大贤者的锦囊")
STRINGS.NAMES.RIMURU_PORTABLE_HOUSE = L("魔王寝宫")
STRINGS.NAMES.RIMURU_PORTABLE_HOUSE_PACKED = L("魔王寝宫")
STRINGS.NAMES.RIMURU_PALACE_INTERIOR = L("魔王寝宫出口")
STRINGS.NAMES.RIMURU_PALACE_EXIT = L("魔王寝宫出口")
STRINGS.RECIPE_DESC.RIMURU_PORTABLE_HOUSE_PACKED = L("制作可随身携带并放置的唯一魔王寝宫。")
STRINGS.CHARACTERS.GENERIC.DESCRIBE.RIMURU_PORTABLE_HOUSE = L("宏伟的魔王寝宫，里面似乎另有空间。")
STRINGS.CHARACTERS.RIMURU_PLAYTEST.DESCRIBE.RIMURU_PORTABLE_HOUSE = L("告。魔王寝宫的空间已经稳定，可以进入。")
STRINGS.CHARACTERS.GENERIC.DESCRIBE.RIMURU_SWORD = L("神话级武器，永不损坏的刀。")
STRINGS.CHARACTERS.RIMURU_PLAYTEST.DESCRIBE.RIMURU_SWORD = L("神话级武器，永不损坏的刀。")
STRINGS.CHARACTERS.GENERIC.DESCRIBE.RIMURU_DRAGON_CORE = L("六色宝石凝成的龙魔核。")
STRINGS.CHARACTERS.RIMURU_PLAYTEST.DESCRIBE.RIMURU_DRAGON_CORE = L("告。可镶入龙魔刀，释放三系剑气。")
STRINGS.CHARACTERS.GENERIC.DESCRIBE.RIMURU_SAGE_GUIDE = L("记录解析来源、能力效果与使用方法的锦囊。")
STRINGS.CHARACTERS.RIMURU_PLAYTEST.DESCRIBE.RIMURU_SAGE_GUIDE = L("大贤者整理好的能力说明与生物图鉴。")
STRINGS.SKIN_NAMES.rimuru_playtest_none = L("利姆鲁")

-- Reserved character-specific crafting category. Recipes added later can use
-- AddRecipe2(..., { "RIMURU" }) to appear here.
STRINGS.UI.CRAFTING_FILTERS.RIMURU = L("利姆鲁专属")
AddRecipeFilter({
    name = "RIMURU",
    atlas = "images/rimuru_ui/magic.xml",
    image = "magic.tex",
    image_size = 64,
})
AddRecipe2("rimuru_portable_house_packed",
    { Ingredient("boards", 8), Ingredient("cutstone", 4), Ingredient("bluegem", 1) },
    TECH.MAGIC_TWO,
    { atlas = "images/inventoryimages/rimuru_portable_house.xml",
      image = "rimuru_portable_house.tex" },
    { "RIMURU" })
AddRecipe2("rimuru_dragon_core",
    { Ingredient("redgem", 1), Ingredient("yellowgem", 1),
      Ingredient("bluegem", 1), Ingredient("purplegem", 1),
      Ingredient("orangegem", 1), Ingredient("greengem", 1),
      Ingredient("opalpreciousgem", 1) },
    TECH.NONE,
    { atlas = "images/inventoryimages/rimuru_dragon_core.xml",
      image = "rimuru_dragon_core.tex", builder_tag = "rimuru" },
    { "RIMURU" })

modimport("scripts/rimuru_lumber_integration.lua")
modimport("scripts/rimuru_production_integration.lua")

-- 选人界面的三维和初始携带物。实际人物属性也统一引用这三个数值。
TUNING.RIMURU_PLAYTEST_HEALTH = 150
TUNING.RIMURU_PLAYTEST_HUNGER = 150
TUNING.RIMURU_PLAYTEST_SANITY = 200
TUNING.GAMEMODE_STARTING_ITEMS.DEFAULT.RIMURU_PLAYTEST = { "rimuru_stomach_space", "rimuru_sword", "rimuru_sage_guide" }
TUNING.STARTING_ITEM_IMAGE_OVERRIDE["rimuru_stomach_space"] = {
    atlas = "images/inventoryimages/rimuru_stomach_space.xml",
    image = "rimuru_stomach_space.tex",
}
TUNING.STARTING_ITEM_IMAGE_OVERRIDE["rimuru_sage_guide"] = {
    atlas = "images/inventoryimages/rimuru_sage_guide.xml",
    image = "rimuru_sage_guide.tex",
}
TUNING.STARTING_ITEM_IMAGE_OVERRIDE["rimuru_sword"] = {
    atlas = "images/inventoryimages/rimuru_sword.xml",
    image = "rimuru_sword.tex",
}

-- The skins shown in the cycle view window on the character select screen.
-- A good place to see what you can put in here is in skinutils.lua, in the function GetSkinModes
local skin_modes = {
    { 
        type = "ghost_skin",
        anim_bank = "ghost",
        idle_anim = "idle", 
        scale = 0.75, 
        offset = { 0, -25 } 
    },
}

-- Add mod character to mod character list. Also specify a gender. Possible genders are MALE, FEMALE, ROBOT, NEUTRAL, and PLURAL.
-- skin_modes only drives the client character-select puppet. Dedicated servers
-- do not render it; passing the table there forces an unnecessary scan of all
-- native character name textures and can fail on server-only installations.
AddModCharacter("rimuru_playtest", "NEUTRAL", TheNet:IsDedicated() and nil or skin_modes)

-- Minimal native skill-tree registration. Acquired devour abilities are stored
-- separately and never consume insight points.
local skilltree_defs = require("prefabs/skilltree_defs")
local skilltree_data = require("prefabs/skilltree_rimuru_playtest")(skilltree_defs.FN)
skilltree_defs.CreateSkillTreeFor("rimuru_playtest", skilltree_data.SKILLS)
modimport("scripts/rimuru_skilltree_rules.lua")
skilltree_defs.SKILLTREE_ORDERS.rimuru_playtest = skilltree_data.ORDERS
STRINGS.SKILLTREE.PANELS.PREDATOR = L("捕食者")
STRINGS.SKILLTREE.PANELS.SAGE = L("大贤者")
STRINGS.SKILLTREE.PANELS.STOMACH = L("胃袋")
STRINGS.SKILLTREE.PANELS.OATH = L("誓约")
skilltree_defs.SKILLTREE_METAINFO.rimuru_playtest.BACKGROUND_SETTINGS = {
    tint_bright = false, tint_dim = false,
}
RegisterSkilltreeBGForCharacter("images/rimuru_ui/rimuru_playtest_background.xml", "rimuru_playtest")
RegisterSkilltreeIconsAtlas("images/rimuru_ui/sage.xml", "sage.tex")
RegisterSkilltreeIconsAtlas("images/rimuru_ui/mimic.xml", "mimic.tex")
RegisterSkilltreeIconsAtlas("images/inventoryimages/rimuru_stomach_space.xml", "rimuru_stomach_space.tex")

if not TheNet:IsDedicated() then
    AddClassPostConstruct("widgets/redux/skilltreewidget", function(self)
        if self.target ~= "rimuru_playtest" then return end
        local info = self.root.infopanel
        info.bg:SetTexture("images/rimuru_ui/rimuru_skilltree_info.xml", "rimuru_skilltree_info.tex")
        info.bg:ScaleToSize(470, 130)
        info.activatedbg:SetTexture("images/rimuru_ui/rimuru_skilltree_info.xml", "rimuru_skilltree_info.tex")
        info.activatedbg:ScaleToSize(196, 52)
        info.title:SetColour(.68, .91, 1, 1)
        info.desc:SetColour(.87, .94, 1, 1)
        info.intro:SetColour(.68, .91, 1, 1)
        info.activatedtext:SetColour(.87, .94, 1, 1)
    end)
end

-- The palace is a fixed world structure. Its interior lives in a private,
-- map-external rectangle and is assembled from one-frame static art.
local function GetRimuruPalaceCenter()
    local width, height = TheWorld.Map:GetSize()
    return width * 2 - 32, height * 2 - 32
end
local function IsInRimuruPalace(x, z)
    local palace_x, palace_z = GetRimuruPalaceCenter()
    return x ~= nil and z ~= nil
        -- Deliberately larger than every allowed calibration value. Players
        -- must never leave valid ground before reaching a calibrated airwall.
        and x >= palace_x - 45 and x <= palace_x + 45
        and z >= palace_z - 35 and z <= palace_z + 35
end

local RIMURU_ENTER_PALACE = Action({ distance = 4, priority = 25 })
RIMURU_ENTER_PALACE.id = "RIMURU_ENTER_PALACE"
RIMURU_ENTER_PALACE.str = L("进入魔王寝宫")
RIMURU_ENTER_PALACE.fn = function(act)
    local portal = act.target ~= nil and act.target.components.rimuru_palace_portal or nil
    return portal ~= nil and portal:Use(act.doer) or false
end
AddAction(RIMURU_ENTER_PALACE)
STRINGS.ACTIONS.RIMURU_ENTER_PALACE = L("进入魔王寝宫")
AddStategraphActionHandler("wilson", ActionHandler(RIMURU_ENTER_PALACE, "doshortaction"))
AddStategraphActionHandler("wilson_client", ActionHandler(RIMURU_ENTER_PALACE, "doshortaction"))

local RIMURU_EXIT_PALACE = Action({ distance = 3, priority = 25 })
RIMURU_EXIT_PALACE.id = "RIMURU_EXIT_PALACE"
RIMURU_EXIT_PALACE.str = L("返回魔法阵")
RIMURU_EXIT_PALACE.fn = function(act)
    local portal = act.target ~= nil and act.target.components.rimuru_palace_portal or nil
    return portal ~= nil and portal:Use(act.doer) or false
end
AddAction(RIMURU_EXIT_PALACE)
STRINGS.ACTIONS.RIMURU_EXIT_PALACE = L("返回魔法阵")
AddStategraphActionHandler("wilson", ActionHandler(RIMURU_EXIT_PALACE, "doshortaction"))
AddStategraphActionHandler("wilson_client", ActionHandler(RIMURU_EXIT_PALACE, "doshortaction"))

local RIMURU_PACK_PALACE = Action({ distance = 4, priority = 26 })
RIMURU_PACK_PALACE.id = "RIMURU_PACK_PALACE"
RIMURU_PACK_PALACE.str = L("收起魔王寝宫")
RIMURU_PACK_PALACE.fn = function(act)
    local doer, house = act.doer, act.target
    if doer == nil or doer.prefab ~= "rimuru_playtest"
        or house == nil or not house:IsValid()
        or not house:HasTag("rimuru_palace_enter") then return false end
    local registry = TheWorld.components.rimuru_palace_registry
    if registry ~= nil and registry:HasOccupants() then
        if doer.components.talker ~= nil then
            doer.components.talker:Say(L("《告。寝宫内仍有人，无法收起。》"))
        end
        return false
    end
    local packed = SpawnPrefab("rimuru_portable_house_packed")
    if packed == nil then return false end
    local x, y, z = house.Transform:GetWorldPosition()
    house:Remove()
    if doer.components.inventory == nil
        or not doer.components.inventory:GiveItem(packed) then
        packed.Transform:SetPosition(x, y, z)
    end
    return true
end
local VoidLayout = require "rimuru_void_layout"
local original_GetTemperatureAtXZ = GLOBAL.GetTemperatureAtXZ
if type(original_GetTemperatureAtXZ) == "function" then
    GLOBAL.GetTemperatureAtXZ = function(x, z, ...)
        if VoidLayout.Contains(x, z) then return 21 end
        return original_GetTemperatureAtXZ(x, z, ...)
    end
end
AddAction(RIMURU_PACK_PALACE)
STRINGS.ACTIONS.RIMURU_PACK_PALACE = L("收起魔王寝宫")
AddStategraphActionHandler("wilson", ActionHandler(RIMURU_PACK_PALACE, "doshortaction"))
AddStategraphActionHandler("wilson_client", ActionHandler(RIMURU_PACK_PALACE, "doshortaction"))

-- The action picker below returns a single stable left-click action. The old
-- component action briefly competed with INSPECT and disappeared as the hover
-- target changed across the oversized art.

local palace_camera_state = nil
local PALACE_AMBIENT_COLOUR = Point(.30, .30, .30)

local function UpdateRimuruPalaceCamera(inst)
    if ThePlayer == nil or inst ~= ThePlayer or TheCamera == nil then
        return
    end
    local inside = inst._rimuru_in_palace ~= nil and inst._rimuru_in_palace:value()
    local void_slot = inst._rimuru_void_slot ~= nil and inst._rimuru_void_slot:value() or 0
    local room_kind = void_slot > 0 and "void" or inside and "palace" or nil
    if room_kind ~= nil and palace_camera_state == nil then
        palace_camera_state = {
            target = TheCamera.target,
            heading = TheCamera:GetHeadingTarget(),
            distance = TheCamera:GetDistance(),
            fov = TheCamera:GetFOV(),
            controllable = TheCamera:IsControllable(),
        }
        -- Hold the entire interior in frame while the player moves through it.
        TheCamera:SetControllable(false)
        local room = nil
        if void_slot > 0 then
            local cx, cz = VoidLayout.Center(void_slot)
            for _, candidate in ipairs(TheSim:FindEntities(cx, 0, cz, 4,
                { "rimuru_void_room_anchor" })) do
                room = candidate
                break
            end
        else
            room = TheSim:FindFirstEntityWithTag("rimuru_palace_room_anchor")
        end
        if room ~= nil then TheCamera:SetTarget(room) end
        TheCamera:SetHeadingTarget(0)
        TheCamera:SetDistance(void_slot > 0 and 42 or 50)
        TheCamera:SetFOV(35)
        TheCamera:Snap()
        TheWorld:PushEvent("overrideambientlighting", PALACE_AMBIENT_COLOUR)
        palace_camera_state.room_kind = room_kind
    elseif room_kind ~= nil and palace_camera_state ~= nil
        and palace_camera_state.room_kind ~= room_kind then
        palace_camera_state.room_kind = room_kind
        local cx, cz = VoidLayout.Center(void_slot)
        local room = void_slot > 0 and TheSim:FindEntities(cx, 0, cz, 4,
            { "rimuru_void_room_anchor" })[1]
            or TheSim:FindFirstEntityWithTag("rimuru_palace_room_anchor")
        if room ~= nil then TheCamera:SetTarget(room) end
        TheCamera:SetDistance(void_slot > 0 and 42 or 50)
        TheCamera:Snap()
    elseif room_kind == nil and palace_camera_state ~= nil then
        TheCamera:SetTarget(palace_camera_state.target ~= nil
            and palace_camera_state.target:IsValid() and palace_camera_state.target
            or ThePlayer)
        TheCamera:SetHeadingTarget(palace_camera_state.heading or 45)
        TheCamera:SetDistance(palace_camera_state.distance or 30)
        TheCamera:SetFOV(palace_camera_state.fov or 35)
        TheCamera:SetControllable(palace_camera_state.controllable ~= false)
        TheCamera:Snap()
        TheWorld:PushEvent("overrideambientlighting", nil)
        palace_camera_state = nil
    end
end

AddPlayerPostInit(function(inst)
    inst._rimuru_in_palace = net_bool(inst.GUID, "rimuru.in_palace", "rimuru_palace_dirty")
    inst._rimuru_void_slot = net_tinybyte(inst.GUID, "rimuru.void_slot", "rimuru_void_dirty")
    if TheWorld.ismastersim then
        inst:AddComponent("rimuru_palace_traveller")
        if inst.prefab == "rimuru_playtest" then inst:AddComponent("rimuru_void_traveller") end
        if inst.prefab == "rimuru_playtest" then
            inst:ListenForEvent("player_despawn", function(player)
                local oath = player.components.rimuru_oathbook
                if oath ~= nil then
                    oath:EndNaming()
                    oath:RecallAll()
                end
                local registry = TheWorld.components.rimuru_progress_registry
                if registry ~= nil then registry:Capture(player) end
            end)
        end
        if inst.prefab == "rimuru_playtest" then
            inst:ListenForEvent("death", function(player)
                local oath = player.components.rimuru_oathbook
                if oath ~= nil then
                    oath:EndNaming()
                    oath:RecallAll()
                end
            end)
        end
    end
    if not TheNet:IsDedicated() then
        inst:ListenForEvent("rimuru_palace_dirty", UpdateRimuruPalaceCamera)
        inst:ListenForEvent("rimuru_void_dirty", UpdateRimuruPalaceCamera)
        inst:DoTaskInTime(0, UpdateRimuruPalaceCamera)
    end
end)

AddShardModRPCHandler("rimuru_playtest", "palace_status", function(sender_shard_id, occupied, ever_built, has_entity)
    local registry = TheWorld ~= nil and TheWorld.components.rimuru_palace_registry or nil
    if registry ~= nil then
        registry:SetRemoteState(sender_shard_id, occupied == 1,
            ever_built == 1, has_entity == 1)
    end
end)

AddPrefabPostInit("world", function(inst)
    if TheWorld.ismastersim then
        inst:AddComponent("rimuru_palace_registry")
        inst:AddComponent("rimuru_void_registry")
        inst:AddComponent("rimuru_progress_registry")
        inst:ListenForEvent("ms_newplayerspawned", function(world, player)
            if player ~= nil and player.prefab == "rimuru_playtest" then
                world.components.rimuru_progress_registry:Restore(player)
            end
        end)
        inst:DoPeriodicTask(1, function(world)
            local registry = world.components.rimuru_palace_registry
            local occupied = 0
            local has_entity = TheSim:FindFirstEntityWithTag("rimuru_palace_enter") ~= nil
                or TheSim:FindFirstEntityWithTag("rimuru_palace_packed") ~= nil
            for _, player in ipairs(AllPlayers) do
                local traveller = player.components.rimuru_palace_traveller
                if traveller ~= nil and traveller.inside then
                    occupied = 1
                    break
                end
            end
            for shard_id in pairs(Shard_GetConnectedShards()) do
                SendModRPCToShard(SHARD_MOD_RPC.rimuru_playtest.palace_status,
                    shard_id, occupied, registry.ever_built and 1 or 0,
                    has_entity and 1 or 0)
            end
        end, 0)
    end
    local map_index = getmetatable(inst.Map).__index
    if map_index ~= nil and not map_index._rimuru_palace_ground_patch then
        map_index._rimuru_palace_ground_patch = true
        local old_IsAboveGroundAtPoint = map_index.IsAboveGroundAtPoint
        map_index.IsAboveGroundAtPoint = function(self, x, y, z, ...)
            return (IsInRimuruPalace(x, z) or VoidLayout.Contains(x, z))
                or old_IsAboveGroundAtPoint(self, x, y, z, ...)
        end
        local old_IsVisualGroundAtPoint = map_index.IsVisualGroundAtPoint
        map_index.IsVisualGroundAtPoint = function(self, x, y, z, ...)
            return (IsInRimuruPalace(x, z) or VoidLayout.Contains(x, z))
                or old_IsVisualGroundAtPoint(self, x, y, z, ...)
        end
    end
    if TheWorld.ismastersim then
        inst:DoTaskInTime(0, function()
            if TheSim:FindFirstEntityWithTag("rimuru_palace_enter") ~= nil
                and inst.components.rimuru_palace_registry ~= nil then
                inst.components.rimuru_palace_registry:MarkBuilt()
            end
            if TheSim:FindFirstEntityWithTag("rimuru_palace_room_anchor") == nil then
                local room = SpawnPrefab("rimuru_palace_room_anchor")
                if room ~= nil then
                    local palace_x, palace_z = GetRimuruPalaceCenter()
                    room.Transform:SetPosition(palace_x, 0, palace_z)
                end
            end
            for slot = 1, 4 do
                local cx, cz = VoidLayout.Center(slot)
                if #TheSim:FindEntities(cx, 0, cz, 4,
                    { "rimuru_void_room_anchor" }) == 0 then
                    local room = SpawnPrefab("rimuru_void_room_anchor")
                    if room ~= nil then room:SetSlot(slot) end
                end
            end
        end)
    end
end)

-- Awakening is earned by devouring the Nightmare Werepig.  Strengthen every
-- wild daywalker, including encounters started by other players; its stategraph
-- repeatedly swaps default damage, so use the outgoing modifier instead.
AddPrefabPostInit("daywalker", function(inst)
    if not TheWorld.ismastersim then return end
    if inst.components.health ~= nil then
        inst.components.health:SetMaxHealth(inst.components.health.maxhealth * 10)
    end
    if inst.components.combat ~= nil then
        inst.components.combat.externaldamagemultipliers:SetModifier(inst, 5,
            "rimuru_nightmare_werepig")
    end
end)

AddComponentPostInit("moisture", function(self)
    local old_GetMoistureRate = self.GetMoistureRate
    self.GetMoistureRate = function(component, ...)
        if component.inst._rimuru_in_palace ~= nil
            and component.inst._rimuru_in_palace:value() then
            return 0
        end
        return old_GetMoistureRate(component, ...)
    end
end)

if not TheNet:IsDedicated() then
    AddClassPostConstruct("widgets/controls", function(self)
        local old_ShowMap = self.ShowMap
        self.ShowMap = function(controls, ...)
            if controls.owner ~= nil and controls.owner._rimuru_in_palace ~= nil
                and controls.owner._rimuru_in_palace:value() then
                return
            end
            return old_ShowMap(controls, ...)
        end
        local old_ToggleMap = self.ToggleMap
        self.ToggleMap = function(controls, ...)
            if controls.owner ~= nil and controls.owner._rimuru_in_palace ~= nil
                and controls.owner._rimuru_in_palace:value()
                and controls.owner.HUD ~= nil and not controls.owner.HUD:IsMapScreenOpen() then
                return
            end
            return old_ToggleMap(controls, ...)
        end
    end)
end

-- 稍长于普通交互距离，便于捕食蝴蝶、蜜蜂等持续移动的小型目标。
local RIMURU_DEVOUR = Action({ rmb = true, distance = 6, priority = 10 })
RIMURU_DEVOUR.id = "RIMURU_DEVOUR"
RIMURU_DEVOUR.str = L("吞噬")
RIMURU_DEVOUR.fn = function(act)
    local doer = act.doer
    if doer ~= nil and doer.components.rimuru_devourer ~= nil then
        -- Devour 会自行给出精确的中文成功/失败报告。
        -- 始终消费掉本次动作，避免失败时游戏再说一遍 ACTIONFAIL_GENERIC。
        local succeeded = doer.components.rimuru_devourer:Devour(act.target)
        if succeeded then
            -- net_event 负责洞穴分片世界中的远程客户端；本地事件负责
            -- 无洞穴的房主客户端。只在吞噬成功后播放，避免失败动作误播。
            if doer._rimuru_devour_fx ~= nil then
                doer._rimuru_devour_fx:push()
            end
            if doer._rimuru_devour_anim_seq ~= nil then
                doer._rimuru_devour_anim_seq:set((doer._rimuru_devour_anim_seq:value() + 1) % 256)
            end
            doer:PushEvent("rimuru_devour_visual")
        end
        return true
    end
    return false
end
AddAction(RIMURU_DEVOUR)
STRINGS.ACTIONS.RIMURU_DEVOUR = L("吞噬")

-- 原版检查通常需要 Alt+点击。为龙魔刀额外提供一个明确可见的
-- 物品栏右键动作，便于玩家直接确认专属检查台词。
local RIMURU_OPEN_SWORD = Action({ rmb = true, priority = 1 })
RIMURU_OPEN_SWORD.id = "RIMURU_OPEN_SWORD"
RIMURU_OPEN_SWORD.str = L("查看宝石槽")
RIMURU_OPEN_SWORD.fn = function(act)
    local owner, sword = act.doer, act.invobject
    if owner == nil or sword == nil or sword.prefab ~= "rimuru_sword"
        or sword.components.container == nil
        or sword.components.inventoryitem:GetGrandOwner() ~= owner then return false end
    local container = sword.components.container
    if container:IsOpenedBy(owner) then container:Close(owner) else container:Open(owner) end
    return true
end
AddAction(RIMURU_OPEN_SWORD)
STRINGS.ACTIONS.RIMURU_OPEN_SWORD = L("查看宝石槽")
AddStategraphActionHandler("wilson", ActionHandler(RIMURU_OPEN_SWORD, "doshortaction"))
AddStategraphActionHandler("wilson_client", ActionHandler(RIMURU_OPEN_SWORD, "doshortaction"))

local RIMURU_OPEN_OATH_BAG = Action({ rmb = true, distance = 3, priority = 15 })
RIMURU_OPEN_OATH_BAG.id = "RIMURU_OPEN_OATH_BAG"
RIMURU_OPEN_OATH_BAG.str = L("查看魔物背包")
RIMURU_OPEN_OATH_BAG.fn = function(act)
    local doer, creature = act.doer, act.target
    if doer == nil or creature == nil or creature._rimuru_oath_owner ~= doer
        or creature._rimuru_oath_satchel == nil then return false end
    local bag = creature._rimuru_oath_satchel.components.container
    if bag:IsOpenedBy(doer) then bag:Close(doer) else bag:Open(doer) end
    return true
end
AddAction(RIMURU_OPEN_OATH_BAG)
STRINGS.ACTIONS.RIMURU_OPEN_OATH_BAG = L("查看魔物背包")
AddStategraphActionHandler("wilson", ActionHandler(RIMURU_OPEN_OATH_BAG, "doshortaction"))
AddStategraphActionHandler("wilson_client", ActionHandler(RIMURU_OPEN_OATH_BAG, "doshortaction"))

local RIMURU_COMMAND_OATH = Action({ rmb = true, distance = 3, priority = 16 })
RIMURU_COMMAND_OATH.id = "RIMURU_COMMAND_OATH"
RIMURU_COMMAND_OATH.str = L("指挥魔物")
RIMURU_COMMAND_OATH.fn = function(act)
    local entry = OATH_COMMAND.Resolve(act.doer, act.target)
    if entry == nil or act.doer.userid == nil then return false end
    SendModRPCToClient(CLIENT_MOD_RPC.rimuru_playtest.oath_direct_command,
        act.doer.userid, entry.id, entry.prefab)
    return true
end
AddAction(RIMURU_COMMAND_OATH)
STRINGS.ACTIONS.RIMURU_COMMAND_OATH = L("指挥魔物")
AddStategraphActionHandler("wilson", ActionHandler(RIMURU_COMMAND_OATH, "doshortaction"))
AddStategraphActionHandler("wilson_client", ActionHandler(RIMURU_COMMAND_OATH, "doshortaction"))

local RIMURU_SOCKET_SWORD = Action({ rmb = true, distance = 4, priority = 20 })
RIMURU_SOCKET_SWORD.id = "RIMURU_SOCKET_SWORD"
RIMURU_SOCKET_SWORD.str = L("镶嵌宝石")
RIMURU_SOCKET_SWORD.fn = function(act)
    local owner, sword, gem = act.doer, act.target, act.invobject
    local kind = gem ~= nil and SWORD_ELEMENTS.GEMS[gem.prefab] or nil
    if owner == nil or not owner:HasTag("rimuru") or sword == nil
        or sword.prefab ~= "rimuru_sword" or kind == nil
        or gem.components.inventoryitem == nil
        or gem.components.inventoryitem:GetGrandOwner() ~= owner
        or (sword._rimuru_owner_userid ~= nil
            and sword._rimuru_owner_userid ~= owner.userid) then return false end
    local container = sword.components.container
    if container == nil then return false end
    local current = container:GetItemInSlot(1)
    if current ~= nil and current == gem then return true end
    local incoming = gem.components.inventoryitem:RemoveFromOwner()
    if incoming == nil then return false end
    local oldgem = container:RemoveItemBySlot(1)
    if not container:GiveItem(incoming, 1, nil, false) then
        owner.components.inventory:GiveItem(incoming, nil, owner:GetPosition())
        if oldgem ~= nil then container:GiveItem(oldgem, 1) end
        return false
    end
    if oldgem ~= nil then
        owner.components.inventory:GiveItem(oldgem, nil, owner:GetPosition())
    end
    return true
end
AddAction(RIMURU_SOCKET_SWORD)
STRINGS.ACTIONS.RIMURU_SOCKET_SWORD = L("镶嵌宝石")
AddStategraphActionHandler("wilson", ActionHandler(RIMURU_SOCKET_SWORD, "doshortaction"))
AddStategraphActionHandler("wilson_client", ActionHandler(RIMURU_SOCKET_SWORD, "doshortaction"))

local RIMURU_SHOOT_SLASH = Action({ rmb = true, distance = SWORD_ELEMENTS.SLASH_RANGE, priority = 18 })
RIMURU_SHOOT_SLASH.id = "RIMURU_SHOOT_SLASH"
RIMURU_SHOOT_SLASH.str = L("发射剑气")
RIMURU_SHOOT_SLASH.fn = function(act)
    local doer = act.doer
    local inventory = doer ~= nil and doer.components.inventory or nil
    local sword = inventory ~= nil and inventory:GetEquippedItem(EQUIPSLOTS.HANDS) or nil
    if doer == nil or doer.prefab ~= "rimuru_playtest" or sword == nil
        or sword.prefab ~= "rimuru_sword" or sword._rimuru_gem ~= "rainbow"
        or inventory:GetActiveItem() ~= nil
        or doer:HasTag("rimuru_slime") then return false end
    local point = act:GetActionPoint()
    local x, y, z
    if act.target ~= nil and act.target:IsValid() then
        x, y, z = act.target.Transform:GetWorldPosition()
    elseif point ~= nil then
        x, y, z = point:Get()
    else
        return false
    end
    local ox, _, oz = doer.Transform:GetWorldPosition()
    local dx, dz = x - ox, z - oz
    if dx * dx + dz * dz < .01 then
        local forward = doer.Transform:GetRotation() * DEGREES
        x, z = ox + math.cos(forward) * 5, oz - math.sin(forward) * 5
        dx, dz = x - ox, z - oz
    end
    if dx * dx + dz * dz > (SWORD_ELEMENTS.SLASH_RANGE + .5) ^ 2 then
        return false
    end
    doer:ForceFacePoint(x, y, z)
    local slash = SpawnPrefab("rimuru_sword_slash")
    if slash == nil then return false end
    slash:Launch(doer, sword, SWORD_ELEMENTS.SelectSlashType(sword),
        doer.Transform:GetRotation() * DEGREES, true)
    return true
end
AddAction(RIMURU_SHOOT_SLASH)
STRINGS.ACTIONS.RIMURU_SHOOT_SLASH = L("发射剑气")
AddStategraphActionHandler("wilson", ActionHandler(RIMURU_SHOOT_SLASH, "attack"))
AddStategraphActionHandler("wilson_client", ActionHandler(RIMURU_SHOOT_SLASH, "attack"))

local RIMURU_CHARGE_ITEM = Action({ rmb = true, priority = 2 })
RIMURU_CHARGE_ITEM.id = "RIMURU_CHARGE_ITEM"
RIMURU_CHARGE_ITEM.str = L("魔素充能")
RIMURU_CHARGE_ITEM.fn = function(act)
    local book = act.doer ~= nil and act.doer.components.rimuru_abilitybook or nil
    if book == nil or act.invobject == nil then return false end
    local succeeded, message = book:ChargeItem(act.invobject)
    if act.doer.components.talker ~= nil and message ~= nil then
        act.doer.components.talker:Say(message)
    end
    return succeeded
end
AddAction(RIMURU_CHARGE_ITEM)
STRINGS.ACTIONS.RIMURU_CHARGE_ITEM = L("魔素充能")
AddStategraphActionHandler("wilson", ActionHandler(RIMURU_CHARGE_ITEM, "doshortaction"))
AddStategraphActionHandler("wilson_client", ActionHandler(RIMURU_CHARGE_ITEM, "doshortaction"))

local function CanOfferChargeAction(item, doer)
    local mask = doer ~= nil and doer._rimuru_magic_unlock_mask ~= nil
        and doer._rimuru_magic_unlock_mask:value() or 0
    if item == nil or doer == nil or not doer:HasTag("rimuru") or mask % 2 ~= 1 then
        return false
    end
    local finiteuses = item.replica ~= nil and item.replica.finiteuses or nil
    if finiteuses ~= nil and finiteuses:GetPercent() < 1 then return true end
    local fueled = item.replica ~= nil and item.replica.fueled or nil
    return fueled ~= nil and fueled:GetPercent() < 1
end

local function CanOfferDevourAction(inst, doer)
    -- 开启洞穴后，即使单人游戏也会采用独立客户端和多分片服务端。
    -- 服务端运行时添加的动态 tag 不应作为客户端动作生成的唯一依据；
    -- 以同步 net_bool 为主，同时保留 tag 兼容无洞穴房主路径。
    local slime_active = doer ~= nil
        and ((doer._rimuru_slime ~= nil and doer._rimuru_slime:value())
            or doer:HasTag("rimuru_slime"))
    local target_supported = inst ~= nil
        and (inst:HasTag("_health")
            or (inst.replica ~= nil and inst.replica.inventoryitem ~= nil))
    return inst ~= nil
        and doer ~= nil
        and doer:HasTag("rimuru")
        and slime_active
        and doer:HasTag("rimuru_can_devour")
        and target_supported
        and not inst:HasTag("player")
end

-- 洞穴世界的地表服务端是独立进程。若把同一个模组场景动作注册到
-- 目标的多个组件，兔子、鸟、蝴蝶等实体会同时同步多个模组动作组件
-- ID，并可能使 net_smallbytearray 后方的网络字段反序列化错位。
-- 直接在玩家动作选择器中生成 BufferedAction，不再修改每只生物的
-- modactioncomponents；动作本身仍走 DST 标准的模组动作 RPC 和服务端
-- RIMURU_DEVOUR.fn 校验，客户端不能借此绕过斩杀线或距离。
for _, work_action in ipairs({ ACTIONS.CHOP, ACTIONS.MINE, ACTIONS.DIG, ACTIONS.TILL }) do
    local action = work_action
    local old_work = work_action.fn
    work_action.fn = function(act, ...)
        local doer = act.doer
        local book = doer ~= nil and doer.components ~= nil
            and doer.components.rimuru_abilitybook or nil
        local form = book ~= nil and MIMIC_DEFS.by_id[book.mimic_form] or nil
        local should_animate = TheWorld.ismastersim and form ~= nil
            and form.work_actions ~= nil and form.work_actions[action.id]
        local success, reason = old_work(act, ...)
        if should_animate and success and doer._rimuru_work_seq ~= nil then
            doer._rimuru_work_seq:set((doer._rimuru_work_seq:value() + 1) % 256)
        end
        return success, reason
    end
end

AddComponentPostInit("playeractionpicker", function(picker)
    local old_GetLeftClickActions = picker.GetLeftClickActions
    local old_GetRightClickActions = picker.GetRightClickActions
    local old_GetInventoryActions = picker.GetInventoryActions
    local old_GetUseItemActions = picker.GetUseItemActions
    picker.GetUseItemActions = function(self, target, useitem, right)
        if right and self.inst:HasTag("rimuru") and target ~= nil
            and target:HasTag("rimuru_sword") and useitem ~= nil
            and SWORD_ELEMENTS.GEMS[useitem.prefab] ~= nil then
            return self:SortActionList({ RIMURU_SOCKET_SWORD }, target, useitem)
        end
        return old_GetUseItemActions(self, target, useitem, right)
    end
    picker.GetLeftClickActions = function(self, position, target)
        if target ~= nil and target:HasTag("rimuru_palace_enter")
            and self.inst:GetDistanceSqToInst(target) <= 16 then
            return self:SortActionList({ RIMURU_ENTER_PALACE }, target)
        elseif target ~= nil and target:HasTag("rimuru_palace_exit") then
            if self.inst:GetDistanceSqToInst(target) <= 9 then
                return self:SortActionList({ RIMURU_EXIT_PALACE }, target)
            end
        end
        local original = old_GetLeftClickActions(self, position, target)
        local form_id = self.inst._rimuru_mimic_form_id ~= nil
            and self.inst._rimuru_mimic_form_id:value() or 0
        local form_def = MIMIC_DEFS.forms[form_id]
        local inventory = self.inst.replica ~= nil and self.inst.replica.inventory or nil
        local controller = self.inst.components.playercontroller
        if target ~= nil and form_def ~= nil and form_def.work_actions ~= nil
            and inventory ~= nil and inventory:GetActiveItem() == nil
            and (controller == nil or not controller:IsControlPressed(CONTROL_FORCE_INSPECT)) then
            local work_action = target:HasTag("CHOP_workable") and ACTIONS.CHOP
                or target:HasTag("MINE_workable") and ACTIONS.MINE or nil
            if work_action ~= nil and form_def.work_actions[work_action.id] then
                for _, action in ipairs(original or {}) do
                    if action.action == work_action then return original end
                end
                return self:SortActionList({ work_action }, target)
            end
        end
        return original
    end
    picker.GetRightClickActions = function(self, position, target, spellbook)
        if OATH_COMMAND.CanOffer(self.inst, target) then
            return self:SortActionList({ RIMURU_COMMAND_OATH }, target)
        end
        if target ~= nil and target:HasTag("rimuru_palace_enter")
            and self.inst.prefab == "rimuru_playtest"
            and self.inst:GetDistanceSqToInst(target) <= 16 then
            return self:SortActionList({ RIMURU_PACK_PALACE }, target)
        end
        if CanOfferDevourAction(target, self.inst) then
            return self:SortActionList({ RIMURU_DEVOUR }, target)
        end
        local original = old_GetRightClickActions(self, position, target, spellbook)
        local inventory = self.inst.replica ~= nil and self.inst.replica.inventory or nil
        local sword = inventory ~= nil and inventory:GetEquippedItem(EQUIPSLOTS.HANDS) or nil
        local controller = self.inst.components.playercontroller
        if self.inst.prefab == "rimuru_playtest" and sword ~= nil
            and sword:HasTag("rimuru_sword") and sword._rimuru_gem_net ~= nil
            and sword._rimuru_gem_net:value() == 4
            and inventory:GetActiveItem() == nil
            and spellbook == nil
            and (controller == nil or (controller.placer == nil
                and controller.deployplacer == nil
                and not controller:IsAOETargeting()))
            and not self.inst:HasTag("rimuru_slime")
            and (target ~= nil or #original == 0)
            and (target == nil or (target:HasTag("_combat") and target:HasTag("_health"))) then
            return self:SortActionList({ RIMURU_SHOOT_SLASH }, target or position)
        end
        return original
    end
    picker.GetInventoryActions = function(self, useitem, right)
        if right and CanOfferChargeAction(useitem, self.inst) then
            return self:SortActionList({ RIMURU_CHARGE_ITEM }, nil, useitem)
        end
        if right and useitem ~= nil and useitem.prefab == "rimuru_sword" then
            return self:SortActionList({ RIMURU_OPEN_SWORD }, nil, useitem)
        end
        return old_GetInventoryActions(self, useitem, right)
    end
end)
-- The vanilla medium action enters dolongaction and plays the trap-building
-- loop sound.  The slime already has its own devour animation and FMOD event,
-- so use the silent short-action path to avoid layering the old sound.
AddStategraphActionHandler("wilson", ActionHandler(RIMURU_DEVOUR, "doshortaction"))
AddStategraphActionHandler("wilson_client", ActionHandler(RIMURU_DEVOUR, "doshortaction"))

-- The vanilla pig stategraph handles CHOP but not MINE/PICK. Bunnymen lack
-- work handlers entirely; keep one attack-like animation before applying the
-- queued BufferedAction so work occurs once, at its hit frame.
AddStategraphActionHandler("pig", ActionHandler(ACTIONS.MINE, "chop"))
AddStategraphActionHandler("pig", ActionHandler(ACTIONS.PICK, "pickup"))
AddStategraphActionHandler("bunnyman", ActionHandler(ACTIONS.PICK, "pickup"))
AddStategraphState("bunnyman", State{
    name = "rimuru_oath_work",
    tags = { "busy", "chopping" },
    onenter = function(inst)
        inst.Physics:Stop()
        inst.AnimState:PlayAnimation("atk")
    end,
    timeline = { TimeEvent(13 * FRAMES, function(inst)
        inst:PerformBufferedAction()
    end) },
    events = { EventHandler("animover", function(inst)
        inst.sg:GoToState("idle")
    end) },
})
AddStategraphActionHandler("bunnyman", ActionHandler(ACTIONS.CHOP, "rimuru_oath_work"))
AddStategraphActionHandler("bunnyman", ActionHandler(ACTIONS.MINE, "rimuru_oath_work"))
for _, graph in ipairs({ "pig", "merm", "bunnyman" }) do
    AddStategraphState(graph, State{
        name = "rimuru_oath_tend",
        tags = { "busy" },
        onenter = function(inst)
            inst.Physics:Stop()
            inst.AnimState:PlayAnimation("atk")
        end,
        timeline = { TimeEvent(13 * FRAMES, function(inst)
            local target = inst._rimuru_oath_tend_target
            inst._rimuru_oath_tend_target = nil
            if target ~= nil and target:IsValid()
                and target.components.farmplanttendable ~= nil
                and target.components.farmplanttendable.tendable then
                target.components.farmplanttendable:TendTo(inst)
            end
        end) },
        events = { EventHandler("animover", function(inst)
            inst.sg:GoToState("idle")
        end) },
    })
end

-- Native flight banks use idle/run names and keep body/wings on one clock.
local FlightArt = require "rimuru_flight_art"
AddStategraphPostInit("wilson", FlightArt.InstallGraph)
AddStategraphPostInit("wilson_client", FlightArt.InstallGraph)

local function AddRimuruStability(sg)
    local attacked = sg.events ~= nil and sg.events.attacked or nil
    if attacked ~= nil and attacked.fn ~= nil then
        local old_attacked = attacked.fn
        attacked.fn = function(inst, data, ...)
            if inst.prefab == "rimuru_playtest" and inst:HasTag("electricdamageimmune")
                and data ~= nil and data.stimuli == "electric" then
                return
            end
            if inst:HasTag("rimuru_superarmor")
                and not inst:HasTag("playerghost") then
                inst.SoundEmitter:PlaySound("dontstarve/wilson/hit")
                return
            end
            return old_attacked(inst, data, ...)
        end
    end
    local electrocute = sg.events ~= nil and sg.events.electrocute or nil
    if electrocute ~= nil and electrocute.fn ~= nil then
        local old_electrocute = electrocute.fn
        electrocute.fn = function(inst, data, ...)
            -- Bishop charge sends this event directly even after electric
            -- damage immunity prevented Combat:GetAttacked from dealing damage.
            if inst.prefab == "rimuru_playtest" and inst:HasTag("electricdamageimmune") then
                return
            end
            return old_electrocute(inst, data, ...)
        end
    end
    local knockback = sg.events ~= nil and sg.events.knockback or nil
    if knockback ~= nil and knockback.fn ~= nil then
        local old_knockback = knockback.fn
        knockback.fn = function(inst, data, ...)
            if inst:HasTag("rimuru_knockbackimmune") then
                return
            end
            return old_knockback(inst, data, ...)
        end
    end
end
AddStategraphPostInit("wilson", AddRimuruStability)
AddStategraphPostInit("wilson_client", AddRimuruStability)

-- Restore hover lift after native locomotor writes horizontal velocity.
AddComponentPostInit("locomotor", function(self)
    local old_run_forward = self.RunForward
    if old_run_forward ~= nil then
        self.RunForward = function(self, direct, ...)
            local result = old_run_forward(self, direct, ...)
            local inst = self.inst
            if inst ~= nil and inst:HasTag("rimuru_flying") and inst.Physics ~= nil then
                local vx, _vy, vz = inst.Physics:GetMotorVel()
                local _x, y, _z = inst.Transform:GetWorldPosition()
                inst.Physics:SetMotorVel(vx, (0.65 - y) * 32, vz)
            end
            return result
        end
    end
end)

-- Apply the Great Sage's weak-point roll at the final combat entry, so sword
-- sweeps, elemental hits, projectiles and ordinary attacks share one rule.
AddClientModRPCHandler("rimuru_playtest", "proxy_popup", function(kind, x, y, z)
    if ThePlayer == nil or ThePlayer.HUD == nil or ThePlayer.HUD.controls == nil then return end
    local PopupNumber = require "widgets/popupnumber"
    local label = kind == 1 and L("闪避") or L("暴击")
    local colour = kind == 1 and { .42, .85, 1, 1 } or { 1, .65, .18, 1 }
    local popup = ThePlayer.HUD.controls:AddChild(PopupNumber(ThePlayer, label, 36,
        Vector3(x, y, z), 55, colour, kind == 2))
    popup.text:SetFont(BODYTEXTFONT)
end)

AddClientModRPCHandler("rimuru_playtest", "oath_roster_start", function(page, total, filter)
    local controls = ThePlayer ~= nil and ThePlayer.HUD ~= nil and ThePlayer.HUD.controls or nil
    if controls ~= nil and controls.rimuru_magicwheel ~= nil then
        controls.rimuru_magicwheel:StartOathPage(page, total, filter)
    end
end)

AddClientModRPCHandler("rimuru_playtest", "oath_preview_result",
    function(request_id, target_guid, target_name, cost, current_max)
        if TUNING.RIMURU_OATH_DEBUG then
            print("[RIMURU_OATH]", "preview_reply", request_id,
                target_guid, cost, "pending",
                ThePlayer ~= nil and ThePlayer._rimuru_oath_naming_pending_request or "nil")
        end
        if ThePlayer == nil
            or ThePlayer._rimuru_oath_naming_pending_request ~= request_id then
            return
        end
        ThePlayer._rimuru_oath_naming_pending_request = nil
        if cost <= 0 then return end
        local controls = ThePlayer.HUD ~= nil and ThePlayer.HUD.controls or nil
        if controls ~= nil and controls.rimuru_magicwheel ~= nil then
            controls.rimuru_magicwheel:CancelTargeting(true)
        end
        local Naming = require "widgets/rimuru_oath_naming"
        TheFrontEnd:PushScreen(Naming(target_guid, target_name, cost, current_max))
    end)

AddClientModRPCHandler("rimuru_playtest", "oath_roster_entry",
    function(slot, id, name, prefab, color, boss, active, status, sitekind, healing, filter)
        local controls = ThePlayer ~= nil and ThePlayer.HUD ~= nil and ThePlayer.HUD.controls or nil
        if controls ~= nil and controls.rimuru_magicwheel ~= nil then
            controls.rimuru_magicwheel:AddOathEntry(slot, id, name, prefab, color,
                boss == 1, active == 1, status, sitekind, healing == 1, filter)
        end
    end)

local function ShowProxyPopup(player, kind, target)
    if player == nil or player.userid == nil or target == nil then return end
    local x, y, z = target.Transform:GetWorldPosition()
    SendModRPCToClient(CLIENT_MOD_RPC.rimuru_playtest.proxy_popup,
        player.userid, kind, x, y, z)
end

AddComponentPostInit("combat", function(self)
    local old_do_attack = self.DoAttack
    self.DoAttack = function(combat, ...)
        if combat.inst._rimuru_oath_naming_by ~= nil then return end
        return old_do_attack(combat, ...)
    end
    local old_get_attacked = self.GetAttacked
    self.GetAttacked = function(combat, attacker, damage, weapon, stimuli, spdamage, ...)
        -- Boss specials and ordinary attacks cannot harm their oath keeper or
        -- another creature belonging to the same keeper.
        local oath_owner = attacker ~= nil and attacker._rimuru_oath_owner or nil
        if oath_owner ~= nil and (combat.inst == oath_owner
            or combat.inst._rimuru_oath_owner == oath_owner) then
            return false
        end
        if oath_owner ~= nil and attacker.components.rimuru_oathbound ~= nil
            and not attacker.components.rimuru_oathbound:AllowsCombatTarget(combat.inst) then
            return false
        end
        local victim_aura = combat.inst.components.rimuru_battleaura
        if victim_aura ~= nil and victim_aura.proxy and math.random() < .77 then
            ShowProxyPopup(combat.inst, 1, combat.inst)
            return false
        end
        local attacker_aura = attacker ~= nil and attacker.components ~= nil
            and attacker.components.rimuru_battleaura or nil
        local critical = false
        if attacker_aura ~= nil and attacker_aura.proxy and damage ~= nil
            and damage > 0 and math.random() < .77 then
            critical = true
            damage = damage * 2
            if spdamage ~= nil and spdamage.planar ~= nil then
                local copied = {}
                for key, value in pairs(spdamage) do copied[key] = value end
                spdamage = copied
                spdamage.planar = spdamage.planar * 2
            end
        end
        local hit = old_get_attacked(combat, attacker, damage, weapon, stimuli, spdamage, ...)
        if critical and hit then ShowProxyPopup(attacker, 2, combat.inst) end
        return hit
    end
end)

local function SayRestrictedFormWarning(player)
    if player ~= nil and player.components.talker ~= nil
        and (player._rimuru_last_slime_action_warning == nil
            or GetTime() - player._rimuru_last_slime_action_warning > 2) then
        player._rimuru_last_slime_action_warning = GetTime()
        local book = player.components.rimuru_abilitybook
        player.components.talker:Say(book ~= nil and book.mimic_form ~= "human"
            and L("拟态形态下，我只能使用这个生物本身具备的行动。")
            or L("史莱姆形态下，我只能进行吞噬。"))
    end
end

AddModRPCHandler("rimuru_playtest", "slime_action_warning", function(player)
    if player ~= nil and (player:HasTag("rimuru_slime")
        or (player.components.rimuru_abilitybook ~= nil
            and player.components.rimuru_abilitybook.mimic_form ~= "human")) then
        SayRestrictedFormWarning(player)
    end
end)

-- 形态动作白名单：史莱姆只保留吞噬；拟态只保留原物种确实具备的
-- ATTACK。移动和飞行快捷键不经过 BufferedAction，不受此处影响。
AddComponentPostInit("playercontroller", function(self)
    local old_on_left_click = self.OnLeftClick
    self.OnLeftClick = function(controller, down, ...)
        -- The magic wheel owns the primary click while aiming.  Suppressing
        -- PlayerController here prevents the same click from also producing
        -- WALKTO, while keyboard locomotion remains completely available.
        if down and controller.inst ~= nil
            and controller.inst._rimuru_magic_targeting == true then
            if TUNING.RIMURU_OATH_DEBUG then
                print("[RIMURU_OATH]", "left_control")
            end
            local controls = controller.inst.HUD ~= nil
                and controller.inst.HUD.controls or nil
            local wheel = controls ~= nil and controls.rimuru_magicwheel or nil
            if wheel ~= nil then wheel:TrySelectNamingTarget() end
            controller.actionholdtime = nil
            return
        end
        local inst = controller.inst
        local form_id = inst ~= nil and inst._rimuru_mimic_form_id ~= nil
            and inst._rimuru_mimic_form_id:value() or 0
        local form_def = MIMIC_DEFS.forms[form_id]
        if form_def ~= nil and form_def.is_boss then
            if down then
                SendModRPCToServer(MOD_RPC.rimuru_playtest.boss_mimic_skill)
            end
            controller.actionholdtime = nil
            return
        elseif form_def ~= nil and not form_def.can_attack then
            local hovered = TheInput ~= nil and TheInput:GetWorldEntityUnderMouse() or nil
            if down and hovered == nil then
                SendModRPCToServer(MOD_RPC.rimuru_playtest.mimic_flavor_animation)
                controller.actionholdtime = nil
                return
            end
        end
        return old_on_left_click(controller, down, ...)
    end

    local old_on_right_click = self.OnRightClick
    self.OnRightClick = function(controller, down, ...)
        local inst = controller.inst
        local form_id = inst ~= nil and inst._rimuru_mimic_form_id ~= nil
            and inst._rimuru_mimic_form_id:value() or 0
        local form_def = MIMIC_DEFS.forms[form_id]
        if form_def ~= nil and form_def.is_boss then
            if down then
                SendModRPCToServer(MOD_RPC.rimuru_playtest.boss_mimic_secondary_skill)
            end
            controller.actionholdtime = nil
            return
        elseif form_def ~= nil and not form_def.can_attack then
            local hovered = TheInput ~= nil and TheInput:GetWorldEntityUnderMouse() or nil
            if down and hovered == nil then
                SendModRPCToServer(MOD_RPC.rimuru_playtest.mimic_flavor_animation)
                controller.actionholdtime = nil
                return
            end
        end
        return old_on_right_click(controller, down, ...)
    end

    local old_on_control = self.OnControl
    self.OnControl = function(controller, control, down, ...)
        local proxy_inst = controller.inst
        if proxy_inst ~= nil and proxy_inst._rimuru_proxy_active ~= nil
            and proxy_inst._rimuru_proxy_active:value()
            and (control == CONTROL_ATTACK or control == CONTROL_MOVE_LEFT
                or control == CONTROL_MOVE_RIGHT or control == CONTROL_MOVE_UP
                or control == CONTROL_MOVE_DOWN) then
            if down then
                local now = GetTime()
                controller._rimuru_proxy_press_times = controller._rimuru_proxy_press_times or {}
                local prior = controller._rimuru_proxy_press_times[control]
                controller._rimuru_proxy_press_times[control] = now
                if prior ~= nil and now - prior <= .4 then
                    controller._rimuru_proxy_press_times = {}
                    if TheWorld.ismastersim then
                        proxy_inst.components.rimuru_battleaura:StopProxy()
                    else
                        SendModRPCToServer(MOD_RPC.rimuru_playtest.stop_sage_proxy)
                    end
                end
            end
            return true
        end
        if control == CONTROL_ATTACK then
            local inst = controller.inst
            local form_id = inst ~= nil and inst._rimuru_mimic_form_id ~= nil
                and inst._rimuru_mimic_form_id:value() or 0
            local form_def = MIMIC_DEFS.forms[form_id]
            if form_def ~= nil and form_def.is_boss then
                if down then
                    SendModRPCToServer(MOD_RPC.rimuru_playtest.boss_mimic_wheel_skill, "attack")
                end
                controller.actionholdtime = nil
                return true
            end
        end
        return old_on_control(controller, control, down, ...)
    end

    local old_do_action = self.DoAction
    self.DoAction = function(controller, buffaction, ...)
        local inst = controller.inst
        local form_id = inst ~= nil and inst._rimuru_mimic_form_id ~= nil
            and inst._rimuru_mimic_form_id:value() or 0
        local form_def = MIMIC_DEFS.forms[form_id]
        local slime_blocked = inst ~= nil and inst:HasTag("rimuru_slime")
            and buffaction ~= nil
            and buffaction.action ~= RIMURU_DEVOUR
            and buffaction.action ~= RIMURU_OPEN_OATH_BAG
            and buffaction.action ~= ACTIONS.PICKUP
            and buffaction.action ~= ACTIONS.DROP
            and buffaction.action ~= ACTIONS.LOOKAT
        local mimic_blocked = form_def ~= nil and buffaction ~= nil
            and buffaction.action ~= RIMURU_OPEN_OATH_BAG
            and buffaction.action ~= ACTIONS.PICKUP
            and buffaction.action ~= ACTIONS.DROP
            and buffaction.action ~= ACTIONS.LOOKAT
            and not (buffaction.action == ACTIONS.ATTACK and form_def.can_attack)
            and not (form_def.work_actions ~= nil
                and form_def.work_actions[buffaction.action.id] == true)
        if slime_blocked or mimic_blocked then
            controller.actionholdtime = nil
            if TheWorld.ismastersim then
                SayRestrictedFormWarning(inst)
            elseif inst == ThePlayer then
                SendModRPCToServer(MOD_RPC.rimuru_playtest.slime_action_warning)
            end
            return
        end
        return old_do_action(controller, buffaction, ...)
    end
end)

-- Crafting-menu RPCs can reach Builder without creating a BufferedAction, so
-- enforce the same form restriction on the server as a second line of defence.
AddComponentPostInit("builder", function(self)
    local function IsRestricted()
        local inst = self.inst
        local book = inst ~= nil and inst.components.rimuru_abilitybook or nil
        return inst ~= nil and inst:HasTag("rimuru")
            and (inst:HasTag("rimuru_slime") or (book ~= nil and book.mimic_form ~= "human"))
    end

    local old_make_from_menu = self.MakeRecipeFromMenu
    self.MakeRecipeFromMenu = function(builder, ...)
        local recipe = select(1, ...)
        if TheWorld.ismastersim and recipe ~= nil
            and recipe.name == "rimuru_portable_house_packed"
            and (TheWorld.components.rimuru_palace_registry == nil
                or not TheWorld.components.rimuru_palace_registry:CanBuild()) then
            if builder.inst.components.talker ~= nil then
                builder.inst.components.talker:Say(L("《告。魔王寝宫只能建造一所。》"))
            end
            return false
        end
        if IsRestricted() then
            SayRestrictedFormWarning(builder.inst)
            return false
        end
        return old_make_from_menu(builder, ...)
    end

    local old_make_at_point = self.MakeRecipeAtPoint
    self.MakeRecipeAtPoint = function(builder, ...)
        local recipe = select(1, ...)
        if TheWorld.ismastersim and recipe ~= nil
            and recipe.name == "rimuru_portable_house_packed"
            and (TheWorld.components.rimuru_palace_registry == nil
                or not TheWorld.components.rimuru_palace_registry:CanBuild()) then
            if builder.inst.components.talker ~= nil then
                builder.inst.components.talker:Say(L("《告。魔王寝宫只能建造一所。》"))
            end
            return false
        end
        if IsRestricted() then
            SayRestrictedFormWarning(builder.inst)
            return false
        end
        return old_make_at_point(builder, ...)
    end
end)

-- Temporary input while the slime animation build is still being authored.
AddModRPCHandler("rimuru_playtest", "toggle_slime", function(player)
    if player ~= nil
        and player.prefab == "rimuru_playtest"
        and player.components.rimuru_devourer ~= nil
        and (player._rimuru_last_toggle_time == nil or GetTime() - player._rimuru_last_toggle_time >= 0.25) then
        player._rimuru_last_toggle_time = GetTime()
        player.components.rimuru_devourer:ToggleSlimeMode()
    end
end)

AddModRPCHandler("rimuru_playtest", "toggle_flight", function(player)
    if player ~= nil
        and player.prefab == "rimuru_playtest"
        and player.components.rimuru_abilitybook ~= nil then
        player.components.rimuru_abilitybook:ToggleFlight()
    end
end)

AddModRPCHandler("rimuru_playtest", "toggle_nightvision", function(player)
    if player ~= nil
        and player.prefab == "rimuru_playtest"
        and player.components.rimuru_abilitybook ~= nil then
        player.components.rimuru_abilitybook:ToggleNightVision()
    end
end)

AddModRPCHandler("rimuru_playtest", "set_mimic", function(player, form)
    if player ~= nil and player.prefab == "rimuru_playtest"
        and player.components.rimuru_abilitybook ~= nil then
        if form ~= "human" and player.components.rimuru_devourer ~= nil then
            player.components.rimuru_devourer:SetSlimeMode(false, true, true)
        end
        player.components.rimuru_abilitybook:SetMimicForm(form)
    end
end)

AddModRPCHandler("rimuru_playtest", "boss_mimic_skill", function(player)
    if player ~= nil and player.prefab == "rimuru_playtest"
        and player.components.rimuru_abilitybook ~= nil then
        player.components.rimuru_abilitybook:UseBossMimicSkill()
    end
end)

AddModRPCHandler("rimuru_playtest", "boss_mimic_secondary_skill", function(player)
    if player ~= nil and player.prefab == "rimuru_playtest"
        and player.components.rimuru_abilitybook ~= nil then
        player.components.rimuru_abilitybook:UseBossMimicSecondarySkill()
    end
end)

AddModRPCHandler("rimuru_playtest", "boss_mimic_wheel_skill", function(player, skill_id)
    if player ~= nil and player.prefab == "rimuru_playtest"
        and player.components.rimuru_abilitybook ~= nil
        and type(skill_id) == "string" then
        player.components.rimuru_abilitybook:UseBossWheelSkill(skill_id)
    end
end)

AddModRPCHandler("rimuru_playtest", "mimic_flavor_animation", function(player)
    if player ~= nil and player.prefab == "rimuru_playtest"
        and player.components.rimuru_abilitybook ~= nil then
        player.components.rimuru_abilitybook:PlayMimicFlavorAnimation()
    end
end)

AddModRPCHandler("rimuru_playtest", "cast_magic", function(player, spell_id, x, z)
    if player ~= nil and player.prefab == "rimuru_playtest"
        and player.components.rimuru_abilitybook ~= nil
        and type(spell_id) == "string" and type(x) == "number" and type(z) == "number" then
        local success, reason = player.components.rimuru_abilitybook:CastMagic(spell_id, x, z)
        if not success and reason ~= nil and player.components.talker ~= nil then
            player.components.talker:Say(reason)
        end
    end
end)

local function OathResult(player, success, reason)
    if not success and reason ~= nil and player.components.talker ~= nil then
        player.components.talker:Say(reason)
    end
end

AddModRPCHandler("rimuru_playtest", "oath_name", function(player, guid, name, color)
    local oath = player ~= nil and player.components.rimuru_oathbook or nil
    if oath == nil or type(guid) ~= "number" or type(name) ~= "string"
        or type(color) ~= "number" then return end
    local pending = oath.pending_naming
    local target = pending ~= nil and pending.target or nil
    if target == nil or not target:IsValid() or pending.target.GUID ~= guid then
        oath:EndNaming()
        OathResult(player, false, L("《告。命名目标已离开，请重新选择。》"))
        return
    end
    local success, reason = oath:Name(target, name, color)
    oath:EndNaming()
    OathResult(player, success, reason)
    if success and player.components.talker ~= nil then
        player.components.talker:Say(L("《告。命名完成，魔物已收入虚数空间名册。》"))
    end
end)

AddModRPCHandler("rimuru_playtest", "oath_preview", function(player, request_id, guid, x, z)
    local oath = player ~= nil and player.components.rimuru_oathbook or nil
    if TUNING.RIMURU_OATH_DEBUG then
        print("[RIMURU_OATH]", "preview_received", request_id, guid, x, z,
            "book", oath ~= nil)
    end
    if oath == nil or player.userid == nil or type(request_id) ~= "number"
        or type(guid) ~= "number" then return end
    local target = oath:ResolveNamingTarget(guid, x, z)
    local success, cost = oath:BeginNaming(target)
    if TUNING.RIMURU_OATH_DEBUG then
        print("[RIMURU_OATH]", "preview_checked", request_id,
            target ~= nil and target.prefab or "nil", "allowed", success,
            "result", cost)
    end
    if not success then OathResult(player, false, cost) end
    local book = player.components.rimuru_abilitybook
    SendModRPCToClient(CLIENT_MOD_RPC.rimuru_playtest.oath_preview_result,
        player.userid, request_id, target ~= nil and target.GUID or 0,
        target ~= nil and (target.name or target.prefab) or "?",
        success and cost or 0,
        book ~= nil and book.max_magic or 0)
end)

AddModRPCHandler("rimuru_playtest", "oath_cancel", function(player)
    local oath = player ~= nil and player.components.rimuru_oathbook or nil
    if oath ~= nil then oath:EndNaming() end
end)

AddModRPCHandler("rimuru_playtest", "oath_page", function(player, page, filter)
    local oath = player ~= nil and player.components.rimuru_oathbook or nil
    if oath == nil or player.userid == nil or type(page) ~= "number" then return end
    local filters = {all=true,idle=true,stay=true,production=true,lumber=true,mining=true,gathering=true,apiary=true,hunting=true}
    filter = type(filter)=="string" and filters[filter] and filter or "all"
    local roster = oath:GetRoster(filter)
    page = math.clamp(math.floor(page), 1, math.max(1, math.ceil(#roster / 8)))
    SendModRPCToClient(CLIENT_MOD_RPC.rimuru_playtest.oath_roster_start,
        player.userid, page, #roster, filter)
    for slot = 1, 8 do
        local entry = roster[(page - 1) * 8 + slot]
        if entry ~= nil then
            SendModRPCToClient(CLIENT_MOD_RPC.rimuru_playtest.oath_roster_entry,
                player.userid, slot, entry.id, entry.name, entry.prefab,
                entry.color, entry.boss and 1 or 0, entry.active and 1 or 0,
                entry.status, entry.sitekind or "", entry.healing and 1 or 0, filter)
        end
    end
end)

AddModRPCHandler("rimuru_playtest", "oath_action", function(player, action, id)
    local oath = player ~= nil and player.components.rimuru_oathbook or nil
    if oath == nil or not OATH_COMMAND.CanActor(player)
        or type(action) ~= "string" or type(id) ~= "number" then return end
    local success, reason
    if action == "openbag" then
        local creature = oath.active[id]
        if OATH_COMMAND.Resolve(player, creature) == nil
            or player:GetDistanceSqToInst(creature) > 16 then return end
        success = RIMURU_OPEN_OATH_BAG.fn({doer=player,target=creature})
    elseif action == "mount" then
        success, reason = OATH_COMMAND.Mount(player, id)
    elseif action == "summon" then
        success, reason = oath:Summon(id)
    elseif action == "recall" then
        -- Production records must be returned through their management sign.
        for _, entry in ipairs(oath.roster) do
            if entry.id == id and entry.site_id ~= nil then return end
        end
        success, reason = oath:Recall(id)
    elseif action == "follow" or action == "stay" or action == "chop"
        or action == "mine" or action == "collect" or action == "hunt"
        or action == "honey" then
        if OATH_COMMAND.Resolve(player, oath.active[id]) == nil then return end
        success, reason = oath:Command(id, action)
    else
        return
    end
    OathResult(player, success, reason)
end)

AddModRPCHandler("rimuru_playtest", "oath_vault_page", function(player, index)
    local vault = player ~= nil and player.components.rimuru_oath_vault or nil
    if vault ~= nil and type(index) == "number" and index == math.floor(index)
        and index >= 1 and index <= 10 then
        vault:OpenPage(player, index)
    end
end)

AddModRPCHandler("rimuru_playtest", "oath_vault_close", function(player)
    local vault = player ~= nil and player.components.rimuru_oath_vault or nil
    if vault ~= nil then vault:CloseAll() end
end)

AddModRPCHandler("rimuru_playtest", "sword_slash_mode", function(player, mode)
    if player == nil or player.prefab ~= "rimuru_playtest"
        or not SWORD_ELEMENTS.IsValidSlashMode(mode) then return end
    local inventory = player.components.inventory
    if inventory == nil then return end
    local sword = inventory:GetEquippedItem(EQUIPSLOTS.HANDS)
    if sword == nil or sword.prefab ~= "rimuru_sword" then
        sword = inventory:FindItem(function(item)
            return item.prefab == "rimuru_sword"
        end)
    end
    if sword == nil or sword._rimuru_owner_userid ~= player.userid
        or sword._rimuru_gem ~= "rainbow"
        or sword.SetRimuruSlashMode == nil then
        if player.components.talker ~= nil then
            player.components.talker:Say(L("《告。请先持有镶嵌龙魔核的龙魔刀。》"))
        end
        return
    end
    sword:SetRimuruSlashMode(mode)
    if player.components.talker ~= nil then
        local label = mode == "fire" and L("火焰")
            or mode == "ice" and L("寒冰")
            or mode == "electric" and L("雷电") or L("随机")
        player.components.talker:Say(string.format(
            L("《告。龙魔刀剑气已切换为%s。》"), label))
    end
end)

AddModRPCHandler("rimuru_playtest", "stop_sage_proxy", function(player)
    if player ~= nil and player.prefab == "rimuru_playtest"
        and player.components.rimuru_battleaura ~= nil then
        player.components.rimuru_battleaura:StopProxy()
    end
end)

if not TheNet:IsDedicated() then
    local HandleTeleportMapControl = require "rimuru_teleport_map"
    AddClassPostConstruct("screens/mapscreen", function(self)
        local old_OnControl = self.OnControl
        self.OnControl = function(screen, control, down)
            if HandleTeleportMapControl(screen, control, down) then return true end
            return old_OnControl(screen, control, down)
        end
    end)
    local RimuruSagePanel = require "widgets/rimuru_sagepanel"
    local RimuruGuideBook = require "widgets/rimuru_guidebook"
    local RimuruMimicWheel = require "widgets/rimuru_mimicwheel"
    local RimuruMagicWheel = require "widgets/rimuru_magicwheel"
    local RimuruBossSkillWheel = require "widgets/rimuru_bossskillwheel"
    local RimuruQuickButtons = require "widgets/rimuru_quickbuttons"
    AddClassPostConstruct("widgets/controls", function(self)
        self.rimuru_sagepanel = self:AddChild(RimuruSagePanel(self.owner))
        self.rimuru_sagepanel:Hide()
        self.rimuru_guidebook = self:AddChild(RimuruGuideBook(self.owner))
        self.rimuru_guidebook:Hide()
        if self.owner ~= nil then
            self.owner:ListenForEvent("rimuru.open_guide", function()
                if self.rimuru_guidebook ~= nil then self.rimuru_guidebook:Toggle() end
            end)
        end
        self.rimuru_mimicwheel = self:AddChild(RimuruMimicWheel(self.owner))
        self.rimuru_mimicwheel:Hide()
        self.rimuru_magicwheel = self:AddChild(RimuruMagicWheel(self.owner))
        self.rimuru_magicwheel:Hide()
        if self.owner ~= nil then
            self.owner:ListenForEvent("rimuru_destiny_dirty",function()
                if self.rimuru_magicwheel~=nil and self.rimuru_magicwheel.shown then
                    self.rimuru_magicwheel:Refresh()
                end
            end)
        end
        self.rimuru_bossskillwheel = self:AddChild(RimuruBossSkillWheel(self.owner))
        self.rimuru_bossskillwheel:Hide()
        self.rimuru_quickbuttons = self:AddChild(RimuruQuickButtons(self.owner))
        local RimuruMagicBadge = require "widgets/rimuru_magicbadge"
        if self.owner ~= nil and self.owner.prefab == "rimuru_playtest" then
            self.rimuru_magicbadge = self:AddChild(RimuruMagicBadge(self.owner))
        end
    end)
end

if not TheNet:IsDedicated() then
    local SAGE_KEY = TUNING.RIMURU_SAGE_KEY
    local FLIGHT_KEY = TUNING.RIMURU_FLIGHT_KEY
    local MIMIC_KEY = TUNING.RIMURU_MIMIC_KEY
    local MAGIC_KEY = TUNING.RIMURU_MAGIC_KEY
    local BOSS_SKILL_KEY = TUNING.RIMURU_BOSS_SKILL_KEY
    local BOSS_SECONDARY_SKILL_KEY = TUNING.RIMURU_BOSS_SECONDARY_SKILL_KEY
    local NIGHTVISION_KEY = TUNING.RIMURU_NIGHTVISION_KEY
    local function CanUseRimuruHotkey()
        return ThePlayer ~= nil
            and ThePlayer.prefab == "rimuru_playtest"
            and not ThePlayer:HasTag("playerghost")
            and ThePlayer.HUD ~= nil
            and not ThePlayer.HUD:HasInputFocus()
    end

    TheInput:AddKeyUpHandler(TUNING.RIMURU_OATH_MANAGEMENT_KEY, function()
        require("rimuru_oath_hotkey").Toggle(ThePlayer, CanUseRimuruHotkey)
    end)

    local v_pressed = false
    local v_hold_task = nil
    local v_long_triggered = false
    local v_closed_panel = false

    local function GetSagePanel()
        return ThePlayer ~= nil
            and ThePlayer.HUD ~= nil
            and ThePlayer.HUD.controls ~= nil
            and ThePlayer.HUD.controls.rimuru_sagepanel
            or nil
    end

    TheInput:AddKeyDownHandler(SAGE_KEY, function()
        -- 忽略操作系统的按键重复；长按打开面板后，同一次按住不会把它关掉。
        if v_pressed or not CanUseRimuruHotkey() then
            return
        end
        v_pressed = true
        v_long_triggered = false
        v_closed_panel = false

        local panel = GetSagePanel()
        if panel ~= nil and panel.shown then
            panel:Hide()
            v_closed_panel = true
            return
        end

        local player = ThePlayer
        v_hold_task = player:DoTaskInTime(0.6, function()
            v_hold_task = nil
            if v_pressed and CanUseRimuruHotkey() then
                local current_panel = GetSagePanel()
                if current_panel ~= nil then
                    current_panel:Show()
                    v_long_triggered = true
                end
            end
        end)
    end)

    TheInput:AddKeyUpHandler(SAGE_KEY, function()
        if not v_pressed then
            return
        end
        v_pressed = false
        if v_hold_task ~= nil then
            v_hold_task:Cancel()
            v_hold_task = nil
        end
        local consumed = v_long_triggered or v_closed_panel
        v_long_triggered = false
        v_closed_panel = false
        if consumed then
            return
        end
        if not CanUseRimuruHotkey() then
            return
        end
        SendModRPCToServer(MOD_RPC.rimuru_playtest.toggle_slime)
    end)

    TheInput:AddKeyUpHandler(FLIGHT_KEY, function()
        if CanUseRimuruHotkey() then
            SendModRPCToServer(MOD_RPC.rimuru_playtest.toggle_flight)
        end
    end)

    TheInput:AddKeyUpHandler(MIMIC_KEY, function()
        if CanUseRimuruHotkey() then
            local wheel = ThePlayer.HUD.controls.rimuru_mimicwheel
            if wheel ~= nil then
                if wheel.shown then wheel:Hide() else wheel:Refresh() wheel:Show() end
            end
        end
    end)

    TheInput:AddKeyUpHandler(MAGIC_KEY, function()
        if CanUseRimuruHotkey() then
            local wheel = ThePlayer.HUD.controls.rimuru_magicwheel
            if wheel ~= nil then wheel:Toggle() end
        end
    end)

    TheInput:AddKeyUpHandler(BOSS_SKILL_KEY, function()
        if CanUseRimuruHotkey() then
            local wheel = ThePlayer.HUD.controls.rimuru_bossskillwheel
            if wheel ~= nil then wheel:Toggle() end
        end
    end)

    TheInput:AddKeyUpHandler(BOSS_SECONDARY_SKILL_KEY, function()
        if CanUseRimuruHotkey() then
            SendModRPCToServer(MOD_RPC.rimuru_playtest.boss_mimic_secondary_skill)
        end
    end)

    TheInput:AddKeyUpHandler(NIGHTVISION_KEY, function()
        if CanUseRimuruHotkey() then
            SendModRPCToServer(MOD_RPC.rimuru_playtest.toggle_nightvision)
        end
    end)

end

Assets[#Assets + 1] = Asset("ANIM", "anim/rimuru_newart.zip")
Assets[#Assets + 1] = Asset("IMAGE", "images/rimuru_name_zh.tex")
Assets[#Assets + 1] = Asset("ATLAS", "images/rimuru_name_zh.xml")

-- 菜单中的预览模型独立于世界实体，统一跟随房主的美术配置。
if not TheNet:IsDedicated() then
    local ArtUI = require "rimuru_art_ui"
    AddClassPostConstruct("widgets/skinspuppet", function(self)
        ArtUI.InstallPuppet(self, function() return TUNING.RIMURU_ART_STYLE end,
            GLOBAL.GetSkinModes)
    end)
    AddClassPostConstruct("widgets/redux/characterbutton", function(self)
        ArtUI.InstallHead(self, function() return TUNING.RIMURU_ART_STYLE end)
    end)
    GLOBAL.require("characterutil")
    GLOBAL.SetHeroNameTexture_Grey = ArtUI.NameSetter(GLOBAL.SetHeroNameTexture_Grey,
        function() return TUNING.RIMURU_LANGUAGE end)
    GLOBAL.SetHeroNameTexture_Gold = ArtUI.NameSetter(GLOBAL.SetHeroNameTexture_Gold,
        function() return TUNING.RIMURU_LANGUAGE end)
end

-- Portraits follow the same new/original art setting as the world character.
Assets[#Assets + 1] = Asset("IMAGE", "images/selectscreen_portraits/rimuru_newart.tex")
Assets[#Assets + 1] = Asset("ATLAS", "images/selectscreen_portraits/rimuru_newart.xml")
Assets[#Assets + 1] = Asset("IMAGE", "images/selectscreen_portraits/rimuru_newart_silho.tex")
Assets[#Assets + 1] = Asset("ATLAS", "images/selectscreen_portraits/rimuru_newart_silho.xml")
Assets[#Assets + 1] = Asset("IMAGE", "bigportraits/rimuru_newart.tex")
Assets[#Assets + 1] = Asset("ATLAS", "bigportraits/rimuru_newart.xml")
Assets[#Assets + 1] = Asset("IMAGE", "images/saveslot_portraits/rimuru_newart.tex")
Assets[#Assets + 1] = Asset("ATLAS", "images/saveslot_portraits/rimuru_newart.xml")
Assets[#Assets + 1] = Asset("IMAGE", "images/avatars/avatar_rimuru_newart.tex")
Assets[#Assets + 1] = Asset("ATLAS", "images/avatars/avatar_rimuru_newart.xml")
Assets[#Assets + 1] = Asset("IMAGE", "images/avatars/self_inspect_rimuru_newart.tex")
Assets[#Assets + 1] = Asset("ATLAS", "images/avatars/self_inspect_rimuru_newart.xml")
if not TheNet:IsDedicated() then
    local ArtUI = require "rimuru_art_ui"
    AddClassPostConstruct("widgets/image", function(self,atlas,texture,default)
        self.SetTexture = ArtUI.PortraitSetter(self.SetTexture,
            function() return TUNING.RIMURU_ART_STYLE end)
        -- Constructor texture is assigned before postconstruct hooks execute.
        if type(atlas)=="string" and atlas:find("rimuru_playtest",1,true) then
            self:SetTexture(atlas,texture,default)
        end
    end)
end

AddModRPCHandler("rimuru_playtest", "destiny_apply", function(player,luck,naughty)
    local book=player~=nil and player.components.rimuru_abilitybook or nil
    if book==nil or player.userid==nil then return end
    local ok,reason=book:ApplyDestinyControl(luck,naughty)
    local messages={LOCKED="告。命运掌控尚未解析完成。",INVALID_VALUE="告。数值超出命运掌控的范围。",
        INVALID_PLAYER="告。当前状态无法改变命运。",NATIVE_UNAVAILABLE="告。当前世界无法调整淘气值。",
        NO_CHANGE="告。数值未发生变化，无须消耗魔素。",NOT_ENOUGH_MAGIC="告。魔素不足，需要1000魔素。"}
    local message=ok and "告。命运已改变，消耗1000魔素。" or messages[reason] or "告。本次命运调整未能完成。"
    SendModRPCToClient(CLIENT_MOD_RPC.rimuru_playtest.destiny_result,player.userid,message)
end)
AddClientModRPCHandler("rimuru_playtest", "destiny_result",function(message)
    local screen=ThePlayer~=nil and ThePlayer._rimuru_destiny_screen or nil
    if screen~=nil then screen:ReceiveResult(message) end
end)
