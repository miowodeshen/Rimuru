local M = {}
M.NORMAL_TEMPERATURE = 21

local function Active(inst)
    local book = inst.components.rimuru_abilitybook
    local health = inst.components.health
    return book ~= nil and book:IsThermalLockActive()
        and not inst:HasTag("playerghost")
        and (health == nil or not health:IsDead())
end

function M.Refresh(inst)
    local temperature = inst.components.temperature
    if temperature ~= nil and Active(inst) then
        temperature:SetTemperature(M.NORMAL_TEMPERATURE)
    end
end

function M.Install(inst)
    local temperature = inst.components.temperature
    if temperature == nil or temperature._rimuru_thermal_lock then return end
    temperature._rimuru_thermal_lock = true
    local SetTemperature, OnUpdate = temperature.SetTemperature, temperature.OnUpdate
    temperature.SetTemperature = function(self, value, ...)
        return SetTemperature(self, Active(inst) and M.NORMAL_TEMPERATURE or value, ...)
    end
    temperature.OnUpdate = function(self, ...)
        if Active(inst) then
            self.externalheaterpower, self.delta, self.rate = 0, 0, 0
            if self.current ~= M.NORMAL_TEMPERATURE then
                self:SetTemperature(M.NORMAL_TEMPERATURE)
            end
            return
        end
        return OnUpdate(self, ...)
    end
end

return M
