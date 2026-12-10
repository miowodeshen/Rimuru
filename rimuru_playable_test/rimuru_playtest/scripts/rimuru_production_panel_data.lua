local Rules=require "rimuru_lumber_rules"
local M={}
function M.Build(player,site)
    local book=player.components.rimuru_oathbook
    book:AdvanceStoredHealing();site:AdvanceHealing()
    local kind=site.production_kind or "lumber"
    local workers=require("rimuru_production_defs").Get(kind).workers
    local data={count=site:MemberCount(),sleeping=site.sleeping,site_kind=kind,
        site_id=site.site_id,site_name=require("rimuru_site_management").Name(site),display_name=site.display_name,
        terrain_blocked=site.terrain_blocked,roster={}}
    for _,entry in ipairs(book.roster) do if workers[entry.prefab] then
        local member=site.members[entry.id]
        local creature=member~=nil and site.live[entry.id] or book.active[entry.id]
        if creature~=nil and not creature:IsValid() then creature=nil end
        local health=creature~=nil and creature.components.health or nil
        local saved=member or entry
        local record=saved.record~=nil and saved.record.data or nil
        local value=health~=nil and health.currenthealth or member~=nil and member.health
            or record~=nil and record.health~=nil and record.health.health or 0
        local bag=creature~=nil and creature._rimuru_oath_satchel or nil
        local container=bag~=nil and bag.components.container or nil
        local slots=container~=nil and container.slots or saved.bag~=nil and saved.bag.items or {}
        local used=0
        for slot=1,9 do if slots[slot]~=nil then used=used+1 end end
        local blocked=false
        if member~=nil and not member.recovering and site.templates~=nil and site.limits~=nil then
            local bagdata=container~=nil and container:OnSave() or member.bag
            blocked=site.sleeping and site:TrialBatch(bagdata,member)==nil or not site.sleeping and not site:CanWorkWithBag(bagdata,member)
        end
        data.roster[#data.roster+1]={id=entry.id,name=entry.name,prefab=entry.prefab,
            here=member~=nil,assigned=entry.site_id~=nil,
            recovering=member~=nil and member.recovering or false,
            failed=member~=nil and member.failed and creature==nil or false,blocked=blocked,bag_used=used,
            paused_terrain=site.terrain_blocked,
            health=math.ceil(value),maxhealth=math.ceil(health~=nil and health.maxhealth or saved.maxhealth or 0)}
    end end
    return data
end
return M
