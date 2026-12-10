local BioArmor = require "rimuru_bio_armor"
local SkillState = require "rimuru_skill_state"
local L = require "rimuru_locale"
local Widget = require "widgets/widget"
local Image = require "widgets/image"
local Text = require "widgets/text"
local TextButton = require "widgets/textbutton"
local AddPageDragSurface = require "widgets/rimuru_draghandle"
local MAGIC_DEFS = require "rimuru_magic_defs"
local OATH_DEFS = require "rimuru_oath_defs"

local SAGE_KEY_NAME = string.upper(string.char(TUNING.RIMURU_SAGE_KEY or KEY_V))
local FLIGHT_KEY_NAME = string.upper(string.char(TUNING.RIMURU_FLIGHT_KEY or KEY_R))
local MIMIC_KEY_NAME = string.upper(string.char(TUNING.RIMURU_MIMIC_KEY or KEY_M))
local MAGIC_KEY_NAME = string.upper(string.char(TUNING.RIMURU_MAGIC_KEY or KEY_C))
local ABILITIES_PER_PAGE = 6
-- 解析档案的原背景接近竖屏高度，直接翻倍会超出1080p。
-- 页面在不裁边的前提下扩大25%，文字严格按反馈放大1.5倍。
local PAGE_SCALE = 1.25
local FONT_SCALE = 1.5

local function GetMovementSpeed(owner)
    if owner._rimuru_move_speed ~= nil then
        return owner._rimuru_move_speed:value()
    end
    local locomotor = owner.replica ~= nil and owner.replica.locomotor or nil
    if locomotor ~= nil and locomotor.GetRunSpeed ~= nil then
        return locomotor:GetRunSpeed()
    end
    return nil
end

local function EffectiveThreshold(owner, base)
    local multiplier = SkillState.Has(owner, "rimuru_skill_sage_2") and .5
        or SkillState.Has(owner, "rimuru_skill_sage_1") and .75
        or 1
    return math.max(1, math.ceil(base * multiplier))
end

-- The game's space-based word wrapping does not break uninterrupted Chinese.
local function WrapChinese(value, max_units)
    local lines, current, width = {}, {}, 0
    for char in tostring(value):gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        if char == "\n" then
            table.insert(lines, table.concat(current))
            current, width = {}, 0
        else
            local units = #char == 1 and 1 or 2
            if width + units > max_units and #current > 0 then
                table.insert(lines, table.concat(current))
                current, width = {}, 0
            end
            table.insert(current, char)
            width = width + units
        end
    end
    table.insert(lines, table.concat(current))
    return table.concat(lines, "\n")
end

local function WrapDetail(value, max_units)
    if TUNING.RIMURU_LANGUAGE ~= "en" then return WrapChinese(value, max_units) end
    local lines = {}
    for paragraph in (value .. "\n"):gmatch("(.-)\n") do
        local line = ""
        for word in paragraph:gmatch("%S+") do
            if #line > 0 and #line + #word + 1 > max_units then
                table.insert(lines, line)
                line = word
            else
                line = line == "" and word or line .. " " .. word
            end
        end
        table.insert(lines, line)
    end
    return table.concat(lines, "\n")
end

local ABILITIES = {
    { id="destiny", name=L("命运掌控"), source=L("告。机缘兔子／兔王与坎普斯可提供命运样本。完成解析后，可在魔法轮盘调整幸运修正与淘气值，每次确认消耗1000魔素。装备加成继续叠加；淘气值仍会自然变化，达到阈值会招来坎普斯。") },
    { id="stats", name=L("当前数值"), source=L("告。利姆鲁大人，这是您当前的状态。") },
    { id="body", name=L("史莱姆本体"), source=L("告。本体特性始终生效；形态转换不会取消防滑与普通受击抗打断。") },
    { id="flight", name=L("飞行"), source=L("告。吞噬任何具备飞行能力的生物，即可积累解析样本。完成解析后，可自由展开双翼。") },
    { id="regen", name=L("再生能力"), source=L("告。食物提供再生样本；肉食与料理将进一步演算快速再生与超速再生。") },
    { id="cold", name=L("低温耐受"), source=L("告。吞噬低温物品提升耐受。满级后温度不高于0℃时每秒恢复1%最大生命。") },
    { id="heat", name=L("高温耐受"), source=L("告。吞噬高温物品提升耐受。满级后温度不低于40℃时每秒恢复1%最大生命。") },
    { id="thermal", "destiny", name=L("热变动无效"), source=L("告。低温与高温耐受全部解析完成后，可在元素魔法中开启恒温，使体温恒定于21℃；关闭后仍保留已解析的耐受。") },
    { id="ice", name=L("冰冻免疫"), source=L("告。吞噬冰猎犬、独眼巨鹿及其他操纵冰霜的生物，可积累冰冻免疫解析。") },
    { id="fire", name=L("燃烧免疫"), source=L("告。吞噬火猎犬、龙蝇、岩浆虫及其他操纵火焰的生物，可积累燃烧免疫解析。") },
    { id="speed", name=L("疾速"), source=L("告。兔类生物提供疾速样本。完成解析后，移动能力将获得强化。") },
    { id="web", name=L("蛛网行走"), source=L("告。吞噬蜘蛛即可解析蛛网行走。完成后，蛛网不再减速，站在蛛网上移动速度提高15%。") },
    { id="harvest", name=L("快速采集"), source=L("告。吞噬猪人即可解析其熟练劳动经验。完成后，采摘与收获动作将显著加快。") },
    { id="bioarmor", name=L("生物装甲"), source=L("告。吞噬洞穴蜘蛛、蜗牛龟与石虾，将依次解析外骨骼、魔能装甲与魔王斗铠。") },
    { id="water", name=L("水分吸收"), source=L("告。潮湿物品、鱼类与水生生物可提供水分样本。完成解析后，潮湿将转化为增益，手持武器与工具不会因潮湿脱手。") },
    { id="electric", name=L("电流耐性"), source=L("告。伏特羊及其产物、电池、蓄电池、避雷针与其他电气物品，均可提供电流样本；免疫完成后不再触发电击硬直。") },
    { id="mimic", name=L("拟态"), source=L("告。可记录蜘蛛、鼹鼠、兔子、三类猎犬、青蛙、蜂类、蝴蝶、蝙蝠、浣猫、皮弗娄牛、两类考拉象、高脚鸟、猪人、鱼人、兔人、四类鸟，以及四季Boss；Boss需要捕食者Ⅲ。") },
    { id="magic", name=L("魔法记录"), source=L("告。黑雷、黑焱、水冰大魔枪、神之怒、龙卷风与龙魔刀属性统一收在元素魔法轮盘内；点开后再选择具体法术。") },
    { id="oath", name=L("誓约"), source=L("告。誓约Ⅰ开放魔物命名与召唤。命名永久消耗魔素上限；召唤魔物会优先护主。各物种有专属命令与九格背包；满包战利品进入虚数空间的三百格虚空宝箱，地表洞穴共用。誓约Ⅵ尚未开放。") },
    { id="oath_orders", name=L("魔物岗位"), source=L("告。命名后生命与基础攻击变为三倍、移速增加30%；名册中每天回复30%最大生命。跟随会协助战斗及本物种能做的砍树挖矿；驻守、工作与狩猎半径均为25，附近遇袭先护主，远处战斗不会拉走魔物。无人靠近时工作暂歇。") },
    { id="proxy", name=L("代理战斗"), source=L("告。利姆鲁大人，大贤者Ⅳ解析完成后，附近敌人敌视您时，我可接管战斗，执行攻击、闪避与弱点暴击；魔素耗尽后解除接管。") },
    { id="devour_area", name=L("区域吞噬"), source=L("告。捕食者Ⅳ解锁；史莱姆形态的专属轮盘可选地吞噬资源。") },
    { id="stomach", name=L("胃袋进化"), source=L("告。胃袋Ⅳ令食物返鲜，Ⅴ修复未损坏的武器、护甲和工具；捕食者Ⅴ扩容至50格。") },
    { id="calm", name=L("绝对冷静"), source=L("告。大贤者Ⅴ使所有负面理智变化减半。") },
    { id="thought", name=L("思考加速"), source=L("告。大贤者Ⅴ开放半径13的局部战斗时间场；智慧之王将其升级为超速思考，使其他生物移动和攻击节奏降至10%。") },
    { id="awakening", name=L("觉醒魔王"), source=string.format(L("告。吞噬梦魇疯猪即可觉醒：基础空手攻击为初始的%g倍、基础移动速度为初始的%g倍，低于1000最大生命的生物无法直接伤害您。三系六级技能随之开放。"), TUNING.RIMURU_AWAKENED_ATTACK_MULTIPLIER or 10, TUNING.RIMURU_AWAKENED_SPEED_MULTIPLIER or 2) },
    { id="skillpoints", name=L("科技点"), source=L("告。默认起始3点；每取得3个原版科技点，额外得到1点誓约洞察，最多5点。默认配置最终共23点，正好点满已开放的四条路线。") },
    { id="gluttony", name=L("暴食之王"), source=L("告。捕食者Ⅵ：吞噬条件提高至30%生命或500生命；史莱姆形态可选地吞噬半径10内的生物。") },
    { id="wisdom", name=L("智慧之王"), source=L("告。大贤者Ⅵ：所有魔素消耗降至十分之一，思考加速升级为超速思考；之后吞噬球状光虫可记录神之怒。") },
    { id="void", name=L("虚数空间"), source=L("告。胃袋Ⅵ：开启纯黑的个人空间，室内环境温度保持21℃，体温按正常规则变化；不会看到雨和鸟，每秒恢复3%最大理智。之后吞噬克劳斯可记录地图传送。") },
    { id="aura", name=L("魔王霸气"), source=L("告。吞噬裸鼹鼠蝙蝠、暗影生物、独眼巨鹿可提升霸气。开启后影响半径15，每秒消耗10魔素。最终阶段令弱小敌对和中立生物缓慢逃跑，离开后持续3秒。") },
    { id="items", name=L("专属物品"), source=L("告。利姆鲁大人，龙魔刀、胃袋和锦囊已为您备好；龙魔核可自行制作。龙魔刀留下的冰泉最多同时存在3处。使用详情已记在锦囊中。") },
    { id="blade_mode", name=L("龙魔刀属性"), source=L("告。龙魔核剑气可在魔法轮盘选随机、火、冰、雷；左右两种剑气共用设置，切换不消耗魔素并随刀保存。") },
}
local ability_order = {
    "stats", "body", "flight", "speed", "web", "harvest", "regen", "mimic", "skillpoints", "items",
    "cold", "heat", "thermal", "ice", "fire", "water", "electric", "destiny", "bioarmor", "calm",
    "magic", "blade_mode", "oath", "oath_orders", "proxy", "devour_area", "thought", "aura",
    "stomach", "awakening", "gluttony", "wisdom", "void",
}
local ability_rank = {}
for index, id in ipairs(ability_order) do ability_rank[id] = index end
table.sort(ABILITIES, function(a, b) return ability_rank[a.id] < ability_rank[b.id] end)
if TUNING.RIMURU_LANGUAGE == "en" then
    local sources = {
        lumber = "Notice: Oath I unlocks an 36 by 28 lumberyard with work radius 23. No boundary is generated; build your own if desired. Nearby grass and trees do not prevent placement. Right-click the sign to assign up to five Pigmen, Merms, or Bunnymen, inspect bags, and collect into the Void Chest. Members remain through disconnection and death. Dormant output is one tree per member per day, stopping at full capacity. Critical wounds recall members for owner-independent healing at 30% maximum Health per day.",
        body = "Notice: Slime traits are permanent. Transforming does not remove ice traction or resistance to normal hit interruption.",
        flight = "Notice: Devour flying creatures for flight samples. Once analyzed, you can spread your wings freely.",
        regen = "Notice: Food provides regeneration samples. Meat and cooked dishes advance its faster stages.",
        cold = "Notice: Devour cold items for resistance. At full rank, recover 1% max Health per second at 0°C or below.",
        heat = "Notice: Devour hot items for resistance. At full rank, recover 1% max Health per second at 40°C or above.",
        ice = "Notice: Devour Ice Hounds, Deerclops, and other frost creatures for Freeze Immunity. Each eligible creature counts equally.",
        fire = "Notice: Devour Fire Hounds, Dragonfly, Lavae, and other fire creatures for Burn Immunity. Each counts equally.",
        speed = "Notice: Rabbits provide Speed samples. Complete analysis to increase movement speed.",
        web = "Notice: Devour a Spider to analyze Web Walking. Webs no longer slow you; they increase speed by 15%.",
        harvest = "Notice: Devour a Pigman to learn Rapid Gathering and speed up picking and harvesting.",
        bioarmor = "Notice: Cave Spiders, Snurtles, and Rock Lobsters upgrade body armor in turn. Completely blocked hits trigger speech at most once every 5 seconds.",
        water = "Notice: Wet items, fish, and aquatic creatures provide water samples. Once analyzed, wetness grants bonuses.",
        electric = "Notice: Volt Goats and electrical items provide samples. Full resistance prevents shock reactions.",
        mimic = "Notice: Many ordinary creatures and four seasonal bosses can be recorded as forms. Boss mimicry requires Predator III.",
        magic = "Notice: Black Thunder, Black Flame, Water-Ice Great Spear, and Megiddo are grouped under Elemental Magic. Open that submenu to choose a spell.",
        oath = "Notice: Oath I unlocks naming and summoning. Naming permanently reduces maximum magicules. Summoned companions defend Rimuru first, take species-specific orders, and carry nine-slot bags. Full bags transfer loot to a shared 300-slot Void Chest in the private Imaginary Space. Oath VI remains locked.",
        oath_orders = "Notice: Named monsters have triple max Health and base attack, plus 30% movement speed. They heal 30% max Health per day while stored. Follow helps in combat and, where able, chopping or mining. Stay, work and hunt use radius 25, defend you locally, and pause when no player is nearby.",
        proxy = "Notice: Great Sage IV unlocks Autopilot Combat near enemies hostile to Rimuru. Movement, attacks, critical hits, and dodges have visible feedback.",
        devour_area = "Notice: Predator IV adds Area Resource Devour to the slime-only magic wheel.",
        stomach = "Notice: Stomach IV restores food freshness; V repairs surviving weapons, armor, and tools. Predator V expands storage to 50 slots.",
        calm = "Notice: Great Sage V halves all negative Sanity changes.",
        thought = "Notice: Great Sage V adds a radius-13 combat slow field. Raphael upgrades it to 10% movement and attack speed for other creatures.",
        awakening = "Notice: Devour the Nightmare Werepig for 10x base unarmed attack and 2x base speed. Creatures below 1000 max Health cannot directly hurt Rimuru. All sixth-rank branches open.",
        skillpoints = "Notice: Start with 3 by default. Every 3 earned vanilla points grants 1 extra Oath point, up to 5. The default maximum is 23, enough for all available ranks.",
        gluttony = "Notice: Predator VI raises the devour threshold to 30% Health or 500 Health, and adds a separate radius-10 Area Creature Devour spell.",
        wisdom = "Notice: Great Sage VI cuts magicule costs to one tenth, upgrades Thought Acceleration, and allows Megiddo analysis after devouring a Lightflier.",
        void = "Notice: Stomach VI opens a private black room at 21°C ambient temperature. Rain and birds remain outside. Recover 3% max Sanity each second; devour Klaus afterward for Teleport.",
        aura = "Notice: Devour a Naked Mole Bat, shadow creature, or Deerclops for Aura stages. It reaches radius 15 and costs 10 magicules per second. The final stage makes weak creatures flee for 3 seconds after leaving.",
        items = "Notice, Rimuru: your blade, Stomach, and Guidebook are ready. The chamber item opens an independent room in the Surface or Caves. Items stay in the room where you placed them. The Guidebook has the details.",
        blade_mode = "Notice: A Dragon Core blade can choose Random, Fire, Ice, or Lightning from the magic wheel. Both blade waves share this free setting, saved on the sword. Teleport uses map right-click; left-click can drag.",
        stats = "Notice: These values update with your form, equipment, and abilities.",
    }
    for _, entry in ipairs(ABILITIES) do entry.source = sources[entry.id] or entry.source end
end

local RimuruSagePanel = Class(Widget, function(self, owner)
    Widget._ctor(self, "RimuruSagePanel")
    self.owner = owner
    self:SetHAnchor(ANCHOR_MIDDLE)
    self:SetVAnchor(ANCHOR_MIDDLE)
    self:SetPosition(0, 20, 0)
    require("widgets/rimuru_ui_layout").Install(self, 650 * PAGE_SCALE, 730 * PAGE_SCALE)

    self.bg = self:AddChild(Image("images/rimuru_ui/sage_panel.xml", "sage_panel.tex"))
    self.bg:ScaleToSize(650 * PAGE_SCALE, 730 * PAGE_SCALE)
    self.drag_surface = AddPageDragSurface(self, 650 * PAGE_SCALE, 730 * PAGE_SCALE)

    self.close_button = self:AddChild(TextButton())
    self.close_button:SetText("×")
    self.close_button:SetTextSize(32 * FONT_SCALE)
    self.close_button:SetPosition(260 * PAGE_SCALE, 310 * PAGE_SCALE)
    self.close_button:SetHoverText(L("关闭大贤者面板"))
    self.close_button:SetOnClick(function() self:Hide() end)

    self.title = self:AddChild(Text(UIFONT, 36 * FONT_SCALE, L("《大贤者·解析档案》"), {0.55, 0.9, 1, 1}))
    self.title:SetPosition(0, 285 * PAGE_SCALE, 0)

    self.selected_ability = "stats"
    self.page = 1
    self.page_count = math.ceil(#ABILITIES / ABILITIES_PER_PAGE)
    self.ability_buttons = {}
    for index, entry in ipairs(ABILITIES) do
        local captured_entry = entry
        local button = self:AddChild(TextButton())
        button:SetText(entry.name)
        button:SetTextSize(23 * FONT_SCALE)
        button:SetOnClick(function()
            self.selected_ability = captured_entry.id
            self:Refresh()
        end)
        self.ability_buttons[entry.id] = button
    end

    self.previous = self:AddChild(TextButton())
    self.previous:SetText(L("◀ 上一页"))
    self.previous:SetTextSize(20 * FONT_SCALE)
    self.previous:SetPosition(-175 * PAGE_SCALE, -260 * PAGE_SCALE, 0)
    self.previous:SetOnClick(function()
        self.page = math.max(1, self.page - 1)
        self.selected_ability = ABILITIES[(self.page - 1) * ABILITIES_PER_PAGE + 1].id
        self:Refresh()
    end)
    self.next = self:AddChild(TextButton())
    self.next:SetText(L("下一页 ▶"))
    self.next:SetTextSize(20 * FONT_SCALE)
    self.next:SetPosition(175 * PAGE_SCALE, -260 * PAGE_SCALE, 0)
    self.next:SetOnClick(function()
        self.page = math.min(self.page_count, self.page + 1)
        self.selected_ability = ABILITIES[(self.page - 1) * ABILITIES_PER_PAGE + 1].id
        self:Refresh()
    end)
    self.page_text = self:AddChild(Text(BODYTEXTFONT, 18 * FONT_SCALE, "", {0.55, 0.78, 0.9, 1}))
    self.page_text:SetPosition(0, -260 * PAGE_SCALE, 0)

    self.progress = self:AddChild(Text(BODYTEXTFONT, 20 * FONT_SCALE, "", {0.62, 0.9, 1, 1}))
    self.progress:SetPosition(0, 60 * PAGE_SCALE, 0)
    self.detail = self:AddChild(Text(BODYTEXTFONT, 18 * FONT_SCALE, "", {0.9, 0.96, 1, 1}))
    self.detail:SetRegionSize(440 * PAGE_SCALE, 240 * PAGE_SCALE)
    self.detail:SetHAlign(ANCHOR_LEFT)
    self.detail:SetVAlign(ANCHOR_TOP)
    self.detail:EnableWordWrap(true)
    self.detail:SetPosition(0, -85 * PAGE_SCALE, 0)

    self.hint = self:AddChild(Text(BODYTEXTFONT, 18 * FONT_SCALE,
        string.format(L("%s 关闭　｜　%s 飞行　｜　%s 拟态　｜　%s 魔法　｜　短按 %s 切换形态"),
            SAGE_KEY_NAME, FLIGHT_KEY_NAME, MIMIC_KEY_NAME, MAGIC_KEY_NAME, SAGE_KEY_NAME),
        {0.5, 0.75, 0.85, 1}))
    self.hint:SetPosition(0, -305 * PAGE_SCALE, 0)
    self:StartUpdating()
end)

function RimuruSagePanel:Refresh()
    local owner = self.owner
    if owner == nil or owner.prefab ~= "rimuru_playtest" then
        self:Hide()
        return
    end

    local flight = owner._rimuru_flight_samples ~= nil and owner._rimuru_flight_samples:value() or 0
    local flying = owner._rimuru_flight_active ~= nil and owner._rimuru_flight_active:value() or false
    local regen = owner._rimuru_regen_level ~= nil and owner._rimuru_regen_level:value() or 0
    local creatures = owner._rimuru_creatures_devoured ~= nil and owner._rimuru_creatures_devoured:value() or 0
    local stomach = owner._rimuru_stomach_capacity ~= nil and owner._rimuru_stomach_capacity:value() or 9
    local cold = owner._rimuru_cold_tolerance ~= nil and owner._rimuru_cold_tolerance:value() or 0
    local heat = owner._rimuru_heat_tolerance ~= nil and owner._rimuru_heat_tolerance:value() or 0
    local thermal_nullified = cold >= math.abs(TUNING.MIN_ENTITY_TEMP or -20)
        and heat >= (TUNING.MAX_ENTITY_TEMP or 90) - (TUNING.OVERHEAT_TEMP or 70)
    local movement_speed = GetMovementSpeed(owner)
    local torches = owner._rimuru_torch_samples ~= nil and owner._rimuru_torch_samples:value() or 0
    local ice = owner._rimuru_ice_samples ~= nil and owner._rimuru_ice_samples:value() or 0
    local rabbits = owner._rimuru_rabbit_samples ~= nil and owner._rimuru_rabbit_samples:value() or 0
    local spiderweb = owner._rimuru_spider_web ~= nil and owner._rimuru_spider_web:value() or false
    local fast_harvest = owner._rimuru_fast_harvest ~= nil and owner._rimuru_fast_harvest:value() or false
    local bio_armor_level = owner._rimuru_bio_armor_level ~= nil and owner._rimuru_bio_armor_level:value() or 0
    local foods = owner._rimuru_food_samples ~= nil and owner._rimuru_food_samples:value() or 0
    local meats = owner._rimuru_meat_samples ~= nil and owner._rimuru_meat_samples:value() or 0
    local dishes = owner._rimuru_dish_samples ~= nil and owner._rimuru_dish_samples:value() or 0
    local water = owner._rimuru_water_samples ~= nil and owner._rimuru_water_samples:value() or 0
    local electric = owner._rimuru_electric_samples ~= nil and owner._rimuru_electric_samples:value() or 0
    local mimics = owner._rimuru_mimic_kills ~= nil and owner._rimuru_mimic_kills:value() or 0
    local magic_mask = owner._rimuru_magic_unlock_mask ~= nil and owner._rimuru_magic_unlock_mask:value() or 0
    local aura_tier = owner._rimuru_aura_tier ~= nil and owner._rimuru_aura_tier:value() or 0
    local proxy_active = owner._rimuru_proxy_active ~= nil and owner._rimuru_proxy_active:value() or false
    local aura_active = owner._rimuru_aura_active ~= nil and owner._rimuru_aura_active:value() or false
    local thought_active = owner._rimuru_thought_active ~= nil and owner._rimuru_thought_active:value() or false
    local current_health = owner._rimuru_current_health ~= nil and owner._rimuru_current_health:value() or 0
    local max_health = owner._rimuru_max_health ~= nil and owner._rimuru_max_health:value() or 0
    local current_hunger = owner._rimuru_current_hunger ~= nil and owner._rimuru_current_hunger:value() or 0
    local max_hunger = owner._rimuru_max_hunger ~= nil and owner._rimuru_max_hunger:value() or 0
    local current_sanity = owner._rimuru_current_sanity ~= nil and owner._rimuru_current_sanity:value() or 0
    local max_sanity = owner._rimuru_max_sanity ~= nil and owner._rimuru_max_sanity:value() or 0
    local current_magic = owner._rimuru_magic ~= nil and owner._rimuru_magic:value() or 0
    local max_magic = owner._rimuru_max_magic ~= nil and owner._rimuru_max_magic:value() or 0
    local attack_damage = owner._rimuru_attack_damage ~= nil and owner._rimuru_attack_damage:value() or 0
    local equipment_reduction = owner._rimuru_equipment_reduction ~= nil and owner._rimuru_equipment_reduction:value() or 0
    local flight_threshold = EffectiveThreshold(owner, TUNING.RIMURU_FLIGHT_THRESHOLD)
    local food_threshold = EffectiveThreshold(owner, TUNING.RIMURU_REGEN_FOOD_THRESHOLD)
    local meat_threshold = EffectiveThreshold(owner, TUNING.RIMURU_REGEN_MEAT_THRESHOLD)
    local dish_threshold = EffectiveThreshold(owner, TUNING.RIMURU_REGEN_DISH_THRESHOLD)
    local ice_threshold = EffectiveThreshold(owner, TUNING.RIMURU_ICEHOUND_THRESHOLD)
    local fire_threshold = EffectiveThreshold(owner, TUNING.RIMURU_FIREHOUND_THRESHOLD)
    local rabbit_threshold = EffectiveThreshold(owner, TUNING.RIMURU_RABBIT_THRESHOLD)
    local water_threshold = EffectiveThreshold(owner, TUNING.RIMURU_WATER_THRESHOLD)
    local electric_threshold = EffectiveThreshold(owner, TUNING.RIMURU_ELECTRIC_THRESHOLD)
    local mimic_threshold = EffectiveThreshold(owner, TUNING.RIMURU_MIMIC_THRESHOLD)
    local awakened = owner._rimuru_awakened_demon_lord ~= nil
        and owner._rimuru_awakened_demon_lord:value()
    local wisdom = awakened and SkillState.Has(owner, "rimuru_skill_sage_6")
    local oath_rank = 0
    for rank = 5, 1, -1 do
        if SkillState.Has(owner, "rimuru_skill_oath_" .. rank) then
            oath_rank = rank
            break
        end
    end
    local oath_limit = OATH_DEFS.GetLimits(oath_rank)
    local magic_names = {}
    for _, id in ipairs({ "black_thunder", "black_flame", "water_ice_spear",
            "seasonal_tornado", "sage_proxy", "demon_aura", "thought_acceleration" }) do
        local spell = MAGIC_DEFS.by_id[id]
        table.insert(magic_names, spell.name .. (math.floor(magic_mask / spell.mask) % 2 == 1
            and L("　已记录") or L("　未记录")))
    end
    local function DestinyValue(field,fallback)
        local net=owner["_rimuru_destiny_"..field]
        return net~=nil and net:value() or fallback
    end
    local lucky_required,krampus_required=TUNING.RIMURU_DESTINY_LUCKY_THRESHOLD or 5,TUNING.RIMURU_DESTINY_KRAMPUS_THRESHOLD or 5
    local values = {
        destiny=string.format("机缘兔子／兔王 %d/%d　坎普斯 %d/%d\n%s\n幸运修正 %.2f　总幸运值 %.2f　淘气值 %d",DestinyValue("lucky_samples",0),lucky_required,DestinyValue("krampus_samples",0),krampus_required,DestinyValue("unlocked",false) and "已解析" or "解析中",DestinyValue("luck",0),DestinyValue("total_luck",0),DestinyValue("naughtiness",0)),
        body=L("常驻防滑；普通受击不打断动作，攻击时保持动作。仍会受到伤害。"),
        flight=string.format(L("样本 %d/%d　%s"), math.min(flight, flight_threshold), flight_threshold,
            flight >= flight_threshold and (flying and L("飞行中") or L("已解锁")) or L("解析中")),
        regen=string.format(L("再生 %d/%d　快速 %d/%d　超速 %d/%d　阶段 %d"),
            math.min(foods, food_threshold), food_threshold, math.min(meats, meat_threshold), meat_threshold,
            math.min(dishes, dish_threshold), dish_threshold, regen),
        cold=string.format(L("最低安全温度 -%d℃"), cold),
        heat=string.format(L("最高安全温度 %d℃"),
            math.min(TUNING.MAX_ENTITY_TEMP or 90, (TUNING.OVERHEAT_TEMP or 70) + heat)),
        thermal=thermal_nullified and (owner._rimuru_thermal_active ~= nil and owner._rimuru_thermal_active:value()
            and L("已获得：恒温开启，体温21℃") or L("已获得：恒温关闭")) or L("解析中：需完成低温与高温耐受"),
        ice=string.format(L("样本 %d/%d"), math.min(ice, ice_threshold), ice_threshold),
        fire=string.format(L("样本 %d/%d"), math.min(torches, fire_threshold), fire_threshold),
        speed=string.format(L("样本 %d/%d"), math.min(rabbits, rabbit_threshold), rabbit_threshold),
        web=spiderweb and L("已获得") or L("未获得"),
        harvest=fast_harvest and L("已获得") or L("未获得"),
        bioarmor=bio_armor_level > 0 and ("阶段" .. bio_armor_level .. "　" .. BioArmor.Describe(bio_armor_level)
            .. (bio_armor_level >= 2 and "；免疫减速与击退" or "")) or L("尚未解析"),
        water=string.format(L("样本 %d/%d"), math.min(water, water_threshold), water_threshold),
        electric=string.format(L("样本 %d/%d"), math.min(electric, electric_threshold), electric_threshold),
        mimic=string.format(L("解析 %d/%d　胃袋 %d/50　已吞噬 %d"), math.min(mimics, mimic_threshold), mimic_threshold, stomach, creatures),
        magic=table.concat(magic_names, "　｜　"),
        oath=string.format(L("名册 %d/%d　已召唤 %d　永久牺牲魔素上限 %d"),
            owner._rimuru_oath_roster_count ~= nil and owner._rimuru_oath_roster_count:value() or 0,
            oath_limit ~= nil and oath_limit.roster or 0,
            owner._rimuru_oath_active_count ~= nil and owner._rimuru_oath_active_count:value() or 0,
            owner._rimuru_oath_sacrifice ~= nil and owner._rimuru_oath_sacrifice:value() or 0),
        proxy=string.format(L("%s　每秒%g魔素；77%%闪避/暴击"),
            proxy_active and L("代理中") or L("未接管"), wisdom and 2.5 or 25),
        devour_area=SkillState.Has(owner, "rimuru_skill_predator_4")
            and string.format(L("已解锁　施法距离10；半径10；每次%g魔素"), wisdom and 5 or 50)
            or L("未解锁：需要捕食者Ⅳ"),
        stomach=string.format(L("容量 %d/50　%s　%s"), stomach,
            SkillState.Has(owner, "rimuru_skill_stomach_4") and L("食物返鲜") or L("未返鲜"),
            SkillState.Has(owner, "rimuru_skill_stomach_5") and L("每日修复20%") or L("未修复")),
        calm=SkillState.Has(owner, "rimuru_skill_sage_5")
            and L("已生效：所有负面理智变化减半") or L("未解锁：需要大贤者Ⅴ"),
        thought=SkillState.Has(owner, "rimuru_skill_sage_5")
            and string.format(L("%s　半径13；每秒%g魔素；周围速度%d%%"),
                thought_active and L("已开启") or L("未开启"), wisdom and 2 or 20,
                wisdom and 10 or 50)
            or L("未解锁：需要大贤者Ⅴ"),
        awakening=awakened and string.format(L("已觉醒：基础空手攻击%g倍、基础移动速度%g倍"), TUNING.RIMURU_AWAKENED_ATTACK_MULTIPLIER or 10, TUNING.RIMURU_AWAKENED_SPEED_MULTIPLIER or 2) or L("未觉醒：吞噬梦魇疯猪"),
        skillpoints=string.format(L("起始%d点；经验继续增加"),
            TUNING.RIMURU_STARTING_SKILL_POINTS or 3),
        gluttony=SkillState.Has(owner, "rimuru_skill_predator_6")
            and string.format(L("已解锁：范围生物吞噬，每次%g魔素"), wisdom and 5 or 50)
            or L("未解锁：需要觉醒及捕食者Ⅴ"),
        wisdom=wisdom and L("已进化：魔素消耗为原价十分之一") or L("未解锁：需要觉醒及大贤者Ⅴ"),
        void=SkillState.Has(owner, "rimuru_skill_stomach_6")
            and string.format(L("已解锁：个人空间；传送基础耗魔%g"), wisdom and 20 or 200)
            or L("未解锁：需要觉醒及胃袋Ⅴ"),
        aura=({ L("尚未解析"), L("阶段1　雏形：减速30%"), L("阶段2　成熟：减速、减攻频与减伤"),
            L("阶段3　恐惧逃离：20%移速；离开后3秒") })[aura_tier + 1]
            .. (aura_active and L("　开启中") or L("　未开启"))
            .. string.format(L("　每秒%g魔素"), wisdom and 1 or 10),
        items=L("胃袋·星界囊：储物　｜　龙魔刀：唯一武器\n龙魔刀宝石槽：右键查看，随刀保存\n锦囊：详细说明\n龙魔核：剑气随机/火/冰/雷"),
        stats=string.format(
            L("生命 %d/%d　魔素 %d/%d\n理智 %d/%d　饥饿 %d/%d\n攻击力 %d　装备减伤 %d%%\n移动速度 %s\n环境耐受 -%d℃ ～ %d℃\n生物装甲 %s\n再生 %s"),
            current_health, max_health, current_magic, max_magic,
            current_sanity, max_sanity, current_hunger, max_hunger,
            attack_damage, equipment_reduction,
            movement_speed ~= nil and string.format("%.2f", movement_speed) or L("解析中"), cold,
            math.min(TUNING.MAX_ENTITY_TEMP or 90, (TUNING.OVERHEAT_TEMP or 70) + heat),
            BioArmor.Describe(bio_armor_level),
            regen == 1 and L("每10秒恢复5%最大生命")
                or regen == 2 and L("每3秒恢复5%最大生命")
                or regen >= 3 and L("每秒恢复5%最大生命")
                or L("未解析")),
    }
    local selected = ABILITIES[1]
    local page_first = (self.page - 1) * ABILITIES_PER_PAGE + 1
    local page_last = math.min(#ABILITIES, page_first + ABILITIES_PER_PAGE - 1)
    for index, entry in ipairs(ABILITIES) do
        local button = self.ability_buttons[entry.id]
        if index >= page_first and index <= page_last then
            local local_index = index - page_first
            button:SetPosition((local_index % 2 == 0 and -135 or 135) * PAGE_SCALE,
                (205 - math.floor(local_index / 2) * 46) * PAGE_SCALE, 0)
            button:SetText((entry.id == self.selected_ability and "▶ " or "") .. entry.name)
            button:Show()
        else
            button:Hide()
        end
        if entry.id == self.selected_ability then selected = entry end
    end
    self.page_text:SetString(string.format(L("第 %d / %d 页"), self.page, self.page_count))
    -- Native Button:OnEnable replays mouseover sound when focused. Refresh
    -- keeps stats live every frame, so only notify real enabled transitions.
    local previous_enabled = self.page > 1
    local next_enabled = self.page < self.page_count
    if self.previous.enabled ~= previous_enabled then
        if previous_enabled then self.previous:Enable() else self.previous:Disable() end
    end
    if self.next.enabled ~= next_enabled then
        if next_enabled then self.next:Enable() else self.next:Disable() end
    end
    self.progress:SetString(L("告。利姆鲁大人，请选择要查询的能力。"))
    local open_bracket = TUNING.RIMURU_LANGUAGE == "en" and "[" or "【"
    local close_bracket = TUNING.RIMURU_LANGUAGE == "en" and "]" or "】"
    self.detail:SetString(WrapDetail(open_bracket .. selected.name .. close_bracket .. "\n"
        .. (values[selected.id] or "") .. "\n" .. selected.source, 38))
end

function RimuruSagePanel:Toggle()
    if self.shown then
        self:Hide()
    else
        self:Refresh()
        self:Show()
    end
end

function RimuruSagePanel:OnUpdate(_dt)
    if self.shown then
        self:Refresh()
    end
end

return RimuruSagePanel
