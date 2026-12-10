local L = require "rimuru_locale"
local Widget = require "widgets/widget"
local Image = require "widgets/image"
local Text = require "widgets/text"
local TextButton = require "widgets/textbutton"
local AddPageDragSurface = require "widgets/rimuru_draghandle"
local UIAnim = require "widgets/uianim"
local MIMIC_DEFS = require "rimuru_mimic_defs"
local BOSS_SKILL_KEY_NAME = string.upper(string.char(TUNING.RIMURU_BOSS_SKILL_KEY or KEY_G))
local BOSS_SECONDARY_KEY_NAME = string.upper(string.char(TUNING.RIMURU_BOSS_SECONDARY_SKILL_KEY or KEY_H))
local MAGIC_KEY_NAME = string.upper(string.char(TUNING.RIMURU_MAGIC_KEY or KEY_C))
local PAGE_SCALE = 1.5
local FONT_SCALE = 2
local BODY_FONT_SCALE = TUNING.RIMURU_GUIDE_FONT_SCALE or 1.15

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

local function WrapGuideText(value, max_units)
    if TUNING.RIMURU_LANGUAGE ~= "en" then
        return WrapChinese(value, max_units)
    end
    local lines = {}
    for paragraph in (tostring(value) .. "\n"):gmatch("(.-)\n") do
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

local PAGES = {
    {
        title = L("告。基础行动"),
        body = L("利姆鲁大人，轻按大贤者键，便能在人形与史莱姆之间切换。史莱姆不能战斗、采集、用工具或飞行；检查目标和收放物品仍然可以。\n\n想吞噬生物，请先把它打到斩杀线，再以史莱姆形态右键。成组物品每次只解析一份。积累足够样本后，我会为您开启拟态轮盘。能战斗的普通拟态，攻击威力是原物种的两倍。\n\n飞行样本须来自真正会飞的生物。解析进度在系统面板里，点选能力即可查看来源。"),
    },
    {
        title = L("告。史莱姆本体"),
        body = L("利姆鲁大人，您不会在冰面滑倒。受到普通攻击仍会掉血，不过受击动作不会打断正在做的事，挥刀时也一样。\n\n请别把霸体当成无敌；特殊控制仍可能生效。史莱姆本体无法直接攻击，想用龙魔刀和战斗魔法，请先恢复人形。"),
    },
    {
        title = L("告。元素解析"),
        body = L("冰块、冰淇淋、寒冬衣帽和寒冰法杖会留下低温样本；冰猎犬与独眼巨鹿可推进冰冻免疫。低温耐受满级后，0℃及以下每秒回复最大生命的1%，安全下限为-20℃。\n\n火把、木炭、火焰法杖、红色护符和龙鳞会留下高温样本；火猎犬、龙蝇与岩浆虫可推进燃烧免疫。高温耐受满级后，40℃及以上每秒回复最大生命的1%，安全上限为90℃。冷热耐受均达到满级后，将获得「热变动无效」。在元素魔法轮盘选择「恒温」即可免费开启或关闭：开启时体温恒定21℃，关闭时随环境变化，原有冷热耐受与再生能力仍保留。\n\n伏特羊、电池、蓄电池和避雷针可提供电流样本。电免满级后，电击既不伤您，也不会打断动作；夜视仍可保持。记录黑雷后，还能用1点魔素为物品补1点耐久或能量。"),
    },
    {
        title = L("告。生命解析"),
        body = L("普通食物解析5份、肉食20份、料理50份，依次可得再生、快速再生、超速再生。\n\n猪人样本带来快速采集。洞穴蜘蛛、蜗牛龟、石虾会依次推进外骨骼、魔能装甲与魔王斗铠。这些是常驻身体能力，无需穿戴；装备护甲先结算。若身体装甲将伤害降为0，您会回应攻击者，至少间隔5秒。\n\n潮湿物品、鱼与水生生物提供水分样本。解析完成后，潮湿不再损失理智，手持武器与工具也不会因潮湿脱手；湿度达到20、50、80时，依次获得移动、魔素与生命恢复增益。蜘蛛、兔类、鼹鼠则分别可解析蛛网行走、疾速与夜视。"),
    },
    {
        title = L("告。能力进化"),
        body = L("利姆鲁大人，四条路线各有用途，可按需要分配科技点。\n\n捕食者Ⅰ提高斩杀线；Ⅱ让吞噬永久增加生命上限；Ⅲ允许吞噬合条件的Boss；Ⅳ开放区域资源吞噬；Ⅴ将胃袋普通格扩至50。\n\n大贤者Ⅰ、Ⅱ将样本需求降至75%、50%；Ⅲ开放特殊魔法；Ⅳ开放代理战斗；Ⅴ带来绝对冷静与思考加速。\n\n胃袋初始9格；Ⅰ扩至15格，Ⅱ扩至30格，Ⅲ停止腐坏，Ⅳ让食物返鲜，Ⅴ修复未损坏的耐久物品。龙魔刀槽单独计算。\n\n誓约Ⅰ开放魔物命名与魔物管理名册，Ⅱ至Ⅴ逐步扩充名册与同时召唤上限；Ⅳ以后可与Boss和巨兽立誓。Ⅵ暂未开放。"),
    },
    {
        title = L("告。捕食者与胃袋进化"),
        body = L("利姆鲁大人，捕食者Ⅳ之后，史莱姆形态按 ") .. MAGIC_KEY_NAME .. L(" 会打开专属轮盘。选点最远10单位，落点半径10内的树、矿石、植物、作物和地面物品都会被吞噬，您种下的也一样。每次耗50魔素，没有额外冷却；所得放进胃袋，装不下的落在地上。捕食者Ⅴ将普通格扩至50，分两页，每页最多30格。\n\n胃袋Ⅳ会让食物按原腐化速度反向返鲜。胃袋Ⅴ则让未损坏的武器、护甲和工具每天恢复最大耐久的20%。燃料不在此列；耐久归零而消失的物品也无法找回。"),
    },
    {
        title = L("告。大贤者Ⅴ"),
        body = L("利姆鲁大人，绝对冷静会把所有负面理智变化减半，瞬间损失和持续下降都算在内。原本吃食物不掉理智的特性仍在。\n\n思考加速从人形魔法轮盘开启。半径13内，除您之外的生物移动和攻击节奏降至约50%，队友、其他玩家和Boss也会受到影响；每秒消耗20魔素。季节、天气与作物生长照常进行，部分Boss特殊技能的计时也可能不变。"),
    },
    {
        title = L("告。觉醒魔王与暴食之王"),
        body = string.format(L("吞噬梦魇疯猪，便可觉醒魔王。不过请留意：全世界梦魇疯猪的生命是原版十倍，攻击是五倍。\n\n觉醒后，基础空手攻击为初始的%g倍，基础移速为初始的%g倍，兔类等额外加速仍会继续乘算。最大生命低于1000的生物无法直接伤害您；挡下攻击时会说专门的台词，每5秒最多一次。三条六级路线都需先点满各自前五级，再花科技点。\n\n捕食者Ⅵ·暴食之王把吞噬阈值提高到30%%生命或500生命，并在史莱姆轮盘增加独立的范围生物吞噬。选点及半径都是10；虚线圈会标出范围，合条件的生物逐只结算吞噬和恢复。"), TUNING.RIMURU_AWAKENED_ATTACK_MULTIPLIER or 10, TUNING.RIMURU_AWAKENED_SPEED_MULTIPLIER or 2),
    },
    {
        title = L("告。智慧之王与虚数空间"),
        body = L("大贤者Ⅵ·智慧之王会把魔素消耗降至原来的十分之一，思考加速也会升为超速思考，让范围内其他生物的移动与攻击节奏降至10%。此后吞噬球状光虫，我便能记录神之怒。\n\n胃袋Ⅵ·虚数空间为每位利姆鲁开启独立的纯黑房间，可以放置物品和建筑。昼夜、饥饿与腐坏照常进行，外界雨和鸟不会出现，室温恒定21℃；角色体温仍按原规则变化。室内每秒回复最大理智的3%。再次施法、死亡或断线，都会返回原位置。此后吞噬克劳斯，还可记录地图传送。"),
    },
    {
        title = L("告。魔法记录"),
        body = L("利姆鲁大人，按 ") .. MAGIC_KEY_NAME .. L(" 或点左下角按钮，便能打开魔法轮盘。黑雷、黑焱、水冰大魔枪、神之怒、龙卷风和龙魔刀属性已归入「元素魔法」；先点它展开，再选具体法术。「大贤者」统合代理战斗与思考加速；「誓约」收录物品召回和魔物召唤，名册按生产岗位、驻守与空闲分类，疗伤中的魔物会注明状态。选好方向或落点再施法；快捷键可在配置中调整。\n\n黑雷要先完成大贤者Ⅲ与电流耐性，再承受一次雷击；记录后还可右键充能物品。黑焱需要大贤者Ⅲ、燃烧免疫与高温耐受满级，射程44.625。水冰大魔枪需要大贤者Ⅲ、冰冻免疫、低温耐受与水分吸收满级；先造成伤害，再累积目标的寒冷值，达到冻结阈值才会结冰。\n\n召回龙魔刀耗15魔素。分别吞噬四季Boss后可用龙卷风，耗50魔素。智慧之王后吞噬球状光虫可记录神之怒：白天自动锁定半径20内的敌人，每秒每目标两束，巨兽三束；每束基础伤害100+最大魔素/10，耗魔10。黄昏伤害减半且耗魔翻倍；夜晚和洞穴无法施放。智慧之王的耗魔减免仍适用。"),
    },
    {
        title = L("告。龙魔刀宝石槽"),
        body = L("利姆鲁大人，右键物品栏里的龙魔刀，就能看见它唯一的宝石槽。宝石会随刀保存，一次只生效一种；换下的回背包，背包满时落在脚边。\n\n红宝石每次命中追加最大魔素/100的火伤，25%概率点燃。蓝宝石累积3点寒冷值并留下蓝宝石鹿的冰泉：敌人减速50%，离开后再持续1秒，您不会受自己的冰泉影响。当前分片最多保留3处刀刃冰泉，新的一处会替换最早的。紫宝石追加最大魔素/60的电击伤害。"),
    },
    {
        title = L("告。龙魔核与剑气"),
        body = L("用红、黄、蓝、紫、橙、绿宝石与彩虹宝石各一颗，可合成龙魔核。镶入龙魔刀后，物理和位面伤害翻倍；左键改为前方半圆近战，每次有70%概率随机发出一道穿透敌人的火、冰或雷剑气。\n\n右键敌人或空地，可以主动发射一道；拿着种子或建筑物品时，种植和建造会优先执行。主动发射的伤害是近战触发剑气的50%，射程26.775，每个命中目标分别结算伤害与元素效果。寒冰剑气留下的冰泉也受最多3处限制。"),
    },
    {
        title = L("告。代理战斗与霸气"),
        body = L("利姆鲁大人，大贤者Ⅳ之后，附近有仇恨您的敌人时，我可以接管战斗，自动走位攻击。每次直接伤害有77%概率翻倍，受到攻击时有77%概率闪避；暴击与闪避都会显示飘字。每秒耗25魔素，自然回复照常。连按两次F或同一方向键可夺回控制；目标死亡、失去仇恨或魔素不足时，我也会退出。\n\n魔王霸气可在轮盘开启，影响半径15，每秒耗10魔素。地面紫黑纹样可在配置中关闭，恐惧字样仍会显示。吞噬裸鼹鼠蝙蝠得雏形：减速30%；吞噬暗影生物得成熟：减速50%，攻击频率和伤害减半；吞噬独眼巨鹿得最终阶段：最大生命低于1000、非Boss且非巨兽的敌对及中立生物以正常移速的20%逃跑。离开范围后仅逃跑继续3秒，其他减益立即结束。您也可以直接取得更高阶段。"),
    },
    {
        title = L("告。专属物品"),
        body = L("利姆鲁大人，胃袋·星界囊初始有9格。胃袋Ⅰ、Ⅱ扩至15、30格；捕食者Ⅴ扩至50格，分两页。胃袋Ⅲ停止腐化，Ⅳ使食物返鲜，Ⅴ修复尚未损坏的耐久物品。龙魔刀有单独的槽位。\n\n龙魔刀不会损坏，宝石槽可放红、蓝、紫宝石或龙魔核。大贤者的锦囊可查阅能力、物品和拟态图鉴。龙魔核由您亲手制作，用来强化龙魔刀。\n\n魔王寝宫是唯一可制作、可收起的物品。在地表放下入口，会进入「魔王寝宫·表」；在洞穴放下，则进入「魔王寝宫·里」。两间房各自保存箱子、建筑和地面物品；里侧的东西不会出现在表侧。退出会回到进入前的位置，不必跨分片读条。无人时可收起；遗失可耗15魔素召回。室内有人便不能收起或召回。镜头固定在房间中心。"),
    },
    {
        title = L("告。Boss拟态"),
        body = L("利姆鲁大人，拟态Boss时，F为无目标强制攻击；") .. BOSS_SKILL_KEY_NAME .. L(" 打开全部特技。鼠标左右键会施放攻击型特技，右键招式也可按 ") .. BOSS_SECONDARY_KEY_NAME .. L(" 触发。警觉、整理羽毛和咆哮等无伤动作仍在轮盘里。\n\n独眼巨鹿可用寒冰震荡、连续冰刺、冰枪与威慑咆哮；熊獾可震地、挥击、困倦咆哮与冲锋；麋鹿鹅可缴械鸣叫、风压冲击、整理羽毛与滑翔；龙蝇可燃烧震地、喷火、暴怒并召唤熔岩虫。\n\n特技使用对应原Boss的射程与命中范围，普攻保持原设定。冰刺、震地、风压与火焰使用原版技能声；蓄力时会短暂停步。伤害另加当前魔素的十分之一，每秒消耗最大魔素的1%。"),
    },
}

table.insert(PAGES, {
    title = L("告。科技点规则"),
    body = string.format(L("利姆鲁大人，起始科技点由模组配置决定，当前%d点，可选0至9点；之后仍可照常取得科技经验。每获得3个原版科技点，还会额外获得1点誓约洞察，最多5点；默认配置下四条路线可共得23点，正好点满全部已开放节点。经验会随同一账号的角色档案保存，新世界可能带有旧经验，起始点不会重复叠加。\n\n前三条路线的第六级仍需各自前五级、一个科技点和本次角色吞噬梦魇疯猪后的觉醒。誓约第六级暂未开放。"),
        TUNING.RIMURU_STARTING_SKILL_POINTS or 3),
})

table.insert(PAGES, {
    title = L("告。换角进度"),
    body = L("利姆鲁大人，经天体传送门换成别的角色后，只要在同一世界、同一账号再次选择利姆鲁，我会恢复魔素当前值与上限、吞噬所得生命上限和解析记录。科技经验及已选节点由游戏角色档案保留。\n\n不同存档、不同玩家之间不能转移这份进度。换角前携带的物品与装备依照游戏原规则处理。"),
})

table.insert(PAGES, {
    title = L("告。誓约与命名"),
    body = L("利姆鲁大人，誓约Ⅰ之后，在誓约子轮盘或史莱姆专属轮盘选择「魔物命名」，再点选尚无主人的生物。目标目前有多少生命都不影响命名。只可选择无主的活体生物；窗口会显示永久魔素上限代价，填写名字时目标停止攻击。输入名字并选颜色，我会将它收入虚数空间名册；所有玩家都能看到召唤后头顶的名字。名字最多12个汉字或24个英文字母。\n\n命名要永久牺牲魔素上限，数值为目标最大生命除以十并向上取整，至少留给您1点上限。魔物死亡也不返还。誓约Ⅰ至Ⅴ依次可保存5、10、20、30、50只；第Ⅵ级尚未开放。誓约Ⅳ起可以命名Boss和巨兽。\n\n誓约轮盘的「管理魔物」可查看名册与场所，召唤、收回；右键已召唤的魔物可在独立指挥轮盘中下达命令。召唤耗费原命名代价的十分之一当前魔素；智慧之王只降低召唤耗费，不降低永久牺牲。您受击或主动攻击时，所有能战斗的魔物会先护主，战斗后恢复原命令。蜜蜂和蝴蝶能采成熟蜂箱；猎犬可狩猎比自己弱的猎物；猪人、鱼人、兔人可采集、砍树和挖矿。每只魔物有九格随身背包，右键魔物即可查看；背包满时自动把战利品送进个人虚数空间的三百格虚空宝箱。宝箱有十页、每页三十格，在地表与洞穴共用，并持续返鲜食物。打开胃袋或宝箱后，按住Shift左键点击物品，即可整组转入或取出；宝箱右上方可直接关闭。宝箱也满时魔物会停止工作并向您报告。战死时背包物品落在原地；收回魔物时背包一起保存。未列出的物种至少能跟随、驻守并进行原生攻击。\n\n誓约Ⅰ至Ⅲ同时最多召唤3、5、10只普通魔物；Ⅳ可召唤15只普通，或单独一只Boss；Ⅴ可召唤30只普通，或一只Boss加30只普通，或仅2至3只Boss。战死将永久移出名册。死亡、断线、换角和跨地表洞穴时，存活的魔物自动收回，之后请手动召唤。"),
})

table.insert(PAGES, {
    title = L("告。魔物的岗位"),
    body = L("利姆鲁大人，命名后魔物的最大生命与基础攻击成为原来的三倍，移动速度提高30%。命名所牺牲的魔素上限仍按强化前生命计算。未召唤的魔物留在虚数空间，每天恢复强化后最大生命的30%；战死仍会永久离开名册。\n\n「跟随」的魔物会陪您行动。能战斗的会协助攻击您正在交战的目标；会砍树或挖矿的魔物也会在您动手时帮忙处理同一目标。驻守以发令处为中心守卫25单位，不先攻击中立生物；敌人威胁您或附近建筑时才会迎战。狩猎、砍树、挖矿、采集与采蜜同样固定在发令处25单位内，不会因您走远而跟来；您在岗位附近遇袭时，它们先放下工作护主，远处的战斗不会拉走岗位魔物。猎犬寻找比自己弱的兔子、火鸡和青蛙等猎物，使用原生攻击动作。由它击杀的猎物掉落会直接收入九格背包，装不下再送虚空宝箱，不会被猎犬吃掉。砍树、挖矿和采集连续5秒没有目标便自动收回；狩猎、驻守和采蜜继续待命。战斗或储物已满时不会误触发无目标收回。\n\n告。离玩家太远时，世界会让生物休眠，实际采集与狩猎暂时停止；回到附近便继续。画面边缘不是休眠边界，具体距离由游戏控制。"),
})

table.insert(PAGES, {
    title = L("告。传送与刀刃属性"),
    body = L("利姆鲁大人，选中传送魔法后，地图左键仍可拖动；请右键已探索且可站立的地点传送。每次基础消耗200魔素，虚数空间内不能使用。\n\n龙魔刀镶嵌龙魔核时，人形魔法轮盘会出现「龙魔刀属性」。展开后可选随机、火焰、寒冰或雷电，不消耗魔素。设置同时作用于近战概率触发的剑气和右键主动发射的剑气；它只改变剑气元素，不改变70%触发率、伤害或射程。选择会随龙魔刀保存，换下龙魔核后暂不生效，重新镶入又会恢复。"),
})

table.insert(PAGES, {title = L("告。伐木场"), body = L("利姆鲁大人，誓约Ⅰ后，可在专属制作栏制作伐木场施工包，消耗木板4、绳索2、木头12。占地约25.5×19.8，工作半径约16.3；场地范围不能重叠。无需清除附近草丛和树木，但标牌中心不能被占用，场内不能覆盖其他建筑或悬空地面。\n\n场地不自动生成围墙、围栏或门，您可自行围建与拆除。右键中央标牌安排最多五只猪人、鱼人或兔人入驻，查看背包、收回魔物，或领取到虚空宝箱。入驻占用同时召唤额度。每天每只最多补四棵大常青树，场内最多二十棵，随机分散排列，只补空点；每棵树所需砍伐次数为原版十倍。无人靠近时每只每十个游戏日结算木头3和松果2，背包满即停，不补欠产。\n\n断线、死亡、换角色或分片后，魔物仍留在原场地。原账号恢复利姆鲁后回来领取。入驻魔物濒死时回虚数空间，每游戏日恢复30%最大生命，满血后再工作；主人是否在线不影响疗养。拆标牌前先收回魔物。旧施工包仍可放置，会退还原围挡材料；已建旧围墙保留为可独立拆除的普通墙体。")})

table.insert(PAGES, {title=L("告。誓约皮弗娄牛"),body=L("命名皮弗娄牛后，它会直接完成驯养，驯化度和服从度保持满值，也不再发情。召唤后可像原版驯牛一样安装鞍具并骑乘。骑乘时由您控制移动与攻击；收回时先安全下牛，鞍具会随牛一同保存，下次召唤即可继续使用。命名强化、虚数空间恢复和誓约名册仍按共同规则处理。")})
table.insert(PAGES, {title=L("告。其他生产场"),body=L("誓约Ⅰ后可制作采矿场、采集场、蜂场和狩猎场施工包。各场占地约25.5×19.8，最多五只，不能覆盖天然池塘或与其他场地重叠，不自动建墙。右键中央木牌入驻、查看背包、收回或领取。\n\n采矿、采集支持猪人、猪人守卫、鱼人、鱼人守卫和兔人；蜂场只支持普通蜜蜂；狩猎场支持普通、火焰及寒冰猎犬。采矿与伐木每只最多准备四处资源、每场最多二十处，分散排布且工人优先使用不同资源；单处开采次数增加十倍，休眠每十个游戏日结算一批。采集、蜂场、狩猎保持原结算节奏。狩猎场有四个兔洞和四处浆果丛，猎犬就近捕猎兔子和火鸡，不生成青蛙或池塘。活动时执行真实工作，休眠按游戏时间结算，满包暂停。濒死疗养后恢复工作，主人掉线不撤离。")})

if TUNING.RIMURU_LANGUAGE == "en" then
    local english_pages = require "rimuru_guide_en"
    local expanded = {}
    for index, page in ipairs(PAGES) do
        local body = english_pages[index]
        if body == nil then
            table.insert(expanded, page)
        else
            -- Keep both book columns within the illustrated paper. Long English
            -- explanations become continuation spreads instead of spilling out.
            local chunks, chunk = {}, ""
            for paragraph in (body .. "\n\n"):gmatch("(.-)\n\n") do
                local piece = ""
                for word in paragraph:gmatch("%S+") do
                    if #piece > 0 and #piece + #word + 1 > 260 then
                        if #chunk + #piece + 2 > 530 and chunk ~= "" then
                            table.insert(chunks, chunk)
                            chunk = ""
                        end
                        chunk = chunk == "" and piece or chunk .. "\n\n" .. piece
                        piece = ""
                    end
                    piece = piece == "" and word or piece .. " " .. word
                end
                if piece ~= "" then
                    if #chunk + #piece + 2 > 530 and chunk ~= "" then
                        table.insert(chunks, chunk)
                        chunk = ""
                    end
                    chunk = chunk == "" and piece or chunk .. "\n\n" .. piece
                end
            end
            if chunk ~= "" then table.insert(chunks, chunk) end
            for continuation, part in ipairs(chunks) do
                table.insert(expanded, {
                    title = page.title .. (continuation > 1 and " (cont.)" or ""),
                    body = part,
                })
            end
        end
    end
    PAGES = expanded
end

local MIMIC_UI_SCALE = {
    spider = .8, mole = 1.1, rabbit = 1.15,
    hound = .62, firehound = .62, icehound = .62,
    frog = .9, bee = .85, killerbee = .85, butterfly = .85, bat = .75,
    catcoon = .7, beefalo = .36, koalefant_summer = .35,
    koalefant_winter = .35, tallbird = .4, pigman = .5, bunnyman = .5,
    crow = .8, robin = .8, robin_winter = .8, canary = .8,
}

-- Two entries per spread keep every illustration and description on a real
-- paper page instead of crossing the central binding.
for first = 1, #MIMIC_DEFS.forms, 2 do
    local page = { title = L("拟态图鉴"), entries = {} }
    for index = first, math.min(first + 1, #MIMIC_DEFS.forms) do
        local form = MIMIC_DEFS.forms[index]
        table.insert(page.entries, {
            label = form.label,
            bank = form.bank,
            build = form.build,
            anim = form.id == "mole" and "idle" or form.idle,
            scale = MIMIC_UI_SCALE[form.id] or .6,
            desc = form.guide_desc or (form.attack ~= nil
                and L("吞噬后记录该拟态；拟态攻击伤害为原生的2倍。")
                or L("吞噬后记录该拟态；此形态没有普通攻击能力。")),
        })
    end
    table.insert(PAGES, page)
end

local ITEM_CARDS = {
    { label=L("龙魔刀"), icon="rimuru_sword", desc=L("这把刀只属于您，也不会损坏。右键可查看单格宝石槽；红、蓝、紫宝石与龙魔核都能镶入，宝石会随刀保存。遗失时可耗15魔素召回。") },
    { label=L("胃袋·星界囊"), icon="rimuru_stomach_space", desc=L("起初有9格；胃袋Ⅰ、Ⅱ扩至15和30格，捕食者Ⅴ扩至50格并分页。胃袋Ⅲ停止腐化，Ⅳ让食物返鲜，Ⅴ修复未损坏的耐久物品。龙魔刀另有专用槽。") },
    { label=L("龙魔核"), icon="rimuru_dragon_core", desc=L("请备齐红、黄、蓝、紫、橙、绿宝石与彩虹宝石各一颗。合成后镶入龙魔刀，便能强化刀刃并主动发射远程剑气。") },
    { label=L("大贤者的锦囊"), icon="rimuru_sage_guide", desc=L("我把能力、魔法、物品与拟态记录在这里。想查阅时右键打开，再次右键即可合上。") },
    { label=L("魔王寝宫"), icon="rimuru_portable_house", desc=L("利姆鲁大人，寝宫物品只有一件。地表入口通往「魔王寝宫·表」，洞穴入口通往「魔王寝宫·里」；两间房各自保存物品。无人时可收起，遗失可耗15魔素召回。") },
    { label=L("虚空宝箱"), icon="rimuru_void_chest", desc=L("告。您的虚数空间里有一只专属宝箱，共十页三百格。地表与洞穴共用库存，食物在其中持续返鲜。魔物九格背包装满后会自动转存；宝箱也满时魔物暂停工作。") },
}
if TUNING.RIMURU_LANGUAGE == "en" then
    local english = {
        "A unique, unbreakable blade. Right-click to open its real gem socket. Accepts Red, Blue, or Purple Gems and a Dragon Core. Recall it from the magic wheel for 15 magicules.",
        "Starts with 9 slots. Stomach I and II expand it to 15 and 30; Predator V to 50 over two pages. Later skills prevent spoilage, restore freshness, and repair surviving durable items.",
        "Craft from one each of six colored gems and an Iridescent Gem. Socket it into the Dragon Demon Blade to empower it and unlock right-click ranged blade waves.",
        "Carried from the start. Read about abilities, magic, items, and mimic forms. Right-click it again to close the book.",
        "Only one portable chamber can be crafted per world. Place it on the surface to visit the Outer Chamber, or in the caves to visit the Inner Chamber. Each room keeps its own contents. Pack it while empty, or recall it for 15 magicules if lost.",
        "A personal chest in the Imaginary Space with ten pages and 300 slots. Surface and cave visits share its contents; food gradually regains freshness. Full companion bags transfer their loot here. Companions pause work when the chest is also full.",
    }
    for index, desc in ipairs(english) do ITEM_CARDS[index].desc = desc end
end
for first = 1, #ITEM_CARDS, 2 do
    local entries = {}
    for i = first, math.min(first + 1, #ITEM_CARDS) do
        local item = ITEM_CARDS[i]
        item.atlas = "images/inventoryimages/" .. item.icon .. ".xml"
        item.tex = item.icon .. ".tex"
        table.insert(entries, item)
    end
    table.insert(PAGES, { title=L("物品图鉴"), cards=entries })
end

local MAGIC_CARDS = {
    { label=L("黑雷"), anim="black_thunder", desc=L("大贤者Ⅲ与电流耐性满级后，再承受一次雷击解锁。指定落点释放，消耗30魔素；记录后可给物品充能。") },
    { label=L("黑焱"), anim="black_flame", desc=L("大贤者Ⅲ、燃烧免疫与高温耐受满级后解锁。沿指定方向形成长条伤害路径，消耗35魔素，射程44.625。") },
    { label=L("水冰大魔枪"), anim="water_ice_spear", desc=L("大贤者Ⅲ、冰冻免疫、低温耐受和水分吸收满级后解锁。先伤害再积累寒冷值，消耗40魔素，射程44.625。") },
    { label=L("龙卷风"), icon="featherfan", desc=L("分别吞噬四季Boss后解锁。指定落点释放，消耗50魔素。") },
    { label=L("代理战斗"), icon="nightmarefuel", desc=L("大贤者Ⅳ解锁。仅在敌人仇恨利姆鲁时开启，自动走位攻击，每秒消耗25魔素，77%概率暴击和闪避。") },
    { label=L("魔王霸气"), bank="rimuru_demon_aura_art", build="rimuru_demon_aura_art", anim="idle", scale=.13, desc=L("吞噬裸鼹鼠蝙蝠、暗影生物或独眼巨鹿获得对应阶段。半径15的紫黑光环，每秒消耗10魔素；地面贴图可关闭，恐惧字样保留；最终阶段使低于1000最大生命的非Boss、非巨兽目标以20%移速逃跑，离开后持续3秒，恐惧艺术字持续显示。") },
    { label=L("区域吞噬"), icon="rimuru_stomach_space", atlas="images/inventoryimages/rimuru_stomach_space.xml", desc=L("捕食者Ⅳ开放的史莱姆专属技能。选点距离10、吞噬半径10；树木、矿石、植物、作物与地面物品转入胃袋，每次消耗50魔素。") },
    { label=L("思考加速"), icon="pocketwatch_recall", desc=L("大贤者Ⅴ开放。半径13内除利姆鲁外的所有生物移动和攻击节奏降低至约50%，每秒消耗20魔素；不改变世界季节或作物时间。") },
    { label=L("召回龙魔刀"), icon="rimuru_sword", atlas="images/inventoryimages/rimuru_sword.xml", desc=L("从魔法轮盘召回唯一龙魔刀，消耗15魔素；不会生成第二把。") },
    { label=L("召回大贤者锦囊"), icon="rimuru_sage_guide", atlas="images/inventoryimages/rimuru_sage_guide.xml", desc=L("从魔法轮盘召回属于自己的锦囊，消耗15魔素。") },
    { label=L("召回魔王之胃"), icon="rimuru_stomach_space", atlas="images/inventoryimages/rimuru_stomach_space.xml", desc=L("从魔法轮盘召回专属胃袋，消耗15魔素；胃袋内容随物品保存。") },
    { label=L("召回魔王寝宫"), icon="rimuru_portable_house", atlas="images/inventoryimages/rimuru_portable_house.xml", desc=L("制作过寝宫后可消耗15魔素召回收起的寝宫，或将无人的已放置寝宫收起；若物品遗失，则恢复唯一物品。") },
    { label=L("范围生物吞噬"), icon="rimuru_stomach_space", atlas="images/inventoryimages/rimuru_stomach_space.xml", desc=L("捕食者Ⅵ新增，与资源吞噬独立。选点10、半径10；逐个吞噬符合条件的生物并获得每只的恢复，基础消耗50魔素。") },
    { label=L("超速思考"), icon="pocketwatch_recall", desc=L("智慧之王替换思考加速的效果，半径13内其他生物移动与攻击节奏降低至10%；耗魔享受十分之一优惠。") },
    { label=L("神之怒"), bank="rimuru_megiddo_beam", build="rimuru_megiddo_beam", anim="beam_5", scale=.1, desc=L("白天半径20自动追踪敌人，每秒每目标两束，巨兽三束；每束伤害100+最大魔素/10，基础耗魔10。黄昏伤害减半且耗魔翻倍；洞穴和夜晚禁用。") },
    { label=L("虚数空间"), icon="rimuru_void_space", atlas="images/inventoryimages/rimuru_void_space.xml", desc=L("胃袋Ⅵ解锁。每名利姆鲁拥有个人房间，可建造与放置物品，室内每秒恢复3%最大理智；再次施法返回原位置。") },
    { label=L("传送"), icon="wortox_soul", desc=L("胃袋Ⅵ之后吞噬克劳斯解锁。在地图上右键同一分片已探索的安全地点，基础消耗200魔素；左键仍可拖动地图，虚数空间内不可施放。") },
    { label=L("龙魔刀属性"), icon="rimuru_sword", atlas="images/inventoryimages/rimuru_sword.xml", desc=L("镶嵌龙魔核后从魔法轮盘切换随机、火焰、寒冰或雷电剑气。近战概率触发与右键主动发射共用设置，切换免费且随刀保存。") },
}
if TUNING.RIMURU_LANGUAGE == "en" then
    local english = {
        "Unlock after Great Sage III, full Electrical Resistance, and another lightning strike. Cast at a point for 30 magicules. It can also recharge items.",
        "Unlock after Great Sage III, full Burn Immunity, and full Heat Resistance. A long directional attack costing 35 magicules with range 44.625.",
        "Unlock after Great Sage III and full Freeze Immunity, Cold Resistance, and Water Absorption. Deals damage before adding coldness. Costs 40 magicules; range 44.625.",
        "Devour each of the four seasonal bosses once. Cast at a point for 50 magicules.",
        "Great Sage IV. While nearby enemies are hostile to Rimuru, Great Sage automatically moves and attacks. Costs 25 magicules per second; 77% critical hit and dodge chances.",
        "Devour a Naked Mole Bat, shadow creature, or Deerclops to gain successive stages. Aura radius 15; costs 10 magicules per second. The final stage makes eligible creatures flee at 20% speed, lingering for 3 seconds after leaving.",
        "Predator IV slime spell. Choose a point within 10 units; devour resources and dropped items in radius 10 for 50 magicules. Crops and planted resources are included.",
        "Great Sage V. Other creatures in radius 13 move and attack at roughly half speed. Costs 20 magicules per second. Seasons and crop growth remain unchanged.",
        "Recall your one Dragon Demon Blade for 15 magicules. This cannot create a duplicate.",
        "Recall your Great Sage Guidebook for 15 magicules.",
        "Recall your Stomach Space item for 15 magicules. Its contents remain saved.",
        "After crafting the chamber, recall its packed item or pack an empty placed chamber. If lost, restore the unique item. Costs 15 magicules.",
        "Predator VI slime spell, separate from resource devouring. Select a point within 10 units, then devour every eligible creature in radius 10, gaining each creature's recovery. Base cost: 50 magicules.",
        "Raphael upgrades Thought Acceleration. Other creatures in radius 13 move and attack at 10% speed. The one-tenth magicule discount applies.",
        "By day, track enemies in radius 20: two beams per second per target, three against giants. Each deals 100 + max magicules / 10 and costs 10 before discounts. At dusk damage halves and cost doubles. Disabled at night and underground.",
        "Stomach VI. Each Rimuru gains a private room for building and storing items. Recover 3% max Sanity per second inside; cast again to return.",
        "After Stomach VI, devour Klaus. Choose an explored, safe location on the same surface or cave shard. Base cost: 200 magicules. Cannot cast from Imaginary Space.",
    }
    for index, desc in ipairs(english) do MAGIC_CARDS[index].desc = desc end
end
if TUNING.RIMURU_LANGUAGE ~= "en" then
    MAGIC_CARDS[#MAGIC_CARDS+1] = {label="命运掌控",icon="rimuru_void_space",atlas="images/inventoryimages/rimuru_void_space.xml",
        desc=string.format("告。成功吞噬%d只机缘兔子／兔王与%d只坎普斯即可解锁。魔法轮盘中可设置-1至1的幸运修正及原版淘气值，每次确认消耗1000魔素；装备加成继续叠加，淘气值仍会自然变化与招来坎普斯。",TUNING.RIMURU_DESTINY_LUCKY_THRESHOLD or 5,TUNING.RIMURU_DESTINY_KRAMPUS_THRESHOLD or 5)}
end
for first = 1, #MAGIC_CARDS, 2 do
    local entries = {}
    for i = first, math.min(first + 1, #MAGIC_CARDS) do
        local spell = MAGIC_CARDS[i]
        if spell.icon ~= nil then
            spell.atlas = spell.atlas or GetInventoryItemAtlas(spell.icon .. ".tex")
            spell.tex = spell.icon .. ".tex"
        end
        table.insert(entries, spell)
    end
    table.insert(PAGES, { title=L("魔法图鉴"), cards=entries })
end

table.insert(PAGES, 1, { title=L("目录"), menu=true })

local function FindPage(title)
    for index, page in ipairs(PAGES) do
        if page.title == title then return index end
    end
    return 1
end

local function SplitSpreadText(body)
    local paragraphs = {}
    for paragraph in string.gmatch(body .. "\n\n", "(.-)\n\n") do
        if paragraph ~= "" then table.insert(paragraphs, paragraph) end
    end
    if #paragraphs <= 1 then return body, "" end
    local total = 0
    for _, paragraph in ipairs(paragraphs) do total = total + #paragraph end
    local left, right, used = {}, {}, 0
    for _, paragraph in ipairs(paragraphs) do
        if used < total * .5 or #left == 0 then
            table.insert(left, paragraph)
            used = used + #paragraph
        else
            table.insert(right, paragraph)
        end
    end
    return table.concat(left, "\n\n"), table.concat(right, "\n\n")
end

local RimuruGuideBook = Class(Widget, function(self, owner)
    Widget._ctor(self, "RimuruGuideBook")
    self.owner = owner
    self.page = 1
    self:SetHAnchor(ANCHOR_MIDDLE)
    self:SetVAnchor(ANCHOR_MIDDLE)
    self:SetPosition(0, 0)
    require("widgets/rimuru_ui_layout").Install(self, 790 * PAGE_SCALE, 690 * PAGE_SCALE)

    self.bg = self:AddChild(Image("images/rimuru_ui/guide_panel.xml", "guide_panel.tex"))
    self.bg:ScaleToSize(790 * PAGE_SCALE, 690 * PAGE_SCALE)
    self.drag_surface = AddPageDragSurface(self, 790 * PAGE_SCALE, 690 * PAGE_SCALE)

    self.title = self:AddChild(Text(UIFONT, 24 * PAGE_SCALE, "", {.22, .30, .36, 1}))
    self.title:SetRegionSize(290 * PAGE_SCALE, 45 * PAGE_SCALE)
    self.title:SetPosition(-178 * PAGE_SCALE, 225 * PAGE_SCALE)
    self.qq_group = self:AddChild(Text(UIFONT, 22 * PAGE_SCALE,
        L("Bug 反馈与交流 QQ 群：1041839903"), {.22, .30, .36, 1}))
    self.qq_group:SetRegionSize(580 * PAGE_SCALE, 35 * PAGE_SCALE)
    self.qq_group:SetHAlign(ANCHOR_LEFT)
    self.qq_group:SetPosition(-75 * PAGE_SCALE, 173 * PAGE_SCALE)
    self.content = self:AddChild(Widget("GuidePage"))
    self.page_text = self:AddChild(Text(BODYTEXTFONT, 20 * FONT_SCALE, "", {.85, .76, .58, 1}))
    self.page_text:SetPosition(0, -292 * PAGE_SCALE)

    self.previous = self:AddChild(TextButton())
    self.previous:SetText(L("◀ 上一页"))
    self.previous:SetTextSize(30)
    self.previous:SetPosition(-245 * PAGE_SCALE, -290 * PAGE_SCALE)
    self.previous:SetOnClick(function() self.page = math.max(1, self.page - 1) self:Refresh() end)
    self.next = self:AddChild(TextButton())
    self.next:SetText(L("下一页 ▶"))
    self.next:SetTextSize(30)
    self.next:SetPosition(245 * PAGE_SCALE, -290 * PAGE_SCALE)
    self.next:SetOnClick(function() self.page = math.min(#PAGES, self.page + 1) self:Refresh() end)
    self.close = self:AddChild(TextButton())
    self.close:SetText(L("关闭"))
    self.close:SetTextSize(30)
    self.close:SetPosition(330 * PAGE_SCALE, 290 * PAGE_SCALE)
    self.close:SetOnClick(function() self:Hide() end)
    self.contents_button = self:AddChild(TextButton())
    self.contents_button:SetText(L("目录"))
    self.contents_button:SetTextSize(30)
    self.contents_button:SetPosition(0, -260 * PAGE_SCALE)
    self.contents_button:SetOnClick(function() self.page = 1 self:Refresh() end)
end)

function RimuruGuideBook:Refresh()
    self.content:KillAllChildren()
    local page = PAGES[self.page]
    self.title:SetString("《" .. page.title .. "》")
    if page.menu then self.qq_group:Show() else self.qq_group:Hide() end
    if page.menu then
        local sections = {
            { L("能力获取"), L("告。基础行动") },
            { L("生物拟态图鉴"), L("拟态图鉴") },
            { L("物品图鉴"), L("物品图鉴") },
            { L("魔法图鉴"), L("魔法图鉴") },
        }
        for index, entry in ipairs(sections) do
            local button = self.content:AddChild(TextButton())
            button:SetText(entry[1])
            button:SetTextSize(29 * PAGE_SCALE)
            button:SetPosition((index % 2 == 1 and -180 or 180) * PAGE_SCALE,
                (100 - math.floor((index - 1) / 2) * 145) * PAGE_SCALE)
            button:SetOnClick(function() self.page = FindPage(entry[2]) self:Refresh() end)
        end
    elseif page.body ~= nil then
        local left_text, right_text = SplitSpreadText(page.body)
        for _, column in ipairs({ { -178 * PAGE_SCALE, left_text }, { 178 * PAGE_SCALE, right_text } }) do
            local body = self.content:AddChild(Text(BODYTEXTFONT, 19 * PAGE_SCALE * BODY_FONT_SCALE,
                WrapGuideText(column[2], math.floor(26 / BODY_FONT_SCALE)), {.28, .20, .12, 1}))
            body:SetRegionSize(285 * PAGE_SCALE, 440 * PAGE_SCALE)
            body:SetHAlign(ANCHOR_LEFT)
            body:SetVAlign(ANCHOR_TOP)
            body:EnableWordWrap(true)
            body:SetPosition(column[1], -5 * PAGE_SCALE)
        end
    elseif page.cards ~= nil then
        local xs = { -180 * PAGE_SCALE, 180 * PAGE_SCALE }
        for index, entry in ipairs(page.cards) do
            local x = xs[index]
            if entry.anim ~= nil then
                local picture = self.content:AddChild(UIAnim())
                local state = picture:GetAnimState()
                state:SetBank(entry.bank or "rimuru_magic_vfx")
                state:SetBuild(entry.build or "rimuru_magic_vfx")
                state:PlayAnimation(entry.anim, true)
                picture:SetScale((entry.scale or .45) * PAGE_SCALE)
                picture:SetPosition(x, 90 * PAGE_SCALE)
            else
                local picture = self.content:AddChild(Image(entry.atlas, entry.tex))
                picture:SetSize(95 * PAGE_SCALE, 95 * PAGE_SCALE)
                picture:SetPosition(x, 90 * PAGE_SCALE)
            end
            local name = self.content:AddChild(Text(UIFONT, 25 * PAGE_SCALE,
                entry.label, {.16, .28, .38, 1}))
            name:SetPosition(x, 5 * PAGE_SCALE)
            local english = TUNING.RIMURU_LANGUAGE == "en"
            local desc = self.content:AddChild(Text(BODYTEXTFONT,
                (english and 16 or 18) * PAGE_SCALE * BODY_FONT_SCALE,
                WrapGuideText(L("告。") .. entry.desc,
                    math.floor((english and 30 or 25) / BODY_FONT_SCALE)), {.28, .20, .12, 1}))
            desc:SetRegionSize(275 * PAGE_SCALE, (english and 260 or 220) * PAGE_SCALE)
            desc:SetHAlign(ANCHOR_MIDDLE)
            desc:SetVAlign(ANCHOR_TOP)
            desc:EnableWordWrap(true)
            desc:SetPosition(x, -115 * PAGE_SCALE)
        end
    else
        local xs = { -180 * PAGE_SCALE, 180 * PAGE_SCALE }
        for index, entry in ipairs(page.entries) do
            local x = xs[index]
            local anim = self.content:AddChild(UIAnim())
            local state = anim:GetAnimState()
            state:SetBank(entry.bank)
            state:SetBuild(entry.build)
            state:PlayAnimation(entry.anim, true)
            anim:SetScale((entry.scale or 1) * .72 * PAGE_SCALE)
            anim:SetPosition(x, 75 * PAGE_SCALE)
            local name = self.content:AddChild(Text(UIFONT, 28 * FONT_SCALE, entry.label, {.16, .28, .38, 1}))
            name:SetPosition(x, -10 * PAGE_SCALE)
            local english = TUNING.RIMURU_LANGUAGE == "en"
            local desc = self.content:AddChild(Text(BODYTEXTFONT,
                (english and 16 or 18) * PAGE_SCALE * BODY_FONT_SCALE,
                WrapGuideText(L("告。") .. entry.desc,
                    math.floor((english and 30 or 25) / BODY_FONT_SCALE)), {.28, .20, .12, 1}))
            desc:SetRegionSize(275 * PAGE_SCALE, (english and 240 or 200) * PAGE_SCALE)
            desc:SetHAlign(ANCHOR_MIDDLE)
            desc:SetVAlign(ANCHOR_TOP)
            desc:EnableWordWrap(true)
            desc:SetPosition(x, -115 * PAGE_SCALE)
        end
        if page.footer ~= nil then
            local footer = self.content:AddChild(Text(BODYTEXTFONT, 21 * FONT_SCALE, page.footer, {.75, .85, .95, 1}))
            footer:SetRegionSize(680 * PAGE_SCALE, 70 * PAGE_SCALE)
            footer:EnableWordWrap(true)
            footer:SetPosition(0, -225 * PAGE_SCALE)
        end
    end
    self.page_text:SetString(string.format(L("第 %d / %d 页"), self.page, #PAGES))
    if self.page == 1 then self.previous:Disable() else self.previous:Enable() end
    if self.page == #PAGES then self.next:Disable() else self.next:Enable() end
end

function RimuruGuideBook:Open()
    self:Refresh()
    self:Show()
end

function RimuruGuideBook:Toggle()
    if self.shown then self:Hide() else self:Open() end
end

return RimuruGuideBook
