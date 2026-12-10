-- Owned dragonflies use oath movement rather than the wild arena reset AI.
local M = {}
function M.PrepareRecord(record)
    if record ~= nil and record.prefab == "dragonfly" and type(record.data) == "table" then
        -- Native OnLoad schedules a local Reset closure when this is present.
        record.data.playercombat = nil
    end
end
function M.Apply(inst)
    if inst.prefab ~= "dragonfly" or inst._rimuru_oath_owner == nil then return end
    inst.reset = false
    for _, name in ipairs({"sleeptask", "SoftResetTask", "_ontargetdeathtask"}) do
        if inst[name] ~= nil then inst[name]:Cancel();inst[name] = nil end
    end
    local locations = inst.components.knownlocations
    if locations ~= nil then locations:RememberLocation("spawnpoint", inst:GetPosition(), true) end
    if inst.StopBrain ~= nil then inst:StopBrain("rimuru_oath_order") end
    if inst._rimuru_oath_dragonfly_guarded then return end
    inst._rimuru_oath_dragonfly_guarded = true
    for _, name in ipairs({"Reset", "DoDespawn", "OnEntitySleep", "OnEntityWake", "_ontargetdeath"}) do
        local old = inst[name]
        if old ~= nil then
            inst[name] = function(actor, ...)
                if actor._rimuru_oath_owner ~= nil then return end
                return old(actor, ...)
            end
        end
    end
end
return M
