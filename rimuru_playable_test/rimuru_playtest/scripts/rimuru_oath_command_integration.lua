-- Ownership is replicated for the native picker; every action is checked again
-- against the keeper's active roster on the authoritative server.
local M = {}

function M.CanActor(player)
    return player ~= nil and player:IsValid() and player.prefab == "rimuru_playtest"
        and not player:HasTag("playerghost")
        and (player.components.health == nil or not player.components.health:IsDead())
end

function M.CanOffer(player, target)
    return M.CanActor(player) and target ~= nil and target:IsValid()
        and target:HasTag("rimuru_oath_companion")
        and target.replica ~= nil and target.replica.follower ~= nil
        and target.replica.follower:GetLeader() == player
end

function M.Resolve(player, target)
    if not M.CanActor(player) or target == nil or not target:IsValid()
        or target._rimuru_oath_owner ~= player
        or target.components.rimuru_oathbound == nil
        or target.components.health ~= nil and target.components.health:IsDead() then return nil end
    local oath = player.components.rimuru_oathbook
    local id = target._rimuru_oath_id
    if oath == nil or id == nil or oath.active[id] ~= target then return nil end
    for _, entry in ipairs(oath.roster) do
        if entry.id == id then
            return entry.site_id == nil and entry or nil
        end
    end
end

function M.Mount(player, id)
    local L = require "rimuru_locale"
    local oath = M.CanActor(player) and player.components.rimuru_oathbook or nil
    local target = oath ~= nil and oath.active[id] or nil
    if M.Resolve(player, target) == nil or target.prefab ~= "beefalo"
        or player:GetDistanceSqToInst(target) > 16 then
        return false, L("《告。请靠近自己的皮弗娄牛，再尝试骑乘。》")
    end
    local rideable = target.components.rideable
    if rideable == nil or rideable.saddle == nil or not rideable.canride then
        return false, L("《告。请先为这头皮弗娄牛装上鞍具。》")
    end
    local rider, locomotor = player.components.rider, player.components.locomotor
    if rider == nil or locomotor == nil or rider:IsRiding()
        or rideable:IsBeingRidden() or player.sg ~= nil and player.sg:HasStateTag("busy") then
        return false, L("《告。当前无法骑乘，请稍后再试。》")
    end
    -- Use the native approach, mount animation and final action checks.
    -- Frozen/hitched/in-combat targets and obedience remain native rules.
    locomotor:PushAction(BufferedAction(player, target, ACTIONS.MOUNT), true)
    return true, L("《告。正在靠近皮弗娄牛，准备骑乘。》")
end

function M.Install(env)
    env.AddClientModRPCHandler("rimuru_playtest", "oath_direct_command", function(id, prefab)
        local player = env.ThePlayer
        local wheel = player ~= nil and player.HUD ~= nil and player.HUD.controls ~= nil
            and player.HUD.controls.rimuru_magicwheel or nil
        if wheel ~= nil and type(id) == "number" and type(prefab) == "string" then
            wheel:ShowDirectOathCommand(id, prefab)
        end
    end)
end

return M
