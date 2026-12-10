-- Temporary local diagnostics. Observe only; never change movement/animation.
local M = {}
local function reset(t)
    t.n, t.distance, t.min, t.max, t.back, t.banks, t.states = 0, 0, math.huge, 0, 0, 0, 0
end
function M.Sample(inst, active)
    if not TUNING.RIMURU_FLIGHT_DIAGNOSTICS then return end
    if not TheWorld.ismastersim and ThePlayer ~= inst then return end
    local t = inst._rimuru_flight_trace
    if not active then
        if t and t.active then print("[rimuru-flight-trace] END " .. t.side) end
        if t then t.active = false end
        return
    end
    local now = GetTime()
    if not t or not t.active then
        t = {active=true, start=now, report=now,
            side=TheWorld.ismastersim and "server" or "client"}
        inst._rimuru_flight_trace = t
        reset(t)
        print("[rimuru-flight-trace] START " .. t.side .. " duration=60s")
    end
    if now - t.start > 60 then
        if not t.finished then print("[rimuru-flight-trace] LIMIT " .. t.side);t.finished=true end
        return
    end
    local x, y, z = inst.Transform:GetWorldPosition()
    local rotation = inst.Transform:GetRotation()
    local bank = inst._rimuru_flight_bank
    local state = inst.sg and inst.sg.currentstate and inst.sg.currentstate.name or "network"
    local loco = inst.components and inst.components.locomotor
    local speed = loco and loco:GetRunSpeed() or 0
    local vx, vy, vz = 0, 0, 0
    if inst.Physics then vx, vy, vz = inst.Physics:GetMotorVel() end
    if t.lasttime and now > t.lasttime then
        local dx, dz, dt = x - t.x, z - t.z, now - t.lasttime
        local distance = math.sqrt(dx * dx + dz * dz)
        local measured = distance / dt
        t.n=t.n+1;t.distance=t.distance+distance
        t.min=math.min(t.min,measured);t.max=math.max(t.max,measured)
        local angle = rotation * math.pi / 180
        if dx * math.cos(angle) - dz * math.sin(angle) < -.02 then t.back=t.back+1 end
        if bank ~= t.bank then t.banks=t.banks+1 end
        if state ~= t.state then t.states=t.states+1 end
    end
    t.x,t.y,t.z,t.lasttime,t.bank,t.state=x,y,z,now,bank,state
    if now - t.report >= .5 then
        local tile=TheWorld.Map and TheWorld.Map:GetTileAtPoint(x,0,z) or -1
        print(string.format("[rimuru-flight-trace] %s t=%.2f pos=%.3f,%.3f,%.3f rot=%.1f speed=%.3f motor=%.3f,%.3f,%.3f actual=%.3f..%.3f back=%d banks=%d states=%d tile=%s bank=%s state=%s",
            t.side,now-t.start,x,y,z,rotation,speed,vx,vy,vz,
            t.n>0 and t.min or 0,t.max,t.back,t.banks,t.states,tostring(tile),tostring(bank),state))
        t.report=now;reset(t)
    end
end
return M
