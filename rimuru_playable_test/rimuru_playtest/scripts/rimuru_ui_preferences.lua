-- Client-local display preferences. No RPC or player/world save data.
local json = require("json")
local M = {}
local KEY = "rimuru_ui_preferences_v1"
local values, edited = {}, {}
local started, pending, dirty = false, false, false
local status = ""
local function Valid(group, value)
    return (group == "panel" or group == "hud") and type(value) == "number"
        and value == value and value ~= math.huge and value ~= -math.huge
        and value >= .5 and value <= 1.25
end
local function Save()
    if pending then dirty = true;return end
    status = "saving"
    TheSim:SetPersistentString(KEY, json.encode({version=1,panel=values.panel,hud=values.hud}), false,
        function(ok) status = ok and "saved" or "failed" end)
end
local function Load()
    if started then return end
    started, pending = true, true
    TheSim:GetPersistentString(KEY, function(ok, data)
        if ok and data ~= nil and data ~= "" then
            local success, decoded = pcall(json.decode, data)
            if success and type(decoded) == "table" and decoded.version == 1 then
                for _, group in ipairs({"panel","hud"}) do
                    if not edited[group] and Valid(group, decoded[group]) then values[group] = decoded[group] end
                end
            end
        end
        pending = false
        if dirty then dirty = false;Save() end
    end)
end
function M.Get(group)
    Load()
    if values[group] ~= nil then return values[group] end
    local default = group == "panel" and TUNING.RIMURU_UI_PANEL_SCALE or TUNING.RIMURU_UI_HUD_SCALE
    return Valid(group, default) and default or 1
end
function M.Set(group, value)
    if not Valid(group, value) then return false end
    Load()
    values[group] = math.floor(value * 100 + .5) / 100
    edited[group] = true
    Save()
    return true
end
function M.Reset()
    Load()
    values, edited = {}, {panel=true,hud=true}
    Save()
end
function M.Status() return status end
return M
