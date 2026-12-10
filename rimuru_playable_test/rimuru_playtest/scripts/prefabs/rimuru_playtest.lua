local FLIGHT_HEIGHT = 0.65
local SkillState = require "rimuru_skill_state"
local L = require "rimuru_locale"
local MakePlayerCharacter = require "prefabs/player_common"
local ArtStyle = require "rimuru_art_style"
local FlightArt = require "rimuru_flight_art"
local assets = {
    Asset("ANIM", "anim/rimuru_playtest.zip"),
    Asset("ANIM", "anim/rimuru_newart.zip"),
    Asset("ANIM", "anim/rimuru_flight.zip"),
    Asset("ANIM", "anim/ghost_rimuru_playtest_build.zip"),
}
local MIMIC_DEFS = require "rimuru_mimic_defs"

local function RefreshNightVisionLight(inst)
    local enabled = inst._rimuru_nightvision_active ~= nil
        and inst._rimuru_nightvision_active:value()
        and TheWorld ~= nil and TheWorld.state.isnight
        and not inst:HasTag("playerghost")
        and not (inst._rimuru_in_palace ~= nil and inst._rimuru_in_palace:value())
    if inst.Light ~= nil then inst.Light:Enable(enabled) end
end

local function RefreshImmunityPresentation(inst)
    local freeze_blocked = inst._rimuru_freeze_effect_blocked ~= nil
        and inst._rimuru_freeze_effect_blocked:value()
    local heat_blocked = inst._rimuru_heat_effect_blocked ~= nil
        and inst._rimuru_heat_effect_blocked:value()
    if inst.SetFreezingEffectBlockModifier ~= nil then
        inst:SetFreezingEffectBlockModifier(inst, freeze_blocked)
    end
    if inst.SetOverheatingEffectBlockModifier ~= nil then
        inst:SetOverheatingEffectBlockModifier(inst, heat_blocked)
    end
    if inst._rimuru_fire_effect_blocked ~= nil
        and inst._rimuru_fire_effect_blocked:value() then
        inst:PushEvent("stopfiredamage")
    end
end

local function RefreshSpiderWebMovement(inst)
    -- The server changes triggerscreep when the sample is unlocked, but the
    -- owning client's locomotor predicts web slowdown independently.
    if inst.components.locomotor ~= nil and inst._rimuru_spider_web ~= nil then
        inst.components.locomotor:SetTriggersCreep(not inst._rimuru_spider_web:value())
    end
end

local function GetMimicVisualPrefab(form_def)
    return form_def ~= nil and form_def.facing == 2 and "rimuru_mimic_twoface"
        or form_def ~= nil and form_def.facing == 6 and "rimuru_mimic_sixface"
        or "rimuru_mimic_spider"
end

local function ApplyCharacterColour(inst)
    local slime = inst._rimuru_slime ~= nil and inst._rimuru_slime:value() or false
    local flying = inst._rimuru_flight_active ~= nil and inst._rimuru_flight_active:value() or false
    local mimic = inst._rimuru_mimic_form_id ~= nil and inst._rimuru_mimic_form_id:value() > 0
    -- 飞行不再给人物整体叠一层偏蓝滤色；悬空姿态和翅膀已经足以表达
    -- 状态，保留角色原色能减少“像被冻住悬在空中”的违和感。
    inst.AnimState:SetMultColour(1, 1, 1, (slime or mimic) and 0 or 1)
end

local function RefreshMimicPresentation(inst)
    local form_id = inst._rimuru_mimic_form_id ~= nil and inst._rimuru_mimic_form_id:value() or 0
    local form_def = MIMIC_DEFS.forms[form_id]
    local form = form_def ~= nil and form_def.id or nil
    local active = form ~= nil
    ApplyCharacterColour(inst)
    if TheNet:IsDedicated() then return end
    if active and (inst._rimuru_mimic_visual == nil or not inst._rimuru_mimic_visual:IsValid()) then
        inst._rimuru_mimic_visual = SpawnPrefab(GetMimicVisualPrefab(form_def))
        if inst._rimuru_mimic_visual ~= nil then
            inst._rimuru_mimic_visual:SetOwner(inst, form)
            inst._rimuru_mimic_visual_form = form
        end
    elseif active and inst._rimuru_mimic_visual_form ~= form then
        if inst._rimuru_mimic_visual ~= nil and inst._rimuru_mimic_visual:IsValid() then
            inst._rimuru_mimic_visual:Remove()
        end
        inst._rimuru_mimic_visual = SpawnPrefab(GetMimicVisualPrefab(form_def))
        if inst._rimuru_mimic_visual ~= nil then
            inst._rimuru_mimic_visual:SetOwner(inst, form)
            inst._rimuru_mimic_visual_form = form
        end
    elseif not active and inst._rimuru_mimic_visual ~= nil then
        if inst._rimuru_mimic_visual:IsValid() then inst._rimuru_mimic_visual:Remove() end
        inst._rimuru_mimic_visual = nil
        inst._rimuru_mimic_visual_form = nil
    end
end

local function RefreshAuraPresentation(inst)
    if TheNet:IsDedicated() then return end
    local active = inst._rimuru_aura_active ~= nil and inst._rimuru_aura_active:value()
        and TUNING.RIMURU_DEMON_AURA_VISUAL
    if active then
        if inst._rimuru_local_aura_fx == nil or not inst._rimuru_local_aura_fx:IsValid() then
            local fx = SpawnPrefab("rimuru_demon_aura_fx")
            if fx ~= nil then
                inst._rimuru_local_aura_fx = fx
                fx:SetOwner(inst)
            end
        end
    elseif inst._rimuru_local_aura_fx ~= nil then
        if inst._rimuru_local_aura_fx:IsValid() then inst._rimuru_local_aura_fx:Remove() end
        inst._rimuru_local_aura_fx = nil
    end
end

local function RefreshProxyPresentation(inst)
    if TheNet:IsDedicated() then return end
    local active = inst._rimuru_proxy_active ~= nil and inst._rimuru_proxy_active:value()
    if active then
        if inst._rimuru_proxy_label == nil or not inst._rimuru_proxy_label:IsValid() then
            local fx = SpawnPrefab("rimuru_proxy_label_fx")
            if fx ~= nil then
                inst._rimuru_proxy_label = fx
                fx:SetOwner(inst)
            end
        end
    elseif inst._rimuru_proxy_label ~= nil then
        if inst._rimuru_proxy_label:IsValid() then inst._rimuru_proxy_label:Remove() end
        inst._rimuru_proxy_label = nil
    end
end

local function PlayMimicWorkPresentation(inst)
    RefreshMimicPresentation(inst)
    local visual = inst._rimuru_mimic_visual
    if visual ~= nil and visual:IsValid() and visual.PlayWork ~= nil then
        visual:PlayWork()
    end
end

local function PlayProxyAttackPresentation(inst)
    -- A server-pushed BufferedAction enters SGwilson's attack state, but the
    -- local predicted stategraph can leave the owning client visually idle.
    inst.AnimState:PlayAnimation("atk_pre")
    inst.AnimState:PushAnimation("atk", false)
    inst.AnimState:PushAnimation("idle_loop", true)
end

local function PlayBossSkillPresentation(inst, secondary)
    RefreshMimicPresentation(inst)
    local visual = inst._rimuru_mimic_visual
    if visual ~= nil and visual:IsValid() and visual.PlayBossSkill ~= nil then
        visual:PlayBossSkill(secondary == true)
    end
end

local function PlayBossAttackPresentation(inst)
    RefreshMimicPresentation(inst)
    local visual = inst._rimuru_mimic_visual
    if visual ~= nil and visual:IsValid() and visual.PlayBossAttack ~= nil then
        visual:PlayBossAttack()
    end
end

local function PlayMimicFlavorPresentation(inst)
    RefreshMimicPresentation(inst)
    local visual = inst._rimuru_mimic_visual
    if visual ~= nil and visual:IsValid() and visual.PlayFlavor ~= nil
        and inst._rimuru_mimic_flavor_index ~= nil then
        visual:PlayFlavor(inst._rimuru_mimic_flavor_index:value())
    end
end

local function PlayBossExtraPresentation(inst)
    RefreshMimicPresentation(inst)
    local visual = inst._rimuru_mimic_visual
    if visual ~= nil and visual:IsValid() and visual.PlayBossExtra ~= nil
        and inst._rimuru_boss_extra_index ~= nil then
        visual:PlayBossExtra(inst._rimuru_boss_extra_index:value())
    end
end

local function RefreshSlimePresentation(inst)
    local active = inst._rimuru_slime ~= nil and inst._rimuru_slime:value() or false
    -- 保持客户端动作标签与服务端同步。洞穴世界的客户端不与主分片
    -- 共享实体，不能依赖服务端 SetSlimeMode 中的动态 AddTag。
    if active then
        inst:AddTag("rimuru_slime")
    else
        inst:RemoveTag("rimuru_slime")
    end
    ApplyCharacterColour(inst)
    if TheNet:IsDedicated() then
        return
    end
    if active and (inst._rimuru_slime_visual == nil or not inst._rimuru_slime_visual:IsValid()) then
        inst._rimuru_slime_visual = SpawnPrefab("rimuru_slime_form")
        if inst._rimuru_slime_visual ~= nil then
            inst._rimuru_slime_visual:SetOwner(inst)
            if inst._rimuru_pending_devour_visual then
                inst._rimuru_pending_devour_visual = nil
                inst._rimuru_slime_visual:PlayDevour()
            end
        end
    elseif not active and inst._rimuru_slime_visual ~= nil then
        if inst._rimuru_slime_visual:IsValid() then
            inst._rimuru_slime_visual:Remove()
        end
        inst._rimuru_slime_visual = nil
    end
end

local function PlaySlimeDevour(inst)
    if TheNet:IsDedicated() then
        return
    end
    if inst._rimuru_slime_visual ~= nil and inst._rimuru_slime_visual:IsValid() then
        inst._rimuru_slime_visual:PlayDevour()
    else
        -- 分片切换或刚变身时，net_event 可能先于客户端视觉附件到达。
        -- 记录一次待播请求，附件创建后立即补播。
        inst._rimuru_pending_devour_visual = true
        inst:DoTaskInTime(0, function(player)
            if player:IsValid() then
                RefreshSlimePresentation(player)
            end
        end)
    end
end

local function StopClientFlightHeight(inst)
    if inst._rimuru_client_height_task ~= nil then
        inst._rimuru_client_height_task:Cancel()
        inst._rimuru_client_height_task = nil
    end
end

local function MaintainClientFlightHeight(inst)
    if inst.Physics == nil or inst._rimuru_flight_active == nil or not inst._rimuru_flight_active:value() then
        StopClientFlightHeight(inst)
        return
    end
    local vx, _vy, vz = inst.Physics:GetMotorVel()
    local _x, y, _z = inst.Transform:GetWorldPosition()
    inst.Physics:SetMotorVel(vx, (FLIGHT_HEIGHT - y) * 32, vz)
end

local function RefreshFlightPresentation(inst)
    local active = inst._rimuru_flight_active ~= nil and inst._rimuru_flight_active:value() or false
    require("rimuru_flight_movement").SetGroundModifiers(inst, active)
    ApplyCharacterColour(inst)
    FlightArt.Refresh(inst)

    -- 翅膀是纯视觉附件，由每个非主模拟客户端本地创建。这样不依赖
    -- Entity:SetParent 的网络复制，远端玩家和本地玩家都能稳定看见。
    if not TheWorld.ismastersim then
        local is_mimic = inst._rimuru_mimic_form_id ~= nil and inst._rimuru_mimic_form_id:value() > 0
        if inst._rimuru_client_wings ~= nil then
            if inst._rimuru_client_wings:IsValid() then
                inst._rimuru_client_wings:Remove()
            end
            inst._rimuru_client_wings = nil
        end
    end

    -- 本地玩家也更新寻路能力，避免客户端预测把海面当成不可达区域。
    if inst.components.locomotor ~= nil then
        inst.components.locomotor.pathcaps = inst.components.locomotor.pathcaps or {}
        if active then
            if inst._rimuru_client_old_allowocean == nil then
                inst._rimuru_client_old_allowocean = inst.components.locomotor.pathcaps.allowocean or false
            end
            inst.components.locomotor.pathcaps.allowocean = true
            inst.components.locomotor:SetAllowPlatformHopping(false)
        elseif inst._rimuru_client_old_allowocean ~= nil then
            inst.components.locomotor.pathcaps.allowocean = inst._rimuru_client_old_allowocean
            inst.components.locomotor:SetAllowPlatformHopping(true)
            inst._rimuru_client_old_allowocean = nil
        end
    end


    -- 客户端预测也必须使用相同的碰撞状态，否则本地仍会被岸线挡住，
    -- 随后再被服务器位置校正拉回。
    if not TheWorld.ismastersim and inst.Physics ~= nil then
        if active and not inst._rimuru_client_flight_colliders_removed then
            RemovePhysicsColliders(inst)
            inst._rimuru_client_flight_colliders_removed = true
            local x, _y, z = inst.Transform:GetWorldPosition()
            -- Match the server's native prediction plane. Remote actors must
            -- also keep their network-driven motor and interpolation untouched.
            inst.Transform:SetPosition(x, FLIGHT_HEIGHT, z)
            StopClientFlightHeight(inst)
            inst._rimuru_client_height_task = inst:DoPeriodicTask(0, MaintainClientFlightHeight)
        elseif not active and inst._rimuru_client_flight_colliders_removed then
            ChangeToCharacterPhysics(inst)
            inst._rimuru_client_flight_colliders_removed = nil
            StopClientFlightHeight(inst)
            local x, _y, z = inst.Transform:GetWorldPosition()
            inst.Transform:SetPosition(x, 0, z)
        end
    end
end

local function common_postinit(inst)
    inst.ghostbuild = "ghost_rimuru_playtest_build"
    inst.MiniMapEntity:SetIcon("rimuru_playtest.tex")
    inst:AddTag("rimuru")
    -- 捕食者是利姆鲁的先天能力；技能树只负责强化它。
    -- 放在 common_postinit 中，保证客户端也能立即生成右键动作。
    inst:AddTag("rimuru_can_devour")

    -- 萤火虫式暖光是真实世界光源，不改变整屏色阶。
    inst.entity:AddLight()
    inst.Light:SetFalloff(.45)
    inst.Light:SetIntensity(TUNING.RIMURU_NIGHTVISION_INTENSITY or .82)
    inst.Light:SetRadius(TUNING.RIMURU_NIGHTVISION_RADIUS or 24)
    inst.Light:SetColour(1, .68, .35)
    inst.Light:Enable(false)

    inst._rimuru_slime = net_bool(inst.GUID, "rimuru.slime", "rimuru_slime_dirty")
    inst._rimuru_skill_mask = net_uint(inst.GUID, "rimuru.skill_mask", "rimuru_skills_dirty")
    -- 第三个参数是客户端收到 push 时触发的本地事件名。此前省略后
    -- 监听了错误的下划线名字，洞穴独立客户端因而收不到吞噬动画。
    inst._rimuru_devour_fx = net_event(inst.GUID, "rimuru.devour_fx", "rimuru_devour_fx")
    -- 持久递增序号作为洞穴客户端的第二条动画同步通道。即使瞬时
    -- net_event 与视觉附件重建发生在同一帧，dirty 事件也会排队补播。
    inst._rimuru_devour_anim_seq = net_byte(inst.GUID, "rimuru.devour_anim_seq", "rimuru_devour_anim_dirty")
    inst._rimuru_open_guide = net_event(inst.GUID, "rimuru.open_guide", "rimuru_open_guide")
    inst._rimuru_flight_samples = net_ushortint(inst.GUID, "rimuru.flight_samples", "rimuru_abilities_dirty")
    inst._rimuru_flight_active = net_bool(inst.GUID, "rimuru.flight_active", "rimuru_flight_dirty")
    inst._rimuru_move_speed = net_float(inst.GUID, "rimuru.move_speed", "rimuru_stats_dirty")
    inst._rimuru_destiny_lucky_samples = net_ushortint(inst.GUID, "rimuru.destiny_lucky_samples", "rimuru_destiny_dirty")
    inst._rimuru_destiny_krampus_samples = net_ushortint(inst.GUID, "rimuru.destiny_krampus_samples", "rimuru_destiny_dirty")
    inst._rimuru_destiny_unlocked = net_bool(inst.GUID, "rimuru.destiny_unlocked", "rimuru_destiny_dirty")
    inst._rimuru_destiny_luck = net_float(inst.GUID, "rimuru.destiny_luck", "rimuru_destiny_dirty")
    inst._rimuru_destiny_total_luck = net_float(inst.GUID, "rimuru.destiny_total_luck", "rimuru_destiny_dirty")
    inst._rimuru_destiny_naughtiness = net_ushortint(inst.GUID, "rimuru.destiny_naughtiness", "rimuru_destiny_dirty")
    inst._rimuru_destiny_threshold = net_ushortint(inst.GUID, "rimuru.destiny_threshold", "rimuru_destiny_dirty")
    inst._rimuru_destiny_available = net_bool(inst.GUID, "rimuru.destiny_available", "rimuru_destiny_dirty")
    inst._rimuru_healing_value = net_ushortint(inst.GUID, "rimuru.healing_value", "rimuru_abilities_dirty")
    inst._rimuru_regen_level = net_byte(inst.GUID, "rimuru.regen_level", "rimuru_abilities_dirty")
    inst._rimuru_creatures_devoured = net_ushortint(inst.GUID, "rimuru.creatures_devoured", "rimuru_abilities_dirty")
    inst._rimuru_stomach_capacity = net_byte(inst.GUID, "rimuru.stomach_capacity", "rimuru_stomach_dirty")
    inst._rimuru_thermal_active = net_bool(inst.GUID, "rimuru.thermal_active", "rimuru_abilities_dirty")
    inst._rimuru_cold_tolerance = net_byte(inst.GUID, "rimuru.cold_tolerance", "rimuru_abilities_dirty")
    inst._rimuru_heat_tolerance = net_byte(inst.GUID, "rimuru.heat_tolerance", "rimuru_abilities_dirty")
    inst._rimuru_freeze_effect_blocked = net_bool(inst.GUID, "rimuru.freeze_effect_blocked", "rimuru_immunity_dirty")
    inst._rimuru_heat_effect_blocked = net_bool(inst.GUID, "rimuru.heat_effect_blocked", "rimuru_immunity_dirty")
    inst._rimuru_fire_effect_blocked = net_bool(inst.GUID, "rimuru.fire_effect_blocked", "rimuru_immunity_dirty")
    inst._rimuru_torch_samples = net_byte(inst.GUID, "rimuru.torch_samples", "rimuru_abilities_dirty")
    inst._rimuru_ice_samples = net_byte(inst.GUID, "rimuru.ice_samples", "rimuru_abilities_dirty")
    inst._rimuru_rabbit_samples = net_byte(inst.GUID, "rimuru.rabbit_samples", "rimuru_abilities_dirty")
    inst._rimuru_spider_web = net_bool(inst.GUID, "rimuru.spider_web", "rimuru_abilities_dirty")
    inst._rimuru_fast_harvest = net_bool(inst.GUID, "rimuru.fast_harvest", "rimuru_abilities_dirty")
    inst._rimuru_bio_armor_level = net_byte(inst.GUID, "rimuru.bio_armor_level", "rimuru_abilities_dirty")
    inst._rimuru_food_samples = net_ushortint(inst.GUID, "rimuru.food_samples", "rimuru_abilities_dirty")
    inst._rimuru_meat_samples = net_ushortint(inst.GUID, "rimuru.meat_samples", "rimuru_abilities_dirty")
    inst._rimuru_dish_samples = net_ushortint(inst.GUID, "rimuru.dish_samples", "rimuru_abilities_dirty")
    inst._rimuru_water_samples = net_byte(inst.GUID, "rimuru.water_samples", "rimuru_abilities_dirty")
    inst._rimuru_electric_samples = net_byte(inst.GUID, "rimuru.electric_samples", "rimuru_abilities_dirty")
    inst._rimuru_magic = net_ushortint(inst.GUID, "rimuru.magic", "rimuru_magic_dirty")
    inst._rimuru_max_magic = net_ushortint(inst.GUID, "rimuru.max_magic", "rimuru_magic_dirty")
    inst._rimuru_magic_unlock_mask = net_uint(inst.GUID, "rimuru.magic_unlock_mask", "rimuru_abilities_dirty")
    inst._rimuru_oath_roster_count = net_tinybyte(inst.GUID, "rimuru.oath_roster_count", "rimuru_oath_dirty")
    inst._rimuru_oath_active_count = net_tinybyte(inst.GUID, "rimuru.oath_active_count", "rimuru_oath_dirty")
    inst._rimuru_oath_sacrifice = net_ushortint(inst.GUID, "rimuru.oath_sacrifice", "rimuru_oath_dirty")
    inst._rimuru_proxy_active = net_bool(inst.GUID, "rimuru.proxy_active", "rimuru_abilities_dirty")
    inst._rimuru_proxy_attack_seq = net_byte(inst.GUID, "rimuru.proxy_attack_seq", "rimuru_proxy_attack_dirty")
    inst._rimuru_aura_active = net_bool(inst.GUID, "rimuru.aura_active", "rimuru_abilities_dirty")
    inst._rimuru_thought_active = net_bool(inst.GUID, "rimuru.thought_active", "rimuru_abilities_dirty")
    inst._rimuru_megiddo_active = net_bool(inst.GUID, "rimuru.megiddo_active", "rimuru_abilities_dirty")
    inst._rimuru_aura_tier = net_byte(inst.GUID, "rimuru.aura_tier", "rimuru_abilities_dirty")
    inst._rimuru_current_health = net_ushortint(inst.GUID, "rimuru.current_health", "rimuru_stats_dirty")
    inst._rimuru_max_health = net_ushortint(inst.GUID, "rimuru.max_health", "rimuru_stats_dirty")
    inst._rimuru_current_hunger = net_ushortint(inst.GUID, "rimuru.current_hunger", "rimuru_stats_dirty")
    inst._rimuru_max_hunger = net_ushortint(inst.GUID, "rimuru.max_hunger", "rimuru_stats_dirty")
    inst._rimuru_current_sanity = net_ushortint(inst.GUID, "rimuru.current_sanity", "rimuru_stats_dirty")
    inst._rimuru_max_sanity = net_ushortint(inst.GUID, "rimuru.max_sanity", "rimuru_stats_dirty")
    inst._rimuru_attack_damage = net_ushortint(inst.GUID, "rimuru.attack_damage", "rimuru_stats_dirty")
    inst._rimuru_equipment_reduction = net_byte(inst.GUID, "rimuru.equipment_reduction", "rimuru_stats_dirty")
    inst._rimuru_mimic_kills = net_ushortint(inst.GUID, "rimuru.mimic_kills", "rimuru_abilities_dirty")
    inst._rimuru_mimic_unlocked = net_bool(inst.GUID, "rimuru.mimic_unlocked", "rimuru_abilities_dirty")
    inst._rimuru_awakened_demon_lord = net_bool(inst.GUID,
        "rimuru.awakened_demon_lord", "rimuru_abilities_dirty")
    inst._rimuru_mimic_mask = net_uint(inst.GUID, "rimuru.mimic_mask", "rimuru_abilities_dirty")
    inst._rimuru_spider_mimic = net_bool(inst.GUID, "rimuru.spider_mimic", "rimuru_abilities_dirty")
    inst._rimuru_mimic_spider_active = net_bool(inst.GUID, "rimuru.mimic_spider_active", "rimuru_mimic_dirty")
    inst._rimuru_mole_mimic = net_bool(inst.GUID, "rimuru.mole_mimic", "rimuru_abilities_dirty")
    inst._rimuru_rabbit_mimic = net_bool(inst.GUID, "rimuru.rabbit_mimic", "rimuru_abilities_dirty")
    -- 拟态表目前有 23 种。net_tinybyte 只能保存 0..7，选择蜜蜂及其
    -- 后方形态时会触发 "Net partial byte out of range"，继而破坏整个
    -- 客户端网络流（表现为拟态透明及生物右键文字错位）。必须用 byte。
    inst._rimuru_mimic_form_id = net_byte(inst.GUID, "rimuru.mimic_form_id", "rimuru_mimic_dirty")
    inst._rimuru_work_seq = net_byte(inst.GUID, "rimuru.work_seq", "rimuru_work_dirty")
    inst._rimuru_boss_skill_seq = net_byte(inst.GUID, "rimuru.boss_skill_seq", "rimuru_boss_skill_dirty")
    inst._rimuru_boss_secondary_skill_seq = net_byte(inst.GUID, "rimuru.boss_secondary_skill_seq", "rimuru_boss_secondary_skill_dirty")
    inst._rimuru_boss_attack_seq = net_byte(inst.GUID, "rimuru.boss_attack_seq", "rimuru_boss_attack_dirty")
    inst._rimuru_mimic_flavor_index = net_byte(inst.GUID, "rimuru.mimic_flavor_index", "rimuru_mimic_flavor_index_dirty")
    inst._rimuru_mimic_flavor_seq = net_byte(inst.GUID, "rimuru.mimic_flavor_seq", "rimuru_mimic_flavor_dirty")
    inst._rimuru_boss_extra_index = net_byte(inst.GUID, "rimuru.boss_extra_index", "rimuru_boss_extra_index_dirty")
    inst._rimuru_boss_extra_seq = net_byte(inst.GUID, "rimuru.boss_extra_seq", "rimuru_boss_extra_dirty")
    inst._rimuru_nightvision_active = net_bool(inst.GUID, "rimuru.nightvision_active", "rimuru_nightvision_dirty")
    FlightArt.Install(inst, TUNING.RIMURU_ART_STYLE == "newart" and "rimuru_newart" or "wilson",
        TUNING.RIMURU_ART_STYLE == "newart" and "rimuru_newart" or "rimuru_playtest")
    inst:ListenForEvent("rimuru_flight_dirty", RefreshFlightPresentation)
    inst:ListenForEvent("rimuru_slime_dirty", RefreshSlimePresentation)
    inst:ListenForEvent("rimuru_mimic_dirty", function()
        RefreshMimicPresentation(inst)
        RefreshFlightPresentation(inst)
    end)
    inst:ListenForEvent("rimuru_abilities_dirty", RefreshAuraPresentation)
    inst:ListenForEvent("rimuru_abilities_dirty", RefreshProxyPresentation)
    inst:ListenForEvent("rimuru_abilities_dirty", RefreshSpiderWebMovement)
    inst:ListenForEvent("rimuru_aura_visual_dirty", RefreshAuraPresentation)
    inst:ListenForEvent("rimuru_proxy_attack_dirty", PlayProxyAttackPresentation)
    inst:ListenForEvent("rimuru_work_dirty", PlayMimicWorkPresentation)
    inst:ListenForEvent("rimuru_boss_skill_dirty", PlayBossSkillPresentation)
    inst:ListenForEvent("rimuru_boss_secondary_skill_dirty", function(player)
        PlayBossSkillPresentation(player, true)
    end)
    inst:ListenForEvent("rimuru_boss_attack_dirty", PlayBossAttackPresentation)
    inst:ListenForEvent("rimuru_mimic_flavor_dirty", PlayMimicFlavorPresentation)
    inst:ListenForEvent("rimuru_boss_extra_dirty", PlayBossExtraPresentation)
    inst:ListenForEvent("rimuru_nightvision_dirty", RefreshNightVisionLight)
    inst:ListenForEvent("rimuru_immunity_dirty", RefreshImmunityPresentation)
    inst:WatchWorldState("isnight", RefreshNightVisionLight)
    inst:ListenForEvent("rimuru_devour_fx", PlaySlimeDevour)
    inst:ListenForEvent("rimuru_devour_anim_dirty", PlaySlimeDevour)
    -- 房主的服务端实体不会依赖 net_event 回送本机，单独监听本地表现事件。
    inst:ListenForEvent("rimuru_devour_visual", PlaySlimeDevour)
    inst:DoTaskInTime(0, RefreshSlimePresentation)
    inst:DoTaskInTime(0, RefreshMimicPresentation)
    inst:DoTaskInTime(0, RefreshAuraPresentation)
    inst:DoTaskInTime(0, RefreshProxyPresentation)
    inst:DoTaskInTime(0, RefreshSpiderWebMovement)
    inst:DoTaskInTime(0, RefreshNightVisionLight)
    -- Vanilla ghost and electrocute states can disable Light without changing
    -- the night-vision netvar. Reconcile the actual light with the saved state.
    inst:DoPeriodicTask(.25, function(player)
        RefreshNightVisionLight(player)
    end)
    inst:DoTaskInTime(0, RefreshImmunityPresentation)
end
local function master_postinit(inst)
    ArtStyle.Install(inst, TUNING.RIMURU_ART_STYLE)
    inst.soundsname = "wilson"
    -- Older equipment-slot mods may replace the inventory constructor without
    -- initializing this vanilla modifier list. Bishop lightning calls
    -- Inventory:IsInsulated before combat, so a nil list crashes the shard.
    local inventory = inst.components.inventory
    if inventory ~= nil and inventory.isexternallyinsulated == nil then
        inventory.isexternallyinsulated = SourceModifierList(inst, false, SourceModifierList.boolean)
    end
    inst.components.health:SetMaxHealth(TUNING.RIMURU_PLAYTEST_HEALTH)
    -- Dynamic Predator-II health must survive reconnects and shard migration.
    -- Older saves did not persist maxhealth, so retain the raw saved current
    -- value before vanilla clamps it to the freshly spawned 200-point maximum.
    inst.components.health.save_maxhealth = true
    local old_health_onload = inst.components.health.OnLoad
    inst.components.health.OnLoad = function(health, data)
        if data ~= nil and data.health ~= nil then
            inst._rimuru_pending_saved_health = data.health
        end
        old_health_onload(health, data)
    end
    inst.components.hunger:SetMax(TUNING.RIMURU_PLAYTEST_HUNGER)
    inst.components.sanity:SetMax(TUNING.RIMURU_PLAYTEST_SANITY)
    local sanity = inst.components.sanity
    local old_sanity_delta = sanity.DoDelta
    sanity.DoDelta = function(component, amount, ...)
        if amount ~= nil and amount < 0 and SkillState.Has(inst, "rimuru_skill_sage_5") then
            amount = amount * .5
        end
        return old_sanity_delta(component, amount, ...)
    end
    local old_sanity_percent = sanity.SetPercent
    sanity.SetPercent = function(component, percent, ...)
        if percent ~= nil and percent < component:GetPercent()
            and SkillState.Has(inst, "rimuru_skill_sage_5") then
            percent = component:GetPercent() - (component:GetPercent() - percent) * .5
        end
        return old_sanity_percent(component, percent, ...)
    end
    inst.components.hunger.hungerrate = TUNING.WILSON_HUNGER_RATE * 1.5
    inst:AddComponent("rimuru_battleaura")
    -- 利姆鲁本体是史莱姆：受到伤害仍正常结算，但不会被普通受击
    -- 事件打断当前动作，也不会在冰面累积滑倒值。
    inst:AddTag("rimuru_superarmor")
    if inst.components.slipperyfeet ~= nil then
        inst:RemoveComponent("slipperyfeet")
    end

    -- 魔王之胃会把食物中的有害精神成分一并解析。这里只钳制
    -- 食物带来的负理智，正理智、饥饿和生命效果仍按原版结算。
    if inst.components.eater ~= nil then
        local old_stats_mod = inst.components.eater.custom_stats_mod_fn
        inst.components.eater.custom_stats_mod_fn = function(eater, health, hunger, sanity, food, feeder)
            if old_stats_mod ~= nil then
                health, hunger, sanity = old_stats_mod(eater, health, hunger, sanity, food, feeder)
            end
            return health, hunger, math.max(0, sanity or 0)
        end
    end
    inst.starting_inventory = { "rimuru_stomach_space", "rimuru_sword", "rimuru_sage_guide" }

    inst:AddComponent("rimuru_abilitybook")
    inst:AddComponent("rimuru_oathbook")
    inst:AddComponent("rimuru_oath_vault")
    inst:AddComponent("rimuru_devourer")

    -- 形态战斗规则：只有在安全表中声明了攻击动画与伤害的拟态才可
    -- 攻击。普通拟态默认造成原生生物两倍伤害，Boss定义显式使用
    -- 一倍原版伤害；史莱姆始终不能攻击。
    local combat = inst.components.combat
    if combat ~= nil then
        local old_get_weapon = combat.GetWeapon
        local old_do_attack = combat.DoAttack
        combat.GetWeapon = function(self, ...)
            local book = self.inst.components.rimuru_abilitybook
            local form_def = book ~= nil and MIMIC_DEFS.by_id[book.mimic_form] or nil
            if form_def ~= nil then
                return nil
            end
            return old_get_weapon(self, ...)
        end
        combat.DoAttack = function(self, target_override, weapon, projectile, stimuli, instancemult, ...)
            local book = self.inst.components.rimuru_abilitybook
            local devourer = self.inst.components.rimuru_devourer
            local form = book ~= nil and book.mimic_form or "human"
            local form_def = MIMIC_DEFS.by_id[form]
            if (devourer ~= nil and devourer:IsSlimeMode())
                or (form_def ~= nil and not form_def.can_attack) then
                if self.inst.components.talker ~= nil
                    and (self.inst._rimuru_last_form_warning == nil
                        or GetTime() - self.inst._rimuru_last_form_warning > 2) then
                    self.inst._rimuru_last_form_warning = GetTime()
                    self.inst.components.talker:Say(L("我必须在人形态下才能攻击。"))
                end
                return false
            end
            if form_def ~= nil then
                weapon = nil
                local damage = form_def.damage() * (form_def.damage_multiplier or 2)
                if form_def.is_boss and book ~= nil then damage = damage + book.magic / 10 end
                self:SetDefaultDamage(damage)
            end
            local target = target_override or self.target
            local result = old_do_attack(self, target_override, weapon, projectile, stimuli, instancemult, ...)
            -- Boss secondary effects belong to a real basic attack only.
            -- Listening to every onhitother event made skill damage re-enter
            -- this path; Dragonfly's added GetAttacked then recursed to death.
            if form_def ~= nil and form_def.is_boss and book ~= nil
                and target ~= nil and target:IsValid() then
                book:HandleBossMimicAttack(target)
            end
            return result
        end
    end

    -- 兼容在初始道具加入前已经创建的测试存档；锦囊只在首次发放时
    -- 自动打开一次，之后由玩家右键物品自行阅读。
    inst:DoTaskInTime(1, function()
        local abilitybook = inst.components.rimuru_abilitybook
        if inst:IsValid()
            and inst.components.inventory ~= nil
            and abilitybook ~= nil
            and not abilitybook.stomach_granted then
            local existing = inst.components.inventory:FindItem(function(item)
                return item.prefab == "rimuru_stomach_space"
            end)
            if existing == nil then
                inst.components.inventory:GiveItem(SpawnPrefab("rimuru_stomach_space"))
            end
            abilitybook.stomach_granted = true
            abilitybook:RefreshSkillEffects()
        end
        if inst:IsValid()
            and inst.components.inventory ~= nil
            and abilitybook ~= nil
            and not abilitybook.guide_granted then
            local existing = inst.components.inventory:FindItem(function(item)
                return item.prefab == "rimuru_sage_guide"
            end)
            if existing == nil then
                inst.components.inventory:GiveItem(SpawnPrefab("rimuru_sage_guide"))
            end
            abilitybook.guide_granted = true
            if inst._rimuru_open_guide ~= nil then
                inst:DoTaskInTime(1, function()
                    if inst:IsValid() then inst._rimuru_open_guide:push() end
                end)
            end
        end
    end)
end
return MakePlayerCharacter(
    "rimuru_playtest",
    { "rimuru_stomach_space", "rimuru_sword", "rimuru_sword_light", "rimuru_mimic_spider", "rimuru_mimic_twoface", "rimuru_mimic_sixface", "rimuru_sage_guide", "rimuru_storm_cloud_fx", "lightning", "electricchargedfx", "fireball_hit_fx", "deerclops_icespike_fx", "deerclops_icelance_ping_fx", "deerclops_impact_circle_fx", "bearger_swipe_fx", "groundpound_fx", "groundpoundring_fx", "attackfire_fx", "tauntfire_fx", "vomitfire_fx", "firesplash_fx", "firering_fx", "rimuru_tornado" },
    assets,
    common_postinit,
    master_postinit,
    { "rimuru_stomach_space", "rimuru_sword", "rimuru_sage_guide" }
)
