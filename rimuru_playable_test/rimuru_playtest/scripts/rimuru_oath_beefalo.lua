local M={}

-- Recall/removal cannot wait for the dismount animation: this is native
-- rider cleanup, which restores physics, scene parenting and saddle effects.
function M.Dismount(inst)
    local rideable=inst.components.rideable
    local rider=rideable~=nil and rideable:GetRider() or nil
    if rider~=nil then
        local component=rider.components.rider
        if component~=nil then component:ActualDismount() end
        if rideable:GetRider()~=nil then rideable:SetRider(nil) end
        if rider.sg~=nil then rider.sg:GoToState("idle") end
    end
end

function M.Apply(inst)
    if inst.prefab~="beefalo" then return end
    local d=inst.components.domesticatable
    if d==nil then return end
    if not inst._rimuru_beefalo_bound then
        inst._rimuru_beefalo_bound=true
        local delta=d.DeltaDomestication
        d.DeltaDomestication=function(component,amount,doer)
            return delta(component,math.max(0,amount),doer)
        end
        local pause=d.PauseDomesticationDecay
        d.PauseDomesticationDecay=function(component) return pause(component,true) end
        local minimum=d.SetMinObedience
        d.SetMinObedience=function(component) return minimum(component,1) end
        inst:ListenForEvent("onremove",function() M.Dismount(inst) end)
    end
    d:DeltaDomestication(1-d:GetDomestication())
    if not d:IsDomesticated() then d:BecomeDomesticated() end
    d:SetMinObedience(1)
    d:PauseDomesticationDecay(true)
    if inst.components.herdmember~=nil then
        inst.components.herdmember:Enable(false)
        inst.components.herdmember:SetHerd(nil)
    end
    -- Finish the native domestication transition before oath stat scaling.
    if inst.SetTendency~=nil then inst:SetTendency("domestication") end
    inst.domesticationPending=nil
    if inst.MiniMapEntity~=nil then inst.MiniMapEntity:SetEnabled(true) end
    inst:RemoveTag("scarytoprey")
    if inst.ApplyBuildOverrides~=nil then inst:ApplyBuildOverrides(inst.AnimState) end
    if inst.components.rideable~=nil then
        -- The oath roster owns this snapshot. Rider.OnSave otherwise saves a
        -- second copy of the mount inside the player record during autosave.
        inst.components.rideable:SetShouldSave(false)
    end
end

return M
