local L = require "rimuru_locale"
local SkillState = require "rimuru_skill_state"
local PREDATOR_Y, SAGE_Y, STOMACH_Y, OATH_Y = 240, 180, 120, 60
local LEVEL_X = { -105, -35, 35, 105, 175, 315 }

local function AwakeningLock(_prefabname, _activatedskills, readonly)
    if readonly then return "question" end
    -- An old profile accomplishment must not make a fresh character's gate
    -- appear unlocked before that character has devoured a Daywalker.
    if ThePlayer ~= nil and ThePlayer.prefab == "rimuru_playtest" then
        return ThePlayer._rimuru_awakened_demon_lord ~= nil
            and ThePlayer._rimuru_awakened_demon_lord:value()
    end
    return false
end

local ORDERS = {
    { "predator", { -180, PREDATOR_Y } },
    { "sage", { -180, SAGE_Y } },
    { "stomach", { -180, STOMACH_Y } },
    { "oath", { -180, OATH_Y } },
}

local function SetSkill(owner, tag, enabled)
    local newly_enabled = SkillState.Set(owner, tag, enabled)
    if owner.components.rimuru_abilitybook ~= nil then
        owner.components.rimuru_abilitybook:RefreshSkillEffects()
    end
    if newly_enabled and owner.components.talker ~= nil then
        local announcement = ({
            rimuru_skill_predator_4 = L("《告。区域吞噬已解析，史莱姆专属轮盘已开放。》"),
            rimuru_skill_predator_5 = L("《告。胃袋空间已扩张至五十格。》"),
            rimuru_skill_stomach_4 = L("《告。胃袋返鲜能力已启动。》"),
            rimuru_skill_stomach_5 = L("《告。胃袋修复能力已启动。》"),
            rimuru_skill_sage_5 = L("《告。绝对冷静已生效，思考加速已开放。》"),
            rimuru_skill_predator_6 = L("《告。捕食者已进化为暴食之王。》"),
            rimuru_skill_sage_6 = L("《告。大贤者已进化为智慧之王。》"),
            rimuru_skill_stomach_6 = L("《告。胃袋空间已进化为虚数空间。》"),
            rimuru_skill_oath_1 = L("《告。魔物命名与召唤魔物已开放。》"),
        })[tag]
        if announcement ~= nil then owner.components.talker:Say(announcement) end
    end
end

local function Skill(title, desc, icon, y, level, group, tag, root, connects)
    return {
        title = title,
        desc = desc,
        icon = icon,
        pos = { LEVEL_X[level], y },
        group = group,
        tags = { "rimuru_" .. group },
        root = root,
        connects = connects,
        onactivate = function(owner) SetSkill(owner, tag, true) end,
        ondeactivate = function(owner) SetSkill(owner, tag, false) end,
    }
end

local function AwakeningGate(group, y)
    return {
        title = L("觉醒魔王"),
        desc = L("吞噬梦魇疯猪后，开放该方向的第六级进化。"),
        pos = { 245, y },
        group = group,
        tags = { "rimuru_" .. group, "lock" },
        root = true,
        lock_open = AwakeningLock,
    }
end

local function BuildSkillsData(_SkillTreeFns)
    local skills = {
        rimuru_predator_1 = Skill(
            L("捕食者Ⅰ：捕获强化"),
            L("吞噬许可线由15%生命或100点生命，提高至25%生命或150点生命。"),
            "mimic", PREDATOR_Y, 1, "predator", "rimuru_skill_predator_1", true,
            { "rimuru_predator_2" }
        ),
        rimuru_predator_2 = Skill(
            L("捕食者Ⅱ：生命摄取"),
            L("吞噬生物时，永久增加目标最大生命值除以100的最大生命。"),
            "mimic", PREDATOR_Y, 2, "predator", "rimuru_skill_predator_2", false,
            { "rimuru_predator_3" }
        ),
        rimuru_predator_3 = Skill(
            L("捕食者Ⅲ：魔王之胃"),
            L("允许吞噬达到许可线的Boss生物。"),
            "mimic", PREDATOR_Y, 3, "predator", "rimuru_skill_predator_3", false,
            { "rimuru_predator_4" }
        ),
        rimuru_predator_4 = Skill(L("捕食者Ⅳ：区域吞噬"),
            L("史莱姆形态可从专属轮盘选地吞噬半径10内的资源；每次消耗50魔素。"),
            "mimic", PREDATOR_Y, 4, "predator", "rimuru_skill_predator_4", false,
            { "rimuru_predator_5" }),
        rimuru_predator_5 = Skill(L("捕食者Ⅴ：胃袋扩张"),
            L("胃袋扩容到50个普通格；另保留龙魔刀专用槽。"),
            "mimic", PREDATOR_Y, 5, "predator", "rimuru_skill_predator_5", false,
            { "rimuru_predator_6" }),
        rimuru_predator_6 = Skill(L("进化：暴食之王"),
            L("吞噬许可线提高到30%生命或500生命；史莱姆轮盘开放范围生物吞噬。"),
            "mimic", PREDATOR_Y, 6, "predator", "rimuru_skill_predator_6"),

        rimuru_sage_1 = Skill(
            L("大贤者Ⅰ：解析加速"),
            L("能力解析所需样本降至基础值的75%。"),
            "sage", SAGE_Y, 1, "sage", "rimuru_skill_sage_1", true,
            { "rimuru_sage_2" }
        ),
        rimuru_sage_2 = Skill(
            L("大贤者Ⅱ：并列演算"),
            L("能力解析所需样本降至基础值的50%。"),
            "sage", SAGE_Y, 2, "sage", "rimuru_skill_sage_2", false,
            { "rimuru_sage_3" }
        ),
        rimuru_sage_3 = Skill(
            L("大贤者Ⅲ：魔法演算"),
            L("开放黑雷、黑焱与水冰大魔枪的魔法记录接口；神之怒需要智慧之王。"),
            "sage", SAGE_Y, 3, "sage", "rimuru_skill_sage_3", false,
            { "rimuru_sage_4" }
        ),
        rimuru_sage_4 = Skill(
            L("大贤者Ⅳ：代理战斗"),
            L("战斗中由大贤者接管走位和攻击；每秒消耗25魔素，77%概率造成双倍伤害并闪避攻击。"),
            "sage", SAGE_Y, 4, "sage", "rimuru_skill_sage_4", false,
            { "rimuru_sage_5" }
        ),
        rimuru_sage_5 = Skill(L("大贤者Ⅴ：思考加速·绝对冷静"),
            L("所有负面理智变化减半；可开启半径13、每秒消耗20魔素的思考加速。"),
            "sage", SAGE_Y, 5, "sage", "rimuru_skill_sage_5", false,
            { "rimuru_sage_6" }),
        rimuru_sage_6 = Skill(L("进化：智慧之王"),
            L("所有魔素消耗降至原价的十分之一；思考加速升级为超速思考，并开放神之怒解析。"),
            "sage", SAGE_Y, 6, "sage", "rimuru_skill_sage_6"),

        rimuru_stomach_1 = Skill(
            L("胃袋空间Ⅰ：空间扩张"),
            L("胃袋容量由9格扩充至15格。"),
            "rimuru_stomach_space", STOMACH_Y, 1, "stomach", "rimuru_skill_stomach_1", true,
            { "rimuru_stomach_2" }
        ),
        rimuru_stomach_2 = Skill(
            L("胃袋空间Ⅱ：大空间扩张"),
            L("胃袋容量由15格扩充至30格。"),
            "rimuru_stomach_space", STOMACH_Y, 2, "stomach", "rimuru_skill_stomach_2", false,
            { "rimuru_stomach_3" }
        ),
        rimuru_stomach_3 = Skill(
            L("胃袋空间Ⅲ：时间停滞"),
            L("胃袋内一切会腐烂的物品停止老化。"),
            "rimuru_stomach_space", STOMACH_Y, 3, "stomach", "rimuru_skill_stomach_3", false,
            { "rimuru_stomach_4" }
        ),
        rimuru_stomach_4 = Skill(L("胃袋空间Ⅳ：返鲜"),
            L("胃袋中的食物以原本腐化速度的反向恢复新鲜度。"),
            "rimuru_stomach_space", STOMACH_Y, 4, "stomach", "rimuru_skill_stomach_4", false,
            { "rimuru_stomach_5" }),
        rimuru_stomach_5 = Skill(L("胃袋空间Ⅴ：修复"),
            L("胃袋中的未损坏武器、护甲和工具每天恢复最大耐久的20%。"),
            "rimuru_stomach_space", STOMACH_Y, 5, "stomach", "rimuru_skill_stomach_5", false,
            { "rimuru_stomach_6" }),
        rimuru_stomach_6 = Skill(L("进化：虚数空间"),
            L("魔法轮盘开放个人空间；空间内每秒恢复最大理智的3%。吞噬克劳斯可解析传送。"),
            "rimuru_stomach_space", STOMACH_Y, 6, "stomach", "rimuru_skill_stomach_6"),

        rimuru_oath_1 = Skill(L("誓约Ⅰ：魔物命名"),
            L("史莱姆魔法轮盘开放命名；最多记录5只，召唤3只普通魔物。"),
            "sage", OATH_Y, 1, "oath", "rimuru_skill_oath_1", true,
            { "rimuru_oath_2" }),
        rimuru_oath_2 = Skill(L("誓约Ⅱ：眷属扩充"),
            L("最多命名10只，召唤5只普通魔物。"),
            "sage", OATH_Y, 2, "oath", "rimuru_skill_oath_2", false,
            { "rimuru_oath_3" }),
        rimuru_oath_3 = Skill(L("誓约Ⅲ：群体誓约"),
            L("最多命名20只，召唤10只普通魔物。"),
            "sage", OATH_Y, 3, "oath", "rimuru_skill_oath_3", false,
            { "rimuru_oath_4" }),
        rimuru_oath_4 = Skill(L("誓约Ⅳ：巨兽盟约"),
            L("最多命名30只；召唤15只普通魔物，或单独召唤1只Boss／巨兽。"),
            "sage", OATH_Y, 4, "oath", "rimuru_skill_oath_4", false,
            { "rimuru_oath_5" }),
        rimuru_oath_5 = Skill(L("誓约Ⅴ：魔王军团"),
            L("最多命名50只；可召唤30只普通魔物，或1只Boss加30只普通魔物，或至多3只Boss。"),
            "sage", OATH_Y, 5, "oath", "rimuru_skill_oath_5", false,
            { "rimuru_oath_6" }),
        rimuru_oath_6 = {
            title = L("誓约Ⅵ：尚未开放"),
            desc = L("这一阶段仍在解析中，暂时无法购买。"),
            icon = "sage",
            pos = { LEVEL_X[6], OATH_Y },
            group = "oath",
            tags = { "rimuru_oath", "lock" },
            lock_open = function() return false end,
        },
    }

    -- A lock node cannot spend an insight point: CreateSkillTreeFor deliberately
    -- omits lock_open nodes from RPC_LOOKUP. Keep level VI as a real skill and
    -- put the awakening requirement on a separate lock for each branch.
    for _, group in ipairs({ "predator", "sage", "stomach" }) do
        local y = ({ predator = PREDATOR_Y, sage = SAGE_Y,
            stomach = STOMACH_Y })[group]
        local lock_id = "rimuru_" .. group .. "_awakening_lock"
        skills[lock_id] = AwakeningGate(group, y)
        skills["rimuru_" .. group .. "_6"].locks = { lock_id }
    end

    -- Controller navigation starts from the centre branch.
    skills.rimuru_sage_1.defaultfocus = true

    return { SKILLS = skills, ORDERS = ORDERS }
end

return BuildSkillsData
