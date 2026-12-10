-- Shared by damage calculation and the Sage's readout. Values are world config.
local M = {}
local defaults = {30, 50, 50}
local ratios = {0, 0, .8}
function M.Get(level)
    level = math.max(0, math.min(3, math.floor(tonumber(level) or 0)))
    if level == 0 then return 0, 0 end
    local prefix = "RIMURU_BIO_ARMOR_" .. level
    local fixed = tonumber(TUNING[prefix .. "_FIXED"]) or defaults[level]
    local ratio = tonumber(TUNING[prefix .. "_RATIO"]) or ratios[level]
    return math.max(0, fixed), math.max(0, math.min(1, ratio))
end
function M.Apply(damage, level)
    local fixed, ratio = M.Get(level)
    return math.max(0, damage - fixed) * (1 - ratio)
end
function M.Describe(level)
    local names = {"外骨骼", "魔能装甲", "魔王斗铠"}
    if names[level] == nil then return "无" end
    local fixed, ratio = M.Get(level)
    return string.format("%s：固定减伤%g，再减%g%%", names[level], fixed, ratio * 100)
end
return M
