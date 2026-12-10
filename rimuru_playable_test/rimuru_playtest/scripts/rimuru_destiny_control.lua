-- Native luck is additive and has no built-in clamp. This ability's permanent
-- source uses the vanilla princess (-1) / event knight (+1) equipment envelope.
-- Other native equipment remains additive and is never overwritten.
local M = { COST = 1000, LUCK_MIN = -1, LUCK_MAX = 1 }
local SOURCE = "rimuru_destiny_control"
local function finite(v)
    return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end
local function threshold(v)
    return finite(v) and math.max(1, math.min(65535, math.floor(v))) or 5
end
function M.GetRequirements()
    return threshold(TUNING.RIMURU_DESTINY_LUCKY_THRESHOLD), threshold(TUNING.RIMURU_DESTINY_KRAMPUS_THRESHOLD)
end
local function upvalue(fn, wanted)
    if type(fn) ~= "function" or debug == nil or debug.getupvalue == nil then return nil end
    for i = 1, 64 do
        local name, value = debug.getupvalue(fn, i)
        if name == nil then break end
        if name == wanted then return value end
    end
end
-- No public native setter exists. Resolve both closures by name AND shared
-- table identity; an engine/mod change fails closed before mana or luck changes.
local function bridge(inst)
    local kramped = TheWorld ~= nil and TheWorld.components.kramped or nil
    if kramped == nil or TUNING.KRAMPUS_THRESHOLD == -1 then return nil end
    local active = upvalue(kramped.OnUpdate, "_activeplayers")
    local pdata = type(active) == "table" and active[inst] or nil
    if type(pdata) ~= "table" or pdata.player ~= inst or not finite(pdata.actions)
        or pdata.actions < 0 or not finite(pdata.timetodecay)
        or (pdata.threshold ~= nil and (not finite(pdata.threshold) or pdata.threshold <= 0)) then return nil end
    local listeners = inst.event_listeners ~= nil and inst.event_listeners.killed or nil
    local callbacks = listeners ~= nil and listeners[kramped.inst] or nil
    for _, fn in ipairs(callbacks or {}) do
        if upvalue(fn, "_activeplayers") == active then
            local action = upvalue(fn, "OnNaughtyAction")
            if type(action) == "function" then return pdata, action end
        end
    end
end
function M.GetState(book)
    local lucky, krampus = M.GetRequirements()
    local pdata = bridge(book.inst)
    local limit = finite(TUNING.KRAMPUS_THRESHOLD) and finite(TUNING.KRAMPUS_THRESHOLD_VARIANCE)
        and TUNING.KRAMPUS_THRESHOLD + TUNING.KRAMPUS_THRESHOLD_VARIANCE or 0
    local luckuser = book.inst.components.luckuser
    return {
        lucky_samples = book.destiny_lucky_samples or 0,
        krampus_samples = book.destiny_krampus_samples or 0,
        lucky_required = lucky, krampus_required = krampus,
        unlocked = (book.destiny_lucky_samples or 0) >= lucky and (book.destiny_krampus_samples or 0) >= krampus,
        luck = book.destiny_luck or 0,
        total_luck = luckuser ~= nil and luckuser:GetLuck() or 0,
        naughtiness = pdata ~= nil and pdata.actions or 0,
        threshold = pdata ~= nil and (pdata.threshold or 0) or 0,
        naughtiness_max = math.max(0, limit), available = pdata ~= nil,
    }
end
function M.RecordDevour(book, prefab)
    local field = (prefab == "rabbitking_lucky" or prefab == "rabbitking_aggressive"
        or prefab == "rabbitking_passive") and "destiny_lucky_samples"
        or prefab == "krampus" and "destiny_krampus_samples" or nil
    if field == nil then return false end
    local was = M.GetState(book).unlocked
    book[field] = math.min(65535, (book[field] or 0) + 1)
    book:SyncNetState()
    return not was and M.GetState(book).unlocked
end
function M.RestoreLuck(book)
    local luckuser = book.inst.components.luckuser
    if luckuser == nil and book.inst.AddComponent ~= nil then
        book.inst:AddComponent("luckuser")
        luckuser = book.inst.components.luckuser
    end
    if luckuser ~= nil then luckuser:SetLuckSource(book.destiny_luck or 0, SOURCE) end
end
function M.Apply(book, luck, naughty)
    local inst = book.inst
    if TheWorld == nil or not TheWorld.ismastersim or not inst:IsValid()
        or not inst:HasTag("player") or inst:HasTag("playerghost")
        or inst.components.health == nil or inst.components.health:IsDead() then return false, "INVALID_PLAYER" end
    local state = M.GetState(book)
    if not state.unlocked then return false, "LOCKED" end
    if not finite(luck) or luck < M.LUCK_MIN or luck > M.LUCK_MAX
        or not finite(naughty) or naughty < 0 or naughty ~= math.floor(naughty)
        or naughty > state.naughtiness_max then return false, "INVALID_VALUE" end
    local pdata, action = bridge(inst)
    if pdata == nil or inst.components.luckuser == nil then return false, "NATIVE_UNAVAILABLE" end
    if luck == state.luck and naughty == pdata.actions then return false, "NO_CHANGE" end
    if not finite(book.magic) or book.magic < M.COST then return false, "NOT_ENOUGH_MAGIC" end
    -- Native action owns warning, decay timer and threshold spawn/reset. Lowering
    -- uses its signed delta too; no separate persistent naughty modifier exists.
    if naughty ~= pdata.actions then action(naughty - pdata.actions, pdata) end
    book.destiny_luck = luck
    M.RestoreLuck(book)
    book.magic = book.magic - M.COST
    book:SyncNetState()
    return true
end
function M.Save(book)
    return { destiny_lucky_samples = book.destiny_lucky_samples or 0,
        destiny_krampus_samples = book.destiny_krampus_samples or 0,
        destiny_luck = book.destiny_luck or 0 }
end
function M.Load(book, data)
    data = type(data) == "table" and data or {}
    for _, field in ipairs({ "destiny_lucky_samples", "destiny_krampus_samples" }) do
        book[field] = finite(data[field]) and math.max(0, math.min(65535, math.floor(data[field]))) or 0
    end
    book.destiny_luck = finite(data.destiny_luck)
        and math.max(M.LUCK_MIN, math.min(M.LUCK_MAX, data.destiny_luck)) or 0
    M.RestoreLuck(book)
end
return M
