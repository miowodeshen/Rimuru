-- Scene speech is cosmetic: no target selection, movement or stategraph changes.
local M = {}
M.LINES = {
    protect = {"保卫利姆鲁大人！", "不许伤害利姆鲁大人！", "利姆鲁大人，请退到我身后！", "有敌人！保护利姆鲁大人！"},
    selfdefense = {"想伤我？先问问我的拳头！", "我可不会任你欺负！", "为了利姆鲁大人，我不会倒下！", "来吧！我守得住这里！"},
    welcome = {"欢迎回来，利姆鲁大人！", "利姆鲁大人，您回来了！这里一切安好。", "又见到您了，利姆鲁大人！", "利姆鲁大人，我们一直在等您。"},
    summon = {"利姆鲁大人，我来了！", "听候您的吩咐，利姆鲁大人！", "您的呼唤，我听见了！", "能为您效力，是我的荣幸！"},
    follow = {"我会紧跟您的，利姆鲁大人！", "前路交给我来守护！", "利姆鲁大人要去哪？我陪您！", "明白！寸步不离！"},
    stay = {"这里交给我，利姆鲁大人！", "我会守住这个地方！", "遵命！有敌人靠近，我会迎击！", "利姆鲁大人放心，这里有我！"},
    work = {"遵命，利姆鲁大人！这就开工！", "多备些物资，大家都能过得更好！", "我会把这份工作做好！", "利姆鲁大人，您就等着收获吧！"},
    full = {"利姆鲁大人，我已经装不下了！", "物资太多了，请帮我腾些地方吧！", "背包满了，我先在这里等候。", "利姆鲁大人，收好这些，我们再接着干！"},
    heal = {"利姆鲁大人，我先回去养伤……", "等伤好了，我还会回来的！", "我还能为您效力，只是得先歇一歇。", "利姆鲁大人，请您保重！"},
}
for _, line in ipairs({"为利姆鲁大人挡住他们！","利姆鲁大人的安全，由我守护！","敌人休想碰到利姆鲁大人！","利姆鲁大人，我来掩护您！","守护利姆鲁大人，是我的誓约！","利姆鲁大人，交给我们！","利姆鲁大人，有我在！","谁敢伤害利姆鲁大人！"}) do M.LINES.protect[#M.LINES.protect+1] = line end
for _, line in ipairs({"利姆鲁大人的部下，绝不退缩！","为了利姆鲁大人，我还能战斗！","利姆鲁大人，我会击退这家伙！","别小看利姆鲁大人的同伴！","利姆鲁大人，我不会给您丢脸！","这点伤挡不住我，利姆鲁大人！","利姆鲁大人，见识我的决心吧！","我还能守住阵地，利姆鲁大人！"}) do M.LINES.selfdefense[#M.LINES.selfdefense+1] = line end
for _, line in ipairs({"利姆鲁大人，您终于回来了！","利姆鲁大人，旅途辛苦了！","欢迎归来，利姆鲁大人！我一直在等您。","利姆鲁大人，见到您真安心！","利姆鲁大人，今天也请多关照！","利姆鲁大人，我已准备好继续效力！","利姆鲁大人，一切都已准备妥当！","利姆鲁大人，需要我做什么？"}) do M.LINES.welcome[#M.LINES.welcome+1] = line end
for _, line in ipairs({"应您的召唤而来，利姆鲁大人！","利姆鲁大人，请下令吧！","利姆鲁大人，您的部下到齐了！","利姆鲁大人，我随时可以出发！","利姆鲁大人，很高兴再次为您效力！","利姆鲁大人，我已整装待命！","利姆鲁大人，今天我也会尽力！","利姆鲁大人，您的声音就是我的方向！"}) do M.LINES.summon[#M.LINES.summon+1] = line end
for _, line in ipairs({"利姆鲁大人，我始终跟随您！","利姆鲁大人，您的身后有我！","利姆鲁大人，我们一起出发吧！","利姆鲁大人，我不会掉队！","利姆鲁大人，路上的危险交给我！","利姆鲁大人，您走到哪里，我就跟到哪里！","利姆鲁大人，请放心前行！","利姆鲁大人，我一直在您身旁！","利姆鲁大人，随时听候您的命令！","利姆鲁大人，我跟得上，请放心！"}) do M.LINES.follow[#M.LINES.follow+1] = line end
for _, line in ipairs({"遵命，利姆鲁大人！我会坚守这里。","利姆鲁大人，这片地方由我看守！","利姆鲁大人，敌人不会轻易越过这里！","利姆鲁大人，放心去吧，我会等您回来！","利姆鲁大人，岗哨一切正常！","利姆鲁大人，我不会擅离岗位！","利姆鲁大人，这里很安全！","利姆鲁大人，有情况我会立即迎击！"}) do M.LINES.stay[#M.LINES.stay+1] = line end
for _, line in ipairs({"利姆鲁大人，这块矿石交给我！","利姆鲁大人，我来帮您开采！","利姆鲁大人，我会把这棵树砍完！","利姆鲁大人，多一个人就多一份力！","利姆鲁大人，我会将物资收好！","利姆鲁大人，建设家园也需要我的力量！","利姆鲁大人，我会认真干活！","利姆鲁大人，马上就有收获了！"}) do M.LINES.work[#M.LINES.work+1] = line end
for _, line in ipairs({"利姆鲁大人，背包装满了！","利姆鲁大人，请帮我收一下这些物资！","利姆鲁大人，我先停工，等腾出空间！","利姆鲁大人，今天收获真不少！","利姆鲁大人，这些物资可不能浪费！","利姆鲁大人，我的背包需要整理一下！","利姆鲁大人，请查看我的背包！","利姆鲁大人，收好物资后我再继续！"}) do M.LINES.full[#M.LINES.full+1] = line end
for _, line in ipairs({"利姆鲁大人，我需要休养片刻……","利姆鲁大人，等我恢复就回来！","利姆鲁大人，请允许我暂时退下。","利姆鲁大人，我会尽快恢复！","利姆鲁大人，之后还请让我继续效力！","利姆鲁大人，您一定要平安！","利姆鲁大人，我只是暂时歇息！","利姆鲁大人，伤好了我就来帮忙！"}) do M.LINES.heal[#M.LINES.heal+1] = line end
M.LINES.attack = {"为利姆鲁大人冲锋！","干掉利姆鲁大人的敌人！","利姆鲁大人，我来助战！","利姆鲁大人的敌人，就是我的敌人！","遵从利姆鲁大人的意志，进攻！","为了利姆鲁大人，战斗！","利姆鲁大人，请看我的力量！","利姆鲁大人，我跟您一起战斗！","利姆鲁大人，我不会让您独自迎敌！","向前！为利姆鲁大人开路！","利姆鲁大人，胜利会属于我们！","利姆鲁大人，我来击退这个敌人！"}
for _, pool in pairs(M.LINES) do
    for index, line in ipairs(pool) do
        if not string.find(line, "利姆鲁大人", 1, true) then
            pool[index] = "利姆鲁大人，" .. line
        end
    end
end
local HUMAN = {pigman=true,pigguard=true,bunnyman=true,merm=true,mermguard=true}
local HOUND = {hound=true,firehound=true,icehound=true}
local DOG_ATTACK = {"呜——汪！", "汪！汪！［挡在利姆鲁身前］"}
local DOG_WELCOME = {"汪呜！［摇着尾巴靠近］", "汪！［亲昵地蹭了蹭］"}
local COW_ATTACK = {"哞！［愤怒地跺脚］", "哞——！［护在主人身旁］"}
local COW_WELCOME = {"哞——［低下头靠近］", "哞！［轻轻蹭了蹭］"}
local DOG_ORDER = {"汪！", "汪呜！"}
local DOG_HEAL = {"呜……［退后休息］", "汪呜……"}
local COW_ORDER = {"哞！", "哞——"}
local COW_HEAL = {"哞……［低头歇息］", "哞……"}
local owners = setmetatable({}, {__mode="k"})
local function Eligible(inst, owner)
    return TheWorld ~= nil and TheWorld.ismastersim == true
        and inst ~= nil and inst:IsValid() and owner ~= nil and owner:IsValid()
        and inst._rimuru_oath_owner == owner and inst._rimuru_oath_id ~= nil
        and inst.components.named ~= nil and inst.components.named.name ~= nil
        and inst.components.health ~= nil and not inst.components.health:IsDead()
        and not owner:HasTag("playerghost") and not inst:HasTag("INLIMBO")
end
local function Audible(inst, owner)
    return not (inst.IsAsleep ~= nil and inst:IsAsleep())
        and inst:IsNear(owner, 30)
end
local function Group(owner)
    local group = owners[owner]
    if group == nil then group=setmetatable({}, {__mode="v"});owners[owner]=group end
    return group
end
local function Day()
    local state = TheWorld.state or {}
    return (state.cycles or 0) + (state.time or 0)
end
local function Pool(inst, event)
    if HUMAN[inst.prefab] then return M.LINES[event] end
    if HOUND[inst.prefab] then
        return (event == "protect" or event == "selfdefense" or event == "attack") and DOG_ATTACK
            or (event == "welcome" or event == "summon") and DOG_WELCOME
            or event == "heal" and DOG_HEAL
            or M.LINES[event] ~= nil and DOG_ORDER or nil
    end
    if inst.prefab == "beefalo" then
        return (event == "protect" or event == "selfdefense" or event == "attack") and COW_ATTACK
            or (event == "welcome" or event == "summon") and COW_WELCOME
            or event == "heal" and COW_HEAL
            or M.LINES[event] ~= nil and COW_ORDER or nil
    end
end
function M.Emit(inst, owner, event)
    if not Eligible(inst,owner) or not Audible(inst,owner) then return false end
    local pool=Pool(inst,event)
    if type(pool) ~= "table" then return false end
    local now=GetTime()
    local state=inst._rimuru_oath_dialogue or {events={}}
    inst._rimuru_oath_dialogue=state
    local group=Group(owner)
    local urgent=event=="protect" or event=="selfdefense" or event=="attack" or event=="heal"
    local key=(event=="protect" or event=="selfdefense" or event=="attack") and "combat" or event
    if state.events[key] ~= nil and now-state.events[key]<30 then return false end
    if not urgent and state.last ~= nil and now-state.last<10 then return false end
    -- An urgent member may interrupt its own ordinary speech, never another member.
    if group.last ~= nil and now-group.last<3
        and not (urgent and group.speaker==inst and (not group.urgent or event=="heal")) then return false end
    if event=="welcome" then
        local day=Day()
        if inst._rimuru_oath_welcome_day ~= nil and day-inst._rimuru_oath_welcome_day<1 then return false end
        if group.welcome_day ~= nil and day-group.welcome_day<1 and (group.welcome_count or 0)>=2 then return false end
    end
    if inst.components.talker==nil and inst.AddComponent ~= nil then inst:AddComponent("talker") end
    if inst.components.talker==nil then return false end
    local choices={}
    for _,line in ipairs(pool) do if line~=state.previous then choices[#choices+1]=line end end
    local line=choices[math.random(#choices)]
    local talker = inst.components.talker
    local say = talker._rimuru_oath_original_say or talker.Say
    say(talker, line)
    state.previous=line;state.last=now;state.events[key]=now
    group.last=now;group.speaker=inst;group.urgent=urgent
    if event=="welcome" then
        local day=Day()
        if group.welcome_day==nil or day-group.welcome_day>=1 then group.welcome_day=day;group.welcome_count=0 end
        group.welcome_count=(group.welcome_count or 0)+1
        inst._rimuru_oath_welcome_day=day
    end
    return true
end
-- Native Talker cancels speech when the creature is removed. Report a
-- completed retreat through the living owner's talker without delaying recall.
function M.ReportHealing(inst, owner, name)
    if TheWorld == nil or TheWorld.ismastersim ~= true or inst == nil
        or inst:IsValid() or owner == nil or not owner:IsValid()
        or inst._rimuru_oath_owner ~= owner or inst._rimuru_oath_id == nil
        or owner:HasTag("playerghost") or owner.components.health == nil
        or owner.components.health:IsDead() then return false end
    local talker = owner.components.talker
    if talker == nil or talker.IsTalking ~= nil and talker:IsTalking() then return false end
    if type(name) ~= "string" or name == "" then return false end
    local group, now = Group(owner), GetTime()
    if group.last ~= nil and now - group.last < 3 and group.speaker ~= inst then return false end
    if group.heal_report ~= nil and now - group.heal_report < 30 then return false end
    local L = require "rimuru_locale"
    talker:Say(L("《告。") .. name .. L("已返回虚数空间休养。》"))
    group.heal_report = now
    group.last = now; group.speaker = owner; group.urgent = true
    return true
end

function M.Bind(inst,owner)
    if not Eligible(inst,owner) then return false end
    local talker = inst.components.talker
    if talker ~= nil and talker._rimuru_oath_original_say == nil then
        talker._rimuru_oath_original_say = talker.Say
        talker.Say = function(component, script, ...)
            if inst._rimuru_oath_id ~= nil and inst.components.named ~= nil then
                local current_owner = inst._rimuru_oath_owner
                local bound = inst.components.rimuru_oathbound
                local order = bound ~= nil and bound.order or "follow"
                local target = inst.components.combat ~= nil and inst.components.combat.target or nil
                local event = target ~= nil and "attack" or order == "follow" and "follow"
                    or order == "stay" and "stay" or "work"
                return M.Emit(inst, current_owner, event)
            end
            return component._rimuru_oath_original_say(component, script, ...)
        end
    end
    if inst._rimuru_oath_greeting_owner~=owner then
        inst._rimuru_oath_greeting_owner=owner
        inst._rimuru_oath_absent_since=nil
        inst._rimuru_oath_welcome_pending=nil
    end
    return true
end
function M.UpdateGreeting(inst,owner)
    if not M.Bind(inst,owner) then return end
    if not Audible(inst,owner) or not inst:IsNear(owner,16) then
        inst._rimuru_oath_absent_since=inst._rimuru_oath_absent_since or GetTime()
        inst._rimuru_oath_welcome_pending=nil
        return
    end
    local absent=inst._rimuru_oath_absent_since
    inst._rimuru_oath_absent_since=nil
    if absent~=nil and GetTime()-absent>=30 then inst._rimuru_oath_welcome_pending=GetTime()+10 end
    if inst._rimuru_oath_welcome_pending~=nil then
        if GetTime()>inst._rimuru_oath_welcome_pending or M.Emit(inst,owner,"welcome") then
            inst._rimuru_oath_welcome_pending=nil
        end
    end
    local bound = inst.components.rimuru_oathbound
    local speech = inst._rimuru_oath_dialogue
    if bound ~= nil and bound.order == "follow" and inst:IsNear(owner, 16)
        and (speech == nil or speech.last == nil or GetTime()-speech.last >= 45) then
        M.Emit(inst, owner, "follow")
    end
end
return M
