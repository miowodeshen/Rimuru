local L = require "rimuru_locale"
local Commands = require "rimuru_oath_command_integration"
local M = { PAGE_SIZE = 5 }
local FILTERS = {all=true,idle=true,stay=true,production=true,lumber=true,
    mining=true,gathering=true,apiary=true,hunting=true}
local function Integer(n)
    return type(n)=="number" and n==n and n>0 and n<1000000000 and n==math.floor(n)
end
local function Number(n)
    return type(n)=="number" and n==n and n~=math.huge and n~=-math.huge and n or nil
end
local function Owner(player)
    return Commands.CanActor(player) and player.components.rimuru_oathbook~=nil
end
local function Entry(book,id)
    for _,entry in ipairs(book.roster) do if entry.id==id then return entry end end
end
local function Idle(row)
    return row.status=="following" or row.status=="stored" or row.status=="healing"
end

function M.Snapshot(player,page,filter,site_id,search)
    if not Owner(player) or not Integer(page) or not FILTERS[filter]
        or type(site_id)~="string" or #site_id>128
        or type(search)~="string" or #search>240 then return nil end
    local Sites=require "rimuru_site_management"
    local book=player.components.rimuru_oathbook
    local sites=Sites.List(player)
    local counts={all=0,idle=0,stay=0,production=0}
    local matches={}
    local needle=string.lower(search)
    for _,source in ipairs(book:GetRoster("all")) do
        if Integer(source.id) then
            local raw=Entry(book,source.id)
            local row={id=source.id,name=source.name or "?",prefab=source.prefab or "pigman",
                color=source.color,status=source.status,active=source.active==true,
                health=Number(source.health),maxhealth=Number(source.maxhealth),
                healing=source.healing==true,site_id=raw~=nil and raw.site_id or nil,
                sitekind=source.sitekind,site_name=nil}
            if row.site_id~=nil then
                row.status="production"
                local info=raw~=nil and Sites.MemberInfo(player,raw) or nil
                -- Assigned creatures are saved by their site; oath snapshots are stale.
                row.health=nil;row.maxhealth=nil
                if info~=nil then
                    row.health=Number(info.health);row.maxhealth=Number(info.maxhealth)
                    row.healing=info.healing==true
                    row.site_name=info.site_name;row.sitekind=info.sitekind or row.sitekind
                end
                if row.site_name==nil then
                    for _,s in ipairs(sites) do
                        if s.id==row.site_id then row.site_name=s.name;row.sitekind=s.kind;break end
                    end
                end
                row.site_name=row.site_name or L("其他分片的生产场")
            end
            counts.all=counts.all+1
            if Idle(row) then counts.idle=counts.idle+1 end
            if row.status=="stay" then counts.stay=counts.stay+1 end
            if row.status=="production" then counts.production=counts.production+1 end
            local included=filter=="all" or filter=="idle" and Idle(row)
                or filter==row.status or row.status=="production" and filter==row.sitekind
            local haystack=string.lower(row.name.." "..row.prefab.." "..(row.site_name or "")
                .." "..(STRINGS~=nil and STRINGS.NAMES~=nil and STRINGS.NAMES[string.upper(row.prefab)] or ""))
            if included and (site_id=="" or row.site_id==site_id)
                and (needle=="" or string.find(haystack,needle,1,true)~=nil) then
                matches[#matches+1]=row
            end
        end
    end
    page=math.min(page,math.max(1,math.ceil(#matches/M.PAGE_SIZE)))
    local entries={}
    for i=(page-1)*M.PAGE_SIZE+1,math.min(page*M.PAGE_SIZE,#matches) do entries[#entries+1]=matches[i] end
    local ability=player.components.rimuru_abilitybook
    return {entries=entries,sites=sites,page=page,total=#matches,counts=counts,
        teleport_unlocked=ability~=nil and ability.magic_unlocks~=nil and ability.magic_unlocks.rimuru_teleport==true,
        teleport_cost=ability~=nil and Number(ability:GetMagicCost(200)) or 200}
end

function M.Action(player,action,id)
    if not Owner(player) or not Integer(id) or type(action)~="string" then
        return false,L("《告。当前无法管理魔物。》")
    end
    local book=player.components.rimuru_oathbook
    local entry=Entry(book,id)
    if entry==nil then return false,L("《告。该誓约记录已经不存在。》") end
    if entry.site_id~=nil then
        return false,L("《告。该成员正在生产场工作，请先到场地木牌解除工作。》")
    end
    if action=="summon" then return book:Summon(id)
    elseif action=="recall" then return book:Recall(id)
    elseif action=="openbag" then
        local creature=book.active[id]
        if Commands.Resolve(player,creature)==nil or player:GetDistanceSqToInst(creature)>16 then
            return false,L("《告。请先靠近这位成员，再查看背包。》")
        end
        local bag=creature._rimuru_oath_satchel
        local container=bag~=nil and bag:IsValid() and bag.components.container or nil
        if container==nil then return false,L("《告。该成员的背包暂不可用。》") end
        if container:IsOpenedBy(player) then container:Close(player) else container:Open(player) end
        return true
    end
    return false,L("《告。请在成员身旁右键下达指令。》")
end

function M.Install(env)
    local function Reply(player,success,message,token)
        if player~=nil and player:IsValid() and player.userid~=nil then
            env.SendModRPCToClient(env.CLIENT_MOD_RPC.rimuru_playtest.management_result,
                player.userid,success==true,message or (success and L("《告。已完成。》") or L("《告。当前无法执行。》")),token)
        end
    end
    env.AddClientModRPCHandler("rimuru_playtest","management_data",function(token,payload)
        local player=env.ThePlayer
        local screen=player~=nil and player._rimuru_oath_management_screen or nil
        if screen~=nil then screen:ReceiveData(token,payload) end
    end)
    env.AddClientModRPCHandler("rimuru_playtest","management_result",function(success,message,token)
        local player=env.ThePlayer
        local screen=player~=nil and player._rimuru_oath_management_screen or nil
        if screen~=nil then screen:ActionResult(success,message,token)
        elseif not success and player~=nil and player.components.talker~=nil then
            player.components.talker:Say(message)
        end
    end)
    env.AddModRPCHandler("rimuru_playtest","management_query",function(player,token,page,filter,site_id,search)
        if not Owner(player) or player.userid==nil or not Integer(token) or not Integer(page)
            or not FILTERS[filter] or type(site_id)~="string" or #site_id>128
            or type(search)~="string" or #search>240 then return end
        -- Coalesce type-ahead requests without leaving the newest request unanswered.
        if player._rimuru_management_query~=nil then player._rimuru_management_query:Cancel() end
        player._rimuru_management_query=player:DoTaskInTime(.1,function()
            player._rimuru_management_query=nil
            local data=M.Snapshot(player,page,filter,site_id,search)
            if data~=nil then
                env.SendModRPCToClient(env.CLIENT_MOD_RPC.rimuru_playtest.management_data,
                    player.userid,token,env.json.encode(data))
            end
        end)
    end)
    env.AddModRPCHandler("rimuru_playtest","management_action",function(player,action,id,token)
        if not Owner(player) or not Integer(token) then return end
        local now=env.GetTime()
        if player._rimuru_management_action_time~=nil and now-player._rimuru_management_action_time<.2 then
            Reply(player,false,L("《告。请稍候再下达指令。》"),token);return
        end
        player._rimuru_management_action_time=now
        local success,reason=M.Action(player,action,id)
        Reply(player,success,reason,token)
    end)
    env.AddModRPCHandler("rimuru_playtest","management_teleport",function(player,site_id,token)
        if not Owner(player) or not Integer(token) or type(site_id)~="string" or #site_id>128 then return end
        local now=env.GetTime()
        if player._rimuru_site_teleport_time~=nil and now-player._rimuru_site_teleport_time<1 then
            Reply(player,false,L("《告。请稍候再使用传送。》"),token);return
        end
        player._rimuru_site_teleport_time=now
        local success,reason=require("rimuru_site_management").Teleport(player,site_id)
        Reply(player,success,reason,token)
    end)
end
return M
