local M = {}

function M.Center(slot)
    local width, height = TheWorld.Map:GetSize()
    return width * 2 + 100 + (slot - 1) * 120, height * 2 - 32
end

function M.Contains(x, z)
    if x == nil or z == nil then return false end
    for slot = 1, 4 do
        local cx, cz = M.Center(slot)
        if math.abs(x - cx) <= 22 and math.abs(z - cz) <= 18 then
            return true
        end
    end
    return false
end

return M
