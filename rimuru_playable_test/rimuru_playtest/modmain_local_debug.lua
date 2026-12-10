local L = require "rimuru_locale"
-- Optional testing console. It is hidden until the local player types "rim".

local PalaceLayout = require "rimuru_palace_layout"

local DEBUG_ITEMS = {
    wet_berries = { prefab = "berries", count = 5, wet = true },
    wet_meat = { prefab = "meat", count = 5, wet = true },
    wet_log = { prefab = "log", count = 5, wet = true },
    gears = { prefab = "gears", count = 5 },
}

local DEBUG_BOSSES = {
    deerclops = true,
    bearger = true,
    dragonfly = true,
    beequeen = true,
    klaus = true,
    antlion = true,
}

local function GiveItems(player, def)
    if player.components.inventory == nil then return end
    for _ = 1, def.count or 1 do
        local item = SpawnPrefab(def.prefab)
        if item ~= nil then
            if def.wet and item.components.inventoryitem ~= nil then
                item.components.inventoryitem:EnableMoisture(true)
                item.components.inventoryitem:MakeMoistureAtLeast(TUNING.MAX_WETNESS)
            end
            player.components.inventory:GiveItem(item, nil, player:GetPosition())
        end
    end
end

local function SpawnWeakBoss(player, prefab)
    if not DEBUG_BOSSES[prefab] then return end
    local angle = player.Transform:GetRotation() * DEGREES
    local x, y, z = player.Transform:GetWorldPosition()
    local boss = SpawnPrefab(prefab)
    if boss == nil then return end
    boss.Transform:SetPosition(x + math.sin(angle) * 8, y, z + math.cos(angle) * 8)
    if boss.components.health ~= nil then
        boss.components.health:SetCurrentHealth(math.max(1, boss.components.health.maxhealth * .1))
    end
end

local function RunLocalDebugAction(player, action, value)
    if player == nil or player.prefab ~= "rimuru_playtest" then
        return false
    end
    local item = DEBUG_ITEMS[action]
    if item ~= nil then
        GiveItems(player, item)
    elseif action == "temp" and player.components.temperature ~= nil then
        player.components.temperature:DoDelta(tonumber(value) or 0)
    elseif action == "next_phase" then
        TheWorld:PushEvent("ms_nextphase")
    elseif action == "set_phase" and (value == "day" or value == "dusk" or value == "night") then
        TheWorld:PushEvent("ms_setphase", value)
    elseif action == "boss" then
        SpawnWeakBoss(player, value)
    elseif action == "restore" then
        if player.components.health ~= nil then player.components.health:SetPercent(1) end
        if player.components.hunger ~= nil then player.components.hunger:SetPercent(1) end
        if player.components.sanity ~= nil then player.components.sanity:SetPercent(1) end
        local book = player.components.rimuru_abilitybook
        if book ~= nil then
            book.magic = book.max_magic
            book:SyncNetState()
        end
    end
    return true
end

GLOBAL.RimuruLocalDebugAction = RunLocalDebugAction
AddModRPCHandler("rimuru_playtest", "local_debug", RunLocalDebugAction)

local function ApplyPalaceCollision(player, left, right, top, bottom)
    if player == nil or player.prefab ~= "rimuru_playtest"
        or player._rimuru_in_palace == nil
        or not player._rimuru_in_palace:value() then
        return false
    end
    local bounds = PalaceLayout.ValidateBounds(left, right, top, bottom)
    local anchor = TheSim:FindFirstEntityWithTag("rimuru_palace_room_anchor")
    if bounds == nil or anchor == nil or anchor.ApplyCollisionBounds == nil
        or not anchor:ApplyCollisionBounds(bounds.left, bounds.right, bounds.top, bounds.bottom) then
        return false
    end
    if player.components.talker ~= nil then
        player.components.talker:Say(L("碰撞已重建：") .. PalaceLayout.FormatBounds(bounds), 8)
    end
    print("[RIMURU_PALACE_COLLISION] " .. PalaceLayout.FormatBounds(bounds))
    return true
end

AddModRPCHandler("rimuru_playtest", "palace_collision_calibrate", ApplyPalaceCollision)

if not TheNet:IsDedicated() then
    local calibration = {
        bounds = PalaceLayout.CopyBounds(),
        capture_edge = nil,
        preview = {},
        preview_visible = false,
    }

    local function GetPalaceArtCenter()
        local width, height = TheWorld.Map:GetSize()
        return width * 2 - 32 + PalaceLayout.ART_OFFSET_X, height * 2 - 32
    end

    local function ClearPalacePreview()
        for _, fx in ipairs(calibration.preview) do
            if fx:IsValid() then fx:Remove() end
        end
        calibration.preview = {}
        calibration.preview_visible = false
    end

    local function SpawnPreviewLine(x1, z1, x2, z2)
        local dx, dz = x2 - x1, z2 - z1
        local length = math.sqrt(dx * dx + dz * dz)
        local count = math.max(1, math.ceil(length / 1.1))
        local angle = math.atan2(-dz, dx) / DEGREES
        for index = 0, count do
            local t = index / count
            local fx = SpawnPrefab("rimuru_palace_calibration_fx")
            if fx ~= nil then
                fx.Transform:SetPosition(x1 + dx * t, 0, z1 + dz * t)
                fx.Transform:SetRotation(angle)
                table.insert(calibration.preview, fx)
            end
        end
    end

    local function DrawPalacePreview()
        ClearPalacePreview()
        local center_x, center_z = GetPalaceArtCenter()
        local bounds = calibration.bounds
        SpawnPreviewLine(center_x + bounds.left, center_z + bounds.top,
            center_x + bounds.right, center_z + bounds.top)
        SpawnPreviewLine(center_x + bounds.right, center_z + bounds.top,
            center_x + bounds.right, center_z + bounds.bottom)
        SpawnPreviewLine(center_x + bounds.right, center_z + bounds.bottom,
            center_x + bounds.left, center_z + bounds.bottom)
        SpawnPreviewLine(center_x + bounds.left, center_z + bounds.bottom,
            center_x + bounds.left, center_z + bounds.top)
        calibration.preview_visible = true
    end

    local function UpdatePanelStatus()
        local panel = ThePlayer ~= nil and ThePlayer.HUD ~= nil
            and ThePlayer.HUD.controls ~= nil
            and ThePlayer.HUD.controls.rimuru_debugpanel or nil
        if panel ~= nil and panel.SetPalaceStatus ~= nil then
            panel:SetPalaceStatus(PalaceLayout.FormatBounds(calibration.bounds))
        end
    end

    local edge_names = { left = L("左"), right = L("右"), top = L("上"), bottom = L("下") }
    local function StartPalaceCalibration(edge)
        if edge_names[edge] == nil or ThePlayer == nil
            or ThePlayer._rimuru_in_palace == nil
            or not ThePlayer._rimuru_in_palace:value() then
            print(L("[RIMURU_PALACE_COLLISION] 请先进入魔王寝宫再标定"))
            return false
        end
        calibration.capture_edge = edge
        DrawPalacePreview()
        local panel = ThePlayer.HUD ~= nil and ThePlayer.HUD.controls ~= nil
            and ThePlayer.HUD.controls.rimuru_debugpanel or nil
        if panel ~= nil then panel:Hide() end
        print(L("[RIMURU_PALACE_COLLISION] 鼠标指向") .. edge_names[edge]
            .. L("侧贴图内边界，然后单击左键"))
        return true
    end

    local function TogglePalaceCollisionPreview()
        if calibration.preview_visible then ClearPalacePreview() else DrawPalacePreview() end
        return calibration.preview_visible
    end

    local function ReportPalaceCollision()
        local text = PalaceLayout.FormatBounds(calibration.bounds)
        print("[RIMURU_PALACE_COLLISION] " .. text)
        UpdatePanelStatus()
        return text
    end

    TheInput:AddMouseButtonHandler(function(button, down)
        if calibration.capture_edge == nil or button ~= MOUSEBUTTON_LEFT or not down then
            return false
        end
        local point = TheInput:GetWorldPosition()
        if point == nil then return true end
        local center_x, center_z = GetPalaceArtCenter()
        local edge = calibration.capture_edge
        local valid = PalaceLayout.SetVisualEdge(calibration.bounds, edge,
            point.x - center_x, point.z - center_z)
        if valid == nil then
            print(L("[RIMURU_PALACE_COLLISION] 本次点击会令矩形边界交叉，已忽略"))
            return true
        end
        calibration.bounds = valid
        calibration.capture_edge = nil
        DrawPalacePreview()
        UpdatePanelStatus()
        SendModRPCToServer(MOD_RPC.rimuru_playtest.palace_collision_calibrate,
            valid.left, valid.right, valid.top, valid.bottom)
        print(L("[RIMURU_PALACE_COLLISION] 已记录") .. edge_names[edge]
            .. L("边：") .. PalaceLayout.FormatBounds(valid))
        return true
    end)

    local RimuruDebugPanel = require "widgets/rimuru_debugpanel"
    AddClassPostConstruct("widgets/controls", function(self)
        if self.owner ~= nil and self.owner.prefab == "rimuru_playtest" then
            self.rimuru_debugpanel = self:AddChild(RimuruDebugPanel(self.owner, {
                start = StartPalaceCalibration,
                toggle_preview = TogglePalaceCollisionPreview,
                report = ReportPalaceCollision,
            }))
            self.rimuru_debugpanel:Hide()
        end
    end)

    local typed = ""
    TheInput:AddTextInputHandler(function(text)
        if type(text) ~= "string" or text == "" then return end
        typed = string.sub(typed .. string.lower(text), -3)
        if typed ~= "rim" then return end
        typed = ""
        local panel = ThePlayer ~= nil and ThePlayer.HUD ~= nil
            and ThePlayer.HUD.controls ~= nil
            and ThePlayer.HUD.controls.rimuru_debugpanel or nil
        if panel ~= nil then
            panel:Show()
            panel:MoveToFront()
        end
    end)
end
