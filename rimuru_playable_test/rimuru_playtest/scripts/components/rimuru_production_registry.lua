local Rules = require "rimuru_lumber_rules"
local Registry = Class(function(self, inst)
    self.inst, self.sites, self.next_id = inst, {}, 1
    inst:DoPeriodicTask(1, function()
        for _, site in pairs(self.sites) do
            if site.inst:IsValid() then
                local active = false
                for _, player in ipairs(AllPlayers) do
                    if player:IsValid() and player:GetDistanceSqToInst(site.inst) < Rules.ACTIVE_RADIUS^2 then
                        active = true; break
                    end
                end
                site:SetActive(active)
                if active then site:Update() end
            end
        end
    end)
end)
function Registry:Register(site)
    if site.site_id == nil then
        site.site_id = tostring(TheShard:GetShardId())..":"..(site.production_kind or "lumber")..":"..self.next_id
        self.next_id = self.next_id+1
    end
    self.sites[site.site_id] = site
end
function Registry:CanPlace(x,z)
    for _, site in pairs(self.sites) do
        if site.inst:IsValid() then
            local sx,_,sz = site.inst.Transform:GetWorldPosition()
            if not Rules.Separated(x,z,sx,sz) then return false end
        end
    end
    return true
end
function Registry:OnSave() return {next_id=self.next_id} end
function Registry:OnLoad(data) self.next_id = data ~= nil and data.next_id or 1 end
return Registry
