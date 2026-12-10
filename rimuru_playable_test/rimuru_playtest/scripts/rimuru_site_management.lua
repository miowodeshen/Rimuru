-- Site identities remain fixed; names are presentation data, never lookup keys.
local L=require "rimuru_locale"
local Definitions=require "rimuru_production_defs"
local M={}
local function Alive(owner)
    return owner~=nil and owner:IsValid() and owner.prefab=="rimuru_playtest"
        and not owner:HasTag("playerghost")
        and (owner.components.health==nil or not owner.components.health:IsDead())
end
local function Shard(site)
    return site.site_shard or tostring(site.site_id or ""):match("^([^:]+):")
        or tostring(TheShard:GetShardId())
end
function M.Name(site)
    return site.display_name or L(Definitions.Get(site.production_kind).title).."·"..tostring(site.site_id or "?")
end
function M.GetSite(owner,id)
    if owner==nil or owner.userid==nil then return nil end
    local registry=TheWorld.components.rimuru_production_registry
    local site=type(id)=="string" and registry~=nil and registry.sites[id] or nil
    return site~=nil and site.inst:IsValid() and site:IsOwner(owner) and site or nil
end
function M.List(owner)
    local result={}
    local registry=TheWorld.components.rimuru_production_registry
    for id,site in pairs(registry~=nil and registry.sites or {}) do
        if M.GetSite(owner,id)~=nil then
            result[#result+1]={id=id,name=M.Name(site),kind=site.production_kind or "lumber",
                count=site:MemberCount(),shard=Shard(site)}
        end
    end
    table.sort(result,function(a,b) return a.kind==b.kind and a.id<b.id or a.kind<b.kind end)
    return result
end
function M.MemberInfo(owner,entry)
    local site=entry~=nil and M.GetSite(owner,entry.site_id) or nil
    local member=site~=nil and site.members[entry.id] or nil
    if member==nil then return nil end
    site:AdvanceHealing()
    local creature=site.live[entry.id]
    local health=creature~=nil and creature:IsValid() and creature.components.health or nil
    local saved=member.record~=nil and member.record.data~=nil and member.record.data.health or nil
    return {health=health~=nil and health.currenthealth or member.health or saved~=nil and saved.health or 0,
        maxhealth=health~=nil and health.maxhealth or member.maxhealth or saved~=nil and saved.maxhealth or 0,
        healing=member.recovering==true,site_name=M.Name(site),sitekind=site.production_kind or "lumber",
        site_id=site.site_id,site_shard=Shard(site)}
end
local function Whitespace(cp)
    return cp==32 or cp==160 or cp==5760 or cp>=8192 and cp<=8202 or cp==8239 or cp==8287 or cp==12288
end
-- Decode strictly: byte counts would reject 20 Chinese characters or accept
-- malformed UTF-8. The same validation also applies to untrusted RPC inputs.
function M.CleanName(name)
    if type(name)~="string" or #name>512 then return nil end
    local chars,i={},1
    while i<=#name do
        local b=name:byte(i)
        local n=b<128 and 1 or b>=194 and b<=223 and 2 or b>=224 and b<=239 and 3 or b>=240 and b<=244 and 4 or nil
        if n==nil or i+n-1>#name then return nil end
        local cp=n==1 and b or b%(2^(7-n))
        for j=1,n-1 do
            local c=name:byte(i+j)
            if c<128 or c>191 then return nil end
            cp=cp*64+c-128
        end
        if n==2 and cp<128 or n==3 and cp<2048 or n==4 and cp<65536
            or cp>1114111 or cp>=55296 and cp<=57343 or cp<32 or cp>=127 and cp<=159
            or cp>=8203 and cp<=8207 or cp>=8232 and cp<=8238 or cp>=8288 and cp<=8303 or cp==65279 then return nil end
        chars[#chars+1]={value=name:sub(i,i+n-1),space=Whitespace(cp)}
        i=i+n
    end
    local first,last=1,#chars
    while first<=last and chars[first].space do first=first+1 end
    while last>=first and chars[last].space do last=last-1 end
    if last-first+1>20 then return nil end
    local result={}
    for j=first,last do result[#result+1]=chars[j].value end
    return table.concat(result)
end
function M.Rename(owner,id,name)
    local site=M.GetSite(owner,id)
    if not Alive(owner) or site==nil or owner:GetDistanceSqToInst(site.inst)>36 then
        return false,L("《告。请以活人状态靠近自己的场地木牌。》")
    end
    local cleaned=M.CleanName(name)
    if cleaned==nil then return false,L("《告。场地名称最多20个字符，请勿使用控制字符。》") end
    site.display_name=cleaned~="" and cleaned or nil
    if site.Sync~=nil then site:Sync() end
    return true,L("《告。场地名称已更新。》")
end
local function Finite(n) return type(n)=="number" and n==n and math.abs(n)<100000 end
local function Safe(owner,x,z)
    return Finite(x) and Finite(z) and TheWorld.Map:IsPassableAtPoint(x,0,z)
        and not TheWorld.Map:IsGroundTargetBlocked(Vector3(x,0,z)) and owner:CanSeePointOnMiniMap(x,0,z)
end
local function Landing(owner,x,z,used)
    if not Finite(x) or not Finite(z) then return nil end
    for _,radius in ipairs({3,4,5}) do
        for n=0,15 do
            local angle=n*math.pi/8
            local px,pz=x+math.cos(angle)*radius,z+math.sin(angle)*radius
            local clear=true
            for _,point in ipairs(used or {}) do
                if (px-point[1])^2+(pz-point[2])^2<2.25 then clear=false;break end
            end
            if clear and Safe(owner,px,pz) then return px,pz end
        end
    end
end
function M.Teleport(owner,id)
    local site=M.GetSite(owner,id)
    if not Alive(owner) or site==nil then return false,L("《告。场地已失效，或不属于你。》") end
    if Shard(site)~=tostring(TheShard:GetShardId()) then return false,L("《告。暂时只能传送至当前世界的场地。》") end
    local rider=owner.components.rider
    if rider~=nil and rider:IsRiding() then return false,L("《告。请先下坐骑，再传送至场地。》") end
    local book=owner.components.rimuru_abilitybook
    if book==nil then return false,L("《告。尚未解析传送。》") end
    local x,_,z=site.inst.Transform:GetWorldPosition()
    local px,pz=Landing(owner,x,z)
    if px==nil then return false,L("《告。场地附近没有已探索的安全落点。》") end
    -- Recheck the authoritative ID immediately before invoking the only charge path.
    if M.GetSite(owner,id)~=site or not Alive(owner) or not Safe(owner,px,pz) then
        return false,L("《告。场地或落点已失效，请重试。》")
    end
    local ok,reason=book:TeleportToExplored(px,pz)
    if not ok then return false,reason end
    local oath=owner.components.rimuru_oathbook
    local used={{px,pz}}
    for _,entry in ipairs(oath~=nil and oath.roster or {}) do
        local creature=oath.active[entry.id]
        if entry.site_id==nil and entry.command=="follow" and creature~=nil and creature:IsValid()
            and creature._rimuru_oath_owner==owner and creature._rimuru_oath_id==entry.id
            and creature._rimuru_oath_site==nil
            and (creature.components.health==nil or not creature.components.health:IsDead()) then
            local fx,fz=Landing(owner,x,z,used)
            if fx~=nil then
                if creature.Physics~=nil then creature.Physics:Teleport(fx,0,fz)
                else creature.Transform:SetPosition(fx,0,fz) end
                used[#used+1]={fx,fz}
            end
        end
    end
    return true,L("《告。传送完成。》")
end
function M.Install(env)
    env.AddModRPCHandler("rimuru_playtest","site_rename",function(owner,id,name)
        if owner==nil or type(owner.userid)~="string" or owner.userid=="" then return end
        local ok,reason=M.Rename(owner,id,name)
        local site=M.GetSite(owner,id)
        local data=ok and site~=nil and require("rimuru_production_panel_data").Build(owner,site) or nil
        env.SendModRPCToClient(env.CLIENT_MOD_RPC.rimuru_playtest.lumber_name_result,owner.userid,
            id,ok,reason,data~=nil and require("json").encode(data) or "")
    end)
    env.AddClientModRPCHandler("rimuru_playtest","lumber_name_result",function(id,ok,reason,payload)
        local panel=TheFrontEnd:GetActiveScreen()
        if panel~=nil and panel.name=="RimuruLumberPanel" and panel.site_id==id then
            if ok and payload~="" then panel:UpdateData(require("json").decode(payload)) end
            if panel.NameResult~=nil then panel:NameResult(ok,reason) end
        end
    end)
end
return M
