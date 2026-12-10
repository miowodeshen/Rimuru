local L = require "rimuru_locale"
-- Native creature presentations attached to Rimuru without copying creature
-- brains/stategraphs. Boss forms remain player entities; their special combat
-- rules are implemented by rimuru_abilitybook.
local forms = {
    { id = "spider", label = L("蜘蛛"), prefabs = { "spider" }, facing = 4, bank = "spider", build = "spider_build", idle = "idle", move = "walk_loop", attack = "atk", can_attack = true, damage = function() return TUNING.SPIDER_DAMAGE end, icon = "spider.tex", aggression_key = "spider", affinity_tags = { "spider", "spiderwhisperer", "spiderdisguise" }, kin_tags = { "spider" } },
    { id = "mole", label = L("鼹鼠"), prefabs = { "mole" }, facing = 4, bank = "mole", build = "mole_build", idle = "idle", move = "walk_loop", flavor_sequences = { { "idle" }, { "walk_loop" } }, can_attack = false, icon = "mole.tex" },
    { id = "rabbit", label = L("兔子"), prefabs = { "rabbit" }, facing = 4, bank = "rabbit", build = "rabbit_build", idle = "idle", move = "run", flavor_sequences = { { "idle" }, { "run" } }, can_attack = false, icon = "rabbit.tex", aggression_key = "rabbit", affinity_tags = { "rabbit", "rabbitdisguise" }, kin_tags = { "rabbit" } },
    { id = "hound", label = L("猎犬"), prefabs = { "hound" }, facing = 4, bank = "hound", build = "hound_ocean", idle = "idle", move = "run_loop", attack = "atk", can_attack = true, damage = function() return TUNING.HOUND_DAMAGE end, kin_tags = { "hound" } },
    { id = "firehound", label = L("火猎犬"), prefabs = { "firehound" }, facing = 4, bank = "hound", build = "hound_red_ocean", idle = "idle", move = "run_loop", attack = "atk", can_attack = true, damage = function() return TUNING.FIREHOUND_DAMAGE end, kin_tags = { "hound" } },
    { id = "icehound", label = L("冰猎犬"), prefabs = { "icehound" }, facing = 4, bank = "hound", build = "hound_ice_ocean", idle = "idle", move = "run_loop", attack = "atk", can_attack = true, damage = function() return TUNING.ICEHOUND_DAMAGE end, kin_tags = { "hound" } },
    { id = "frog", label = L("青蛙"), prefabs = { "frog" }, facing = 4, bank = "frog", build = "frog", idle = "idle", move = "jump", attack = "atk", can_attack = true, damage = function() return TUNING.FROG_DAMAGE end, icon = "froglegs.tex", aggression_key = "frog", affinity_tags = { "frog" }, kin_tags = { "frog" } },
    { id = "bee", label = L("蜜蜂"), prefabs = { "bee" }, facing = 4, bank = "bee", build = "bee_build", idle = "idle", move = "walk_loop", attack = "atk", can_attack = true, can_fly = true, damage = function() return TUNING.BEE_DAMAGE end, icon = "bee.tex", kin_tags = { "bee" } },
    { id = "killerbee", label = L("杀人蜂"), prefabs = { "killerbee" }, facing = 4, bank = "bee", build = "bee_angry_build", idle = "idle", move = "walk_loop", attack = "atk", can_attack = true, can_fly = true, damage = function() return TUNING.BEE_DAMAGE end, icon = "killerbee.tex", kin_tags = { "bee" } },
    { id = "butterfly", label = L("蝴蝶"), prefabs = { "butterfly" }, facing = 2, bank = "butterfly", build = "butterfly_basic", idle = "idle_flight_loop", move = "flight_cycle", flavor_sequences = { { "land", "idle", "take_off" }, { "flight_cycle" } }, can_attack = false, can_fly = true, icon = "butterfly.tex" },
    { id = "bat", label = L("蝙蝠"), prefabs = { "bat" }, facing = 4, bank = "bat", build = "bat_basic", idle = "fly_loop", move = "fly_loop", attack = "atk", can_attack = true, can_fly = true, damage = function() return TUNING.BAT_DAMAGE end, icon = "batwing.tex" },
    { id = "catcoon", label = L("浣猫"), prefabs = { "catcoon" }, facing = 4, bank = "catcoon", build = "catcoon_build", idle = "idle_loop", move = "walk_loop", attack = "jump_atk", can_attack = true, damage = function() return TUNING.CATCOON_DAMAGE end },
    { id = "beefalo", label = L("皮弗娄牛"), prefabs = { "beefalo" }, facing = 6, bank = "beefalo", build = "beefalo_build", idle = "idle_loop", move = "walk_loop", attack = "atk", can_attack = true, damage = function() return TUNING.BEEFALO_DAMAGE.DEFAULT end },
    { id = "koalefant_summer", label = L("考拉象"), prefabs = { "koalefant_summer" }, facing = 6, bank = "koalefant", build = "koalefant_summer_build", idle = "idle_loop", move = "walk_loop", attack = "atk", can_attack = true, damage = function() return TUNING.KOALEFANT_DAMAGE end, kin_tags = { "koalefant" } },
    { id = "koalefant_winter", label = L("冬象"), prefabs = { "koalefant_winter" }, facing = 6, bank = "koalefant", build = "koalefant_winter_build", idle = "idle_loop", move = "walk_loop", attack = "atk", can_attack = true, damage = function() return TUNING.KOALEFANT_DAMAGE end, kin_tags = { "koalefant" } },
    { id = "tallbird", label = L("高脚鸟"), prefabs = { "tallbird" }, facing = 4, bank = "tallbird", build = "ds_tallbird_basic", idle = "idle", move = "walk_loop", attack = "atk", can_attack = true, damage = function() return TUNING.TALLBIRD_DAMAGE end },
    { id = "pigman", label = L("猪人"), prefabs = { "pigman" }, facing = 4, bank = "pigman", build = "pig_build", idle = "idle_loop", move = "walk_loop", attack = "atk", can_attack = true, work_actions = { CHOP = true, MINE = true }, damage = function() return TUNING.PIG_DAMAGE end, aggression_key = "pig", affinity_tags = { "pig" }, kin_tags = { "pig" } },
    { id = "merm", label = L("鱼人"), prefabs = { "merm" }, facing = 4, bank = "pigman", build = "merm_build", idle = "idle_loop", move = "walk_loop", attack = "atk", can_attack = true, work_actions = { CHOP = true, MINE = true, DIG = true, TILL = true }, damage = function() return TUNING.MERM_DAMAGE end, icon = "pondfish.tex", aggression_key = "merm", affinity_tags = { "merm", "playermerm" }, kin_tags = { "merm" } },
    { id = "bunnyman", label = L("兔人"), prefabs = { "bunnyman" }, facing = 4, bank = "manrabbit", build = "manrabbit_build", idle = "idle_loop", move = "walk_loop", attack = "atk", can_attack = true, damage = function() return TUNING.BUNNYMAN_DAMAGE end },
    { id = "crow", label = L("乌鸦"), prefabs = { "crow" }, facing = 2, bank = "crow", build = "crow_build", idle = "idle", move = "flap_loop", flavor_sequences = { { "peck", "idle" }, { "idle" } }, can_attack = false, can_fly = true, icon = "crow.tex" },
    { id = "robin", label = L("红雀"), prefabs = { "robin" }, facing = 2, bank = "crow", build = "robin_build", idle = "idle", move = "flap_loop", flavor_sequences = { { "peck", "idle" }, { "idle" } }, can_attack = false, can_fly = true, icon = "robin.tex" },
    { id = "robin_winter", label = L("雪雀"), prefabs = { "robin_winter" }, facing = 2, bank = "crow", build = "junco_build", idle = "idle", move = "flap_loop", flavor_sequences = { { "peck", "idle" }, { "idle" } }, can_attack = false, can_fly = true, icon = "robin_winter.tex" },
    { id = "canary", label = L("金丝雀"), prefabs = { "canary" }, facing = 2, bank = "crow", build = "canary_build", idle = "idle", move = "flap_loop", flavor_sequences = { { "peck", "idle" }, { "idle" } }, can_attack = false, can_fly = true, icon = "canary.tex" },
    -- atk2 belongs to the mutated laser state and deliberately separates or
    -- hides limbs. The normal atk keeps the base Deerclops build intact; the
    -- straight-spike and ice-lance differences are supplied by their VFX.
    { id = "deerclops", label = L("独眼巨鹿"), prefabs = { "deerclops" }, facing = 4, bank = "deerclops", build = "deerclops_build", idle = "idle_loop", move = "walk_loop", attack = "atk", special = "atk", special2 = "atk", special_sequence = { "atk" }, special2_sequence = { "atk" }, extra_skills = { { id="icelance", label=L("投掷冰枪"), sequence={"atk"} }, { id="taunt", label=L("威慑咆哮"), sequence={"taunt"} } }, can_attack = true, damage = function() return TUNING.DEERCLOPS_DAMAGE end, damage_multiplier = 1, is_boss = true, scale = 1.65, native_speed = 3 },
    { id = "bearger", label = L("熊獾"), prefabs = { "bearger" }, facing = 4, bank = "bearger", build = "bearger_build", idle = "idle_loop", move = "walk_loop", attack = "atk", special = "ground_pound", special2 = "atk2", special_sequence = { "ground_pound" }, special2_sequence = { "atk2", "atk2_pst" }, extra_skills = { { id="combo1", label=L("连续挥击一"), sequence={"atk1","atk1_pst"} }, { id="yawn", label=L("困倦咆哮"), sequence={"yawn","yawn_pst"} }, { id="charge", label=L("冲锋破坏"), sequence={"charge_pre","charge_loop","charge_pst"} } }, can_attack = true, damage = function() return TUNING.BEARGER_DAMAGE end, damage_multiplier = 1, is_boss = true, scale = 1, native_speed = function() return TUNING.BEARGER_RUN_SPEED or 6 end },
    { id = "moose", label = L("麋鹿鹅"), prefabs = { "moose" }, facing = 4, bank = "goosemoose", build = "goosemoose_build", idle = "idle", move = "hop", attack = "atk", special = "honk", special2 = "taunt_pre", special_sequence = { "honk" }, special2_sequence = { "taunt_pre", "taunt", "taunt_pst" }, extra_skills = { { id="preen", label=L("整理羽毛"), sequence={"idle_3"} }, { id="twitch", label=L("警觉抖动"), sequence={"idle_2"} }, { id="glide", label=L("滑翔姿态"), sequence={"glide","land"} } }, can_attack = true, damage = function() return TUNING.MOOSE_DAMAGE end, damage_multiplier = 1, is_boss = true, scale = 1.55, native_speed = function() return TUNING.MOOSE_RUN_SPEED or 8 end },
    { id = "dragonfly", label = L("龙蝇"), prefabs = { "dragonfly" }, facing = 6, bank = "dragonfly", build = "dragonfly_build", idle = "idle", move = "walk", attack = "atk", special = "taunt", special2 = "vomit", special_sequence = { "taunt_pre", "taunt", "taunt_pst" }, special2_sequence = { "vomit" }, extra_skills = { { id="enrage", label=L("火焰暴怒"), sequence={"fire_on","walk_angry_pre","walk_angry"} }, { id="summon_lavae", label=L("召唤熔岩虫"), sequence={"vomit"} } }, can_attack = true, can_fly = true, damage = function() return TUNING.DRAGONFLY_DAMAGE end, damage_multiplier = 1, is_boss = true, scale = 1.3, native_speed = function() return TUNING.DRAGONFLY_SPEED or 4 end },
}

local guide_descs = {
    spider = L("利姆鲁大人，蜘蛛的习性已记下。它还能提供蛛网行走样本；解析完成后，走在蛛网上会快15%。"),
    mole = L("鼹鼠的夜视很适合您。首次解析便可得到暖色夜光，默认按N开关，也能在配置里改键。鼹鼠形态不能普通攻击。"),
    rabbit = L("兔子十分敏捷。吞噬5只后，兔类机动累计带来25%移速；模样也会一并记下。"),
    hound = L("猎犬的模样已记下。拟态后可以攻击，威力是普通猎犬的两倍。"),
    firehound = L("火猎犬会留下燃烧耐性样本。累积到阈值，您便能免疫燃烧。"),
    icehound = L("冰猎犬会留下冰冻耐性样本。累积到阈值，您便能免疫冰冻。"),
    frog = L("青蛙形态可以跳跃，攻击威力为原来的两倍。只要您不先攻击同族，青蛙就不会把您当成敌人。"),
    bee = L("蜜蜂的模样与飞行样本都已记下。拟态后可以飞，也可以攻击。"),
    killerbee = L("杀人蜂的模样与飞行样本都已记下。拟态后可以飞，也可以攻击。"),
    butterfly = L("蝴蝶能教会您飞行。它的拟态轻巧，却没有普通攻击。"),
    bat = L("蝙蝠提供飞行样本。拟态后既能飞行，也能攻击。"),
    catcoon = L("浣猫的扑击很灵活。拟态后这一击的威力为原生两倍。"),
    beefalo = L("皮弗娄牛的模样已记下。拟态攻击威力为原生两倍。"),
    koalefant_summer = L("考拉象的模样已记下。拟态攻击威力为原生两倍。"),
    koalefant_winter = L("冬象的模样已记下。拟态攻击威力为原生两倍。"),
    tallbird = L("高脚鸟的模样已记下。拟态攻击威力为原生两倍。"),
    pigman = L("猪人会把拟态的您当成同族，直到您主动攻击他们。这个形态可以徒手或持工具砍树、挖矿。"),
    merm = L("鱼人会把拟态的您当成同族，直到您主动攻击他们。这个形态可以砍树、挖矿；持工具还能挖掘和耕地。"),
    bunnyman = L("兔人的模样已记下。拟态攻击威力为原生两倍。"),
    crow = L("乌鸦带来飞行样本。拟态后能飞，却不能普通攻击。"),
    robin = L("红雀带来飞行样本。拟态后能飞，却不能普通攻击。"),
    robin_winter = L("雪雀带来飞行样本。拟态后能飞，却不能普通攻击。"),
    canary = L("金丝雀带来飞行样本。拟态后能飞，却不能普通攻击。"),
    deerclops = L("F强制寒冰攻击；B打开技能轮盘，可选环形冰震、直线冰刺、投掷冰枪与威慑咆哮。特技射程按原Boss招式；冰刺保留原版破冰声，施法期间暂时停步。每秒消耗1%最大魔素。"),
    bearger = L("F强制高伤拍击；左右键分别为震地粉碎和连续挥击。B轮盘另保留困倦咆哮、另一套连续挥击与冲锋破坏。每秒消耗1%最大魔素。"),
    moose = L("F强制击退攻击；B打开技能轮盘，可选缴械鸣叫、风压冲击、整理羽毛、警觉抖动与滑翔姿态。每秒消耗1%最大魔素。"),
    dragonfly = L("F强制火焰挥击；B打开技能轮盘，可选燃烧震地、喷吐火焰、火焰暴怒与召唤熔岩虫。动作、声音和特效同步播放。每秒消耗1%最大魔素。"),
}

if TUNING.RIMURU_LANGUAGE == "en" then
    local english_descs = {
        spider = "Devouring a Spider records this form and provides Web Walking samples. Once unlocked, move 15% faster on webs.",
        mole = "Devouring a Mole records this form. Its first analysis grants warm night vision. Press N to toggle it by default; the key is configurable. This form cannot attack normally.",
        rabbit = "Devouring Rabbits records this form. Each gives Speed progress; five grant a total 25% movement bonus.",
        hound = "Devouring a Hound records this form. Its attacks deal twice the normal Hound damage.",
        firehound = "Devouring a Fire Hound records this form and provides Burn Immunity samples.",
        icehound = "Devouring an Ice Hound records this form and provides Freeze Immunity samples.",
        frog = "Devouring a Frog records this leaping form. Its attacks deal double damage. Frogs remain friendly until you attack one of them.",
        bee = "Devouring a Bee records this form and provides flight samples. It can attack and fly.",
        killerbee = "Devouring a Killer Bee records this form and provides flight samples. It can attack and fly.",
        butterfly = "Devouring a Butterfly records this form and provides flight samples. It can fly but cannot attack.",
        bat = "Devouring a Bat records this form and provides flight samples. It can attack and fly.",
        catcoon = "Devouring a Catcoon records this form. Its pounce deals double normal damage.",
        beefalo = "Devouring a Beefalo records this form. Its attacks deal double normal damage.",
        koalefant_summer = "Devouring a Koalefant records this form. Its attacks deal double normal damage.",
        koalefant_winter = "Devouring a Winter Koalefant records this form. Its attacks deal double normal damage.",
        tallbird = "Devouring a Tallbird records this form. Its attacks deal double normal damage.",
        pigman = "Devouring a Pigman records this form. Pigmen accept the disguise until you attack one. You can chop and mine barehanded or with tools.",
        merm = "Devouring a Merm records this form. Merms accept the disguise until you attack one. You can chop and mine barehanded; tools also allow digging and tilling.",
        bunnyman = "Devouring a Bunnyman records this form. Its attacks deal double normal damage.",
        crow = "Devouring a Crow records this form and provides flight samples. It can fly but cannot attack.",
        robin = "Devouring a Robin records this form and provides flight samples. It can fly but cannot attack.",
        robin_winter = "Devouring a Snowbird records this form and provides flight samples. It can fly but cannot attack.",
        canary = "Devouring a Canary records this form and provides flight samples. It can fly but cannot attack.",
        deerclops = "F forces an ice attack; B opens the boss wheel with circular frost shock, straight ice spikes, ice lance, and roar. Specials follow the original boss range and sounds. Casting briefly stops movement. Costs 1% max magicules per second.",
        bearger = "F forces a heavy strike. Mouse buttons use ground slam and repeated swipes. B also offers drowsy roar, another swipe, and a destructive charge. Costs 1% max magicules per second.",
        moose = "F forces a knockback hit. B offers disarming call, gust, preen, alert, and glide. Costs 1% max magicules per second.",
        dragonfly = "F forces a fiery strike. B offers burning slam, fire breath, enraged flames, and Lavae summon, with matching effects and sounds. Costs 1% max magicules per second.",
    }
    for id, desc in pairs(english_descs) do guide_descs[id] = desc end
end

local by_id = {}
local by_prefab = {}
for index, form in ipairs(forms) do
    form.index = index
    form.mask = 2 ^ (index - 1)
    form.guide_desc = guide_descs[form.id]
    by_id[form.id] = form
    for _, prefab in ipairs(form.prefabs) do
        by_prefab[prefab] = form
    end
end

return {
    forms = forms,
    by_id = by_id,
    by_prefab = by_prefab,
}
