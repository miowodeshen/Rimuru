-- Client presentation only. Permission and execution remain server authoritative.
local M = {}
local sequence = 0 -- Across screen reopenings, never reuse an in-flight token.
local icons = require "rimuru_oath_icon_map"
function M.Icon(prefab)
    return icons[prefab] and "images/scrapbook_icons"..icons[prefab]..".xml" or "images/avatars.xml",
        icons[prefab] and prefab..".tex" or "avatar_unknown.tex"
end
function M.New()
    return {alive=true,page=1,filter="all",site_id="",search="",data={entries={},sites={},counts={},total=0,page=1}}
end
function M.NextToken()
    sequence = sequence + 1
    return sequence
end
function M.Request(state)
    M.NextToken()
    state.token = sequence
    return sequence
end
function M.Selected(state)
    for _, entry in ipairs(state.data.entries or {}) do
        if entry.id == state.selected_id then return entry end
    end
end
function M.Receive(state, token, data)
    if not state.alive or token ~= state.token or type(data) ~= "table"
        or type(data.entries) ~= "table" or type(data.sites) ~= "table" then return false end
    state.data = data
    state.page = data.page or state.page
    if not M.Selected(state) then state.selected_id = nil end
    return true
end
function M.Close(state) state.alive = false end
function M.Production(entry)
    return entry ~= nil and (entry.status == "production" or entry.site_id ~= nil and entry.site_id ~= "")
end
function M.CanAction(entry, action)
    if entry == nil then return false end
    if action == "openbag" then
        return not M.Production(entry) and (entry.status=="following" or entry.status=="stay")
    end -- Actual container availability and distance are checked by server.
    if action ~= "summon" and action ~= "recall" or M.Production(entry) then return false end
    local stored = entry.status == "stored" or entry.status == "healing"
    return action == "summon" and stored or action == "recall" and not stored
end
local function finite(n) return type(n)=="number" and n==n and n~=math.huge and n~=-math.huge end
function M.LedgerColour(rgb)
    -- Name colors were designed for world labels. Preserve hue on light paper,
    -- without changing the shared world color table.
    if type(rgb)~="table" then return {.24,.18,.11,1} end
    return {(rgb[1] or 1)*.35,(rgb[2] or 1)*.35,(rgb[3] or 1)*.35,1}
end
function M.Health(entry)
    if not finite(entry.health) or not finite(entry.maxhealth) or entry.maxhealth <= 0 then return "—" end
    return tostring(math.floor(entry.health)).."/"..tostring(math.floor(entry.maxhealth))
end
return M
