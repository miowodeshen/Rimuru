-- Native AnimState only: banks retain SGwilson's idle/run/action names.
local M = {}
local function IsGhost(inst)
    local skinner = inst.components and inst.components.skinner
    -- OnMakePlayerGhost selects ghost_skin before SetStateGraph emits newstate;
    -- playerghost is only added afterwards. Protect that transition as well.
    return inst:HasTag("playerghost")
        or (skinner ~= nil and skinner.skintype == "ghost_skin")
end
function M.IsRiding(inst)
    local rider = inst.components ~= nil and inst.components.rider or nil
        or inst.replica ~= nil and inst.replica.rider or nil
    return rider ~= nil and rider.IsRiding ~= nil and rider:IsRiding() or false
end
function M.Clothed(inst)
    local skinner = inst.components and inst.components.skinner
    local body
    if skinner then
        body = skinner.clothing and skinner.clothing.body
    elseif TheNet and inst.userid then
        local data = TheNet:GetClientTableForUser(inst.userid)
        body = data and data.body_skin
    end
    return type(body) == "string" and body ~= ""
end
function M.Active(inst)
    if M.IsRiding(inst) then return false end
    if IsGhost(inst) then return false end
    if inst._rimuru_mimic_form_id and inst._rimuru_mimic_form_id:value() > 0 then return false end
    if inst._rimuru_slime and inst._rimuru_slime:value() then return false end
    if inst._rimuru_arttest_flying then return inst._rimuru_arttest_flying:value() end
    local book = inst.components and inst.components.rimuru_abilitybook
    return book and book.flight_active == true
        or (book == nil and inst._rimuru_flight_active and inst._rimuru_flight_active:value()) or false
end
function M.Refresh(inst, force)
    local config = inst._rimuru_flight_art_config
    if config == nil then return end
    -- Native rider owns wilsonbeefalo and the mount's symbol overrides. Replacing
    -- that bank with a human/flight bank makes the mounted actor invisible.
    if M.IsRiding(inst) then inst._rimuru_flight_bank = nil;return end
    if IsGhost(inst) then inst._rimuru_flight_bank = nil;return end
    -- Other forms own their native bank. Do not reassert the human bank there.
    if inst._rimuru_mimic_form_id and inst._rimuru_mimic_form_id:value() > 0 then return end
    if inst._rimuru_slime and inst._rimuru_slime:value() then return end
    local a = inst.AnimState
    local moving = (inst.sg and inst.sg:HasStateTag("moving")) or a:IsCurrentAnimation("run_loop")
    local bank = config.bank
    if M.Active(inst) then
        local x = math.cos(inst.Transform:GetRotation() * math.pi / 180)
        bank = not moving and "rimuru_flight" or x < -.25 and "rimuru_flight_left"
            or x > .25 and "rimuru_flight_right" or "rimuru_flight"
    end
    if M.Clothed(inst) then bank = bank .. "_clothed" end
    if bank == inst._rimuru_flight_bank and not force then
        -- Native dressing/chair transitions can reset AnimState to Wilson
        -- without changing our cached selection. Reassert just the bank;
        -- never replay the current action or reset its time on this path.
        a:SetBank(bank)
        return
    end
    local current
    for _, name in ipairs({"idle_loop", "run_loop", "run_pre", "run_pst"}) do
        if a:IsCurrentAnimation(name) then current = name;break end
    end
    local time = current and a:GetCurrentAnimationTime() or 0
    inst._rimuru_flight_bank = bank
    a:SetBank(bank)
    local build = M.Active(inst) and "rimuru_flight" or config.build
    a:SetSkin(build, build)
    a:SetBuild(build)
    if current then
        a:PlayAnimation(current, current == "idle_loop" or current == "run_loop")
        a:SetTime(math.min(time, math.max(0, a:GetCurrentAnimationLength() - FRAMES)))
    end
end
function M.Install(inst, bank, build)
    if inst._rimuru_flight_art_config then return end
    inst._rimuru_flight_art_config = {bank=bank or "rimuru_newart",build=build or "rimuru_newart"}
    local oldfootstep = inst.footstepoverridefn
    inst.footstepoverridefn = function(actor, ...)
        local book = actor.components and actor.components.rimuru_abilitybook
        local flying = book and book.flight_active
            or (book == nil and actor._rimuru_flight_active and actor._rimuru_flight_active:value())
        if flying and not M.IsRiding(actor) and not actor:HasTag("playerghost") then return true end
        return oldfootstep ~= nil and oldfootstep(actor, ...) or false
    end
    local function refresh() M.Refresh(inst) end
    inst:ListenForEvent("rimuru_flight_dirty", refresh)
    inst:ListenForEvent("rimuru_arttest_flight_dirty", refresh)
    inst:ListenForEvent("rimuru_mimic_dirty", refresh)
    inst:ListenForEvent("rimuru_slime_dirty", refresh)
    inst:ListenForEvent("newstate", refresh)
    inst:DoPeriodicTask(FRAMES, refresh)
end
function M.InstallGraph(sg)
    for _, name in ipairs({"idle","run_start","run","run_stop","walk_start","walk","walk_stop"}) do
        local state = sg.states[name]
        if state and state.onenter then
            local onenter = state.onenter
            state.onenter = function(inst, ...)
                M.Refresh(inst)
                onenter(inst, ...)
                M.Refresh(inst)
            end
        end
    end
end
return M
