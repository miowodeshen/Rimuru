name = "利姆鲁·特恩佩斯特 / Rimuru Tempest"
description = [[
Bug 反馈与交流 QQ 群：1041839903
利姆鲁·特恩佩斯特角色模组。

可在人形与史莱姆形态之间切换，吞噬并解析目标获得新的能力。
初始携带胃袋空间，可进化至50格，获得保鲜、返鲜与耐久修复能力。
史莱姆形态可解析区域资源吞噬、范围生物吞噬与魔物命名；新增誓约科技树与魔物召唤。
新增智慧之王、神之怒、超速思考、个人虚数空间与地图传送。
初始携带一把无限耐久的武器龙魔刀。
1.5倍的饥饿倍率

Rimuru Tempest character mod. Switch between human and slime forms, devour
creatures to analyze abilities, and expand the Stomach Space to 50 slots.
Unlock the Oath branch, monster naming and summoning, Raphael, Megiddo, Accelerated Thought,
Imaginary Space, and Teleport. Includes the unbreakable Dragon Demon Blade.
Hunger drains at 1.5 times the normal rate.
Choose English in the mod configuration. Chinese is the default.
]]
author = "Rimuru art project"
version = "0.18.92"
api_version = 10
dst_compatible = true
all_clients_require_mod = true
client_only_mod = false
server_filter_tags = {
    "character",
    "item",
    "art",
    "utility",
    "tweak",
}
icon_atlas = "modicon.xml"
icon = "modicon.tex"

-- modinfo.lua 在游戏启动时运行于受限环境，不能使用 table/string 等库。
-- 因此选项必须写成静态表，不能在这里动态生成。
local key_options = {
    { description = "F1", data = 282 },
    { description = "F2", data = 283 },
    { description = "F3", data = 284 },
    { description = "F4", data = 285 },
    { description = "F5", data = 286 },
    { description = "F6", data = 287 },
    { description = "F7", data = 288 },
    { description = "F8", data = 289 },
    { description = "F9", data = 290 },
    { description = "F10", data = 291 },
    { description = "F11", data = 292 },
    { description = "F12", data = 293 },
    { description = "A", data = 97 }, { description = "B", data = 98 },
    { description = "C", data = 99 }, { description = "D", data = 100 },
    { description = "E", data = 101 }, { description = "F", data = 102 },
    { description = "G", data = 103 }, { description = "H", data = 104 },
    { description = "I", data = 105 }, { description = "J", data = 106 },
    { description = "K", data = 107 }, { description = "L", data = 108 },
    { description = "M", data = 109 }, { description = "N", data = 110 },
    { description = "O", data = 111 }, { description = "P", data = 112 },
    { description = "Q", data = 113 }, { description = "R", data = 114 },
    { description = "S", data = 115 }, { description = "T", data = 116 },
    { description = "U", data = 117 }, { description = "V", data = 118 },
    { description = "W", data = 119 }, { description = "X", data = 120 },
    { description = "Y", data = 121 }, { description = "Z", data = 122 },
}

local options_1_3_5_10_15_20 = {
    { description = "1", data = 1 }, { description = "3", data = 3 },
    { description = "5", data = 5 }, { description = "10", data = 10 },
    { description = "15", data = 15 }, { description = "20", data = 20 },
}
local options_1_5_10_15_20 = {
    { description = "1", data = 1 }, { description = "5", data = 5 },
    { description = "10", data = 10 }, { description = "15", data = 15 },
    { description = "20", data = 20 },
}
local options_1_5_10_15_20_30 = {
    { description = "1", data = 1 }, { description = "5", data = 5 },
    { description = "10", data = 10 }, { description = "15", data = 15 },
    { description = "20", data = 20 }, { description = "30", data = 30 },
}

local armor_fixed_options = {
    {description="0",data=0},
    {description="10",data=10},
    {description="20",data=20},
    {description="30",data=30},
    {description="40",data=40},
    {description="50",data=50},
    {description="75",data=75},
    {description="100",data=100},
    {description="150",data=150},
    {description="200",data=200},
    {description="300",data=300},
    {description="500",data=500},
    {description="1000",data=1000},
}
local armor_ratio_options = {
    {description="0%",data=0.0},
    {description="10%",data=0.1},
    {description="20%",data=0.2},
    {description="25%",data=0.25},
    {description="30%",data=0.3},
    {description="40%",data=0.4},
    {description="50%",data=0.5},
    {description="60%",data=0.6},
    {description="70%",data=0.7},
    {description="75%",data=0.75},
    {description="80%",data=0.8},
    {description="85%",data=0.85},
    {description="90%",data=0.9},
    {description="95%",data=0.95},
    {description="100%",data=1.0},
}

configuration_options = {
    {name="rimuru_ui_panel_scale",label="窗口与轮盘大小 / Panel size",hover="本机默认值；局内左下 UI 按钮可即时调整 / Local default; adjust in game using the UI button",options={
        {description="50%",data=.5},{description="60%",data=.6},{description="70%",data=.7},{description="80%",data=.8},
        {description="90%",data=.9},{description="100%（默认 / default）",data=1},{description="110%",data=1.1},{description="125%",data=1.25},
    },default=1},
    {name="rimuru_ui_hud_scale",label="快捷区与魔素大小 / Shortcuts and mana size",hover="本机默认值；局内调整只保存在本机 / Local default; in-game changes are saved locally",options={
        {description="50%",data=.5},{description="60%",data=.6},{description="70%",data=.7},{description="80%",data=.8},
        {description="90%",data=.9},{description="100%（默认 / default）",data=1},{description="110%",data=1.1},{description="125%",data=1.25},
    },default=1},
    { name="max_health_limit",label="最大生命成长上限",hover="限制后续生命上限增长；已有超限数值保留",options={
        {description="300",data=300},{description="500",data=500},{description="1000（默认）",data=1000},
        {description="2000",data=2000},{description="5000",data=5000},{description="10000",data=10000},
        {description="30000",data=30000},{description="65535",data=65535},
    },default=1000 },
    { name="max_magic_limit",label="最大魔素成长上限",hover="限制后续魔素上限增长；已有超限数值保留",options={
        {description="100",data=100},{description="1000",data=1000},{description="5000",data=5000},
        {description="10000（默认）",data=10000},{description="20000",data=20000},
        {description="30000",data=30000},{description="50000",data=50000},{description="65535",data=65535},
    },default=10000 },

    {name="awakened_attack_multiplier",label="觉醒魔王：基础空手攻击倍率",hover="觉醒后的基础空手攻击倍率；1倍为不提升，不改变武器本身伤害",options={
        {description="1倍",data=1},{description="2倍",data=2},{description="3倍",data=3},{description="5倍",data=5},
        {description="10倍（默认）",data=10},{description="15倍",data=15},{description="20倍",data=20},{description="30倍",data=30},
    },default=10},
    {name="awakened_speed_multiplier",label="觉醒魔王：移动速度倍率",hover="觉醒后的移动速度倍率；其他能力与装备加速继续乘算，1倍为不提升",options={
        {description="1倍",data=1},{description="1.1倍",data=1.1},{description="1.25倍",data=1.25},{description="1.5倍",data=1.5},
        {description="2倍（默认）",data=2},{description="2.5倍",data=2.5},{description="3倍",data=3},{description="4倍",data=4},
    },default=2},

    {name="bio_armor_1_fixed",label="外骨骼：固定减伤",hover="原版装备护甲结算后，先减去此数值，再按比例减伤",options=armor_fixed_options,default=30},
    {name="bio_armor_1_ratio",label="外骨骼：比例减伤",hover="固定减伤之后，对剩余物理伤害减免此比例；不影响特殊伤害",options=armor_ratio_options,default=0},
    {name="bio_armor_2_fixed",label="魔能装甲：固定减伤",hover="原版装备护甲结算后，先减去此数值，再按比例减伤",options=armor_fixed_options,default=50},
    {name="bio_armor_2_ratio",label="魔能装甲：比例减伤",hover="固定减伤之后，对剩余物理伤害减免此比例；不影响特殊伤害",options=armor_ratio_options,default=0},
    {name="bio_armor_3_fixed",label="魔王斗铠：固定减伤",hover="原版装备护甲结算后，先减去此数值，再按比例减伤",options=armor_fixed_options,default=50},
    {name="bio_armor_3_ratio",label="魔王斗铠：比例减伤",hover="固定减伤之后，对剩余物理伤害减免此比例；不影响特殊伤害",options=armor_ratio_options,default=0.8},

    {name="destiny_lucky_threshold",label="命运掌控：机缘兔子／兔王数量",hover="需要成功吞噬的机缘兔子／兔王数量",options=options_1_3_5_10_15_20,default=5},
    {name="destiny_krampus_threshold",label="命运掌控：坎普斯数量",hover="需要成功吞噬的坎普斯数量",options=options_1_3_5_10_15_20,default=5},

    { name = "rimuru_art_style", label = "角色美术", hover = "房主统一选择新旧外观；修改后重启世界生效", options = {
        { description = "新版美术（默认）", data = "newart" },
        { description = "旧版美术", data = "original" },
    }, default = "newart" },
    { name = "rimuru_language", label = "语言 / Language", hover = "选择模组文字语言 / Select the mod text language; restart the world after changing", options = {
        { description = "中文（默认）", data = "zh" }, { description = "English", data = "en" },
    }, default = "zh" },
    { name = "starting_skill_points", label = "初始科技点 / Starting skill points", hover = "利姆鲁初始可分配点数；正常游玩仍可获得科技经验 / Initial points for Rimuru; skill XP can still be earned", options = {
        { description = "0", data = 0 }, { description = "1", data = 1 },
        { description = "2", data = 2 }, { description = "3（默认 / Default）", data = 3 },
        { description = "4", data = 4 }, { description = "5", data = 5 },
        { description = "6", data = 6 }, { description = "7", data = 7 },
        { description = "8", data = 8 }, { description = "9", data = 9 },
    }, default = 3 },
    { name = "oath_management_key", label = "魔物管理快捷键", hover = "直接打开或关闭魔物名册；默认F1", options = key_options, default = 282 },
    { name = "sage_key", label = "大贤者/形态键 / Great Sage key", hover = "短按切换史莱姆，长按打开大贤者 / Tap to transform, hold for Great Sage; V by default", options = key_options, default = 118 },
    { name = "flight_key", label = "飞行键 / Flight key", options = key_options, default = 114 },
    { name = "mimic_key", label = "拟态轮盘键 / Mimic wheel key", options = key_options, default = 109 },
    { name = "magic_key", label = "魔法轮盘键 / Magic wheel key", hover = "打开或关闭魔法轮盘 / Open or close the magic wheel; C by default", options = key_options, default = 99 },
    { name = "demon_aura_visual", label = "魔王霸气地面特效 / Aura visual", hover = "只控制地面贴图；恐惧字样保留 / Only the ground art is toggled; Fear text remains", options = {
        { description = "开启 / On（默认）", data = true }, { description = "关闭 / Off", data = false },
    }, default = true },
    { name = "guide_font_scale", label = "锦囊字体 / Guidebook font", hover = "正文及图鉴字号；重新进入世界生效 / Body and encyclopedia font; restart the world", options = {
        { description = "较小 / Small 90%", data = .9 }, { description = "标准 / Normal 100%", data = 1 },
        { description = "较大 / Large 115%（默认）", data = 1.15 }, { description = "最大 / Largest 120%", data = 1.2 },
    }, default = 1.15 },
    { name = "boss_skill_key", label = "Boss轮盘键 / Boss wheel", hover = "打开Boss技能轮盘 / Open the Boss skill wheel; B by default", options = key_options, default = 98 },
    { name = "boss_secondary_skill_key", label = "Boss备用键 / Boss second skill", hover = "直接释放第二项能力 / Cast the second skill directly; H by default", options = key_options, default = 104 },
    { name = "nightvision_key", label = "鼹鼠夜视键 / Night vision", hover = "吞噬鼹鼠后解锁 / Unlocked by devouring moles; N by default", options = key_options, default = 110 },
    { name = "nightvision_radius", label = "夜视范围 / Vision radius", hover = "暖色夜视半径 / Warm night-vision radius; 24 by default", options = {
        { description = "12", data = 12 }, { description = "18", data = 18 },
        { description = "24（默认 / Default）", data = 24 }, { description = "30", data = 30 },
        { description = "36", data = 36 }, { description = "48", data = 48 },
    }, default = 24 },
    { name = "nightvision_intensity", label = "夜视亮度 / Vision brightness", hover = "暖色夜视亮度 / Warm night-vision brightness; 82% by default", options = {
        { description = "45%", data = .45 }, { description = "60%", data = .60 },
        { description = "72%", data = .72 }, { description = "82%（默认 / Default）", data = .82 },
        { description = "90%", data = .90 }, { description = "100%", data = 1 },
    }, default = .82 },
    { name = "palace_exit_offset_x", label = "寝宫出口：左右 / Exit horizontal", hover = "校准寝宫出口 / Calibrate the chamber exit position", options = {
        { description = "左 / Left 2", data = -2 }, { description = "左 / Left 1", data = -1 },
        { description = "左 / Left 0.5", data = -.5 }, { description = "居中 / Center（默认）", data = 0 },
        { description = "右 / Right 0.5", data = .5 }, { description = "右 / Right 1", data = 1 },
        { description = "右 / Right 2", data = 2 },
    }, default = 0 },
    { name = "palace_exit_offset_z", label = "寝宫出口：上下 / Exit vertical", hover = "校准寝宫出口 / Calibrate the chamber exit position", options = {
        { description = "下 / Down 2", data = -2 }, { description = "下 / Down 1.5", data = -1.5 },
        { description = "下 / Down 1", data = -1 }, { description = "下 / Down 0.65（默认）", data = -.65 },
        { description = "下 / Down 0.5", data = -.5 }, { description = "居中 / Center", data = 0 },
        { description = "上 / Up 0.5", data = .5 }, { description = "上 / Up 1", data = 1 },
    }, default = -.65 },

    { name = "devour_execute_percent", label = "吞噬阈值：百分比 / Devour %", hover = "目标生命低于百分比或固定值可吞噬 / Either threshold allows devouring", options = {
        { description = "5%", data = 5 }, { description = "10%", data = 10 }, { description = "15%", data = 15 },
        { description = "20%", data = 20 }, { description = "25%", data = 25 }, { description = "30%", data = 30 },
        { description = "40%", data = 40 }, { description = "50%", data = 50 },
    }, default = 15 },
    { name = "devour_execute_health", label = "吞噬阈值：生命 / Devour HP", hover = "目标生命低于百分比或固定值可吞噬 / Either threshold allows devouring", options = {
        { description = "50", data = 50 }, { description = "75", data = 75 }, { description = "100", data = 100 },
        { description = "150", data = 150 }, { description = "200", data = 200 }, { description = "300", data = 300 },
        { description = "500", data = 500 }, { description = "1000", data = 1000 },
    }, default = 100 },

    { name = "flight_threshold", label = "飞行样本 / Flight samples", options = options_1_3_5_10_15_20, default = 5 },
    { name = "regen_food_threshold", label = "再生食物 / Regen food", options = options_1_3_5_10_15_20, default = 5 },
    { name = "regen_meat_threshold", label = "快速再生肉食 / Fast regen meat", options = {
        { description = "5", data = 5 }, { description = "10", data = 10 }, { description = "15", data = 15 },
        { description = "20", data = 20 }, { description = "30", data = 30 }, { description = "40", data = 40 },
    }, default = 20 },
    { name = "regen_dish_threshold", label = "超速再生料理 / Rapid regen dishes", options = {
        { description = "10", data = 10 }, { description = "20", data = 20 }, { description = "30", data = 30 },
        { description = "40", data = 40 }, { description = "50", data = 50 }, { description = "75", data = 75 },
        { description = "100", data = 100 },
    }, default = 50 },
    { name = "water_threshold", label = "水分吸收样本 / Water samples", options = options_1_5_10_15_20_30, default = 10 },
    { name = "electric_threshold", label = "电流耐性样本 / Electric samples", options = options_1_5_10_15_20, default = 10 },
    { name = "icehound_threshold", label = "冰冻免疫样本 / Ice hounds", options = options_1_3_5_10_15_20, default = 10 },
    { name = "firehound_threshold", label = "燃烧免疫样本 / Fire hounds", options = options_1_3_5_10_15_20, default = 10 },
    { name = "rabbit_threshold", label = "兔类移速样本 / Rabbit speed", options = {
        { description = "1", data = 1 }, { description = "3", data = 3 }, { description = "5", data = 5 },
        { description = "10", data = 10 }, { description = "15", data = 15 },
    }, default = 5 },
    { name = "mimic_threshold", label = "拟态样本 / Mimic samples", options = options_1_5_10_15_20_30, default = 10 },
}

