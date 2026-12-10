local function IsMoving(owner)
    if owner.sg ~= nil and owner.sg:HasStateTag("moving") then return true end
    if owner.Physics ~= nil then
        local x, _, z = owner.Physics:GetMotorVel()
        return x * x + z * z > .01
    end
    return false
end

local FORM_DATA = require("rimuru_mimic_defs").by_id

local function RefreshPigArmSymbols(inst)
    if inst._form == "pigman" or inst._form == "merm" or inst._form == "bunnyman" then
        -- Native SGpig hides ARM_carry_up (not ARM_carry).  Keep both aliases
        -- hidden because the detached presentation has no creature stategraph
        -- to repeat this after animation transitions.
        inst.AnimState:Hide("ARM_carry")
        inst.AnimState:Hide("ARM_carry_up")
        inst.AnimState:Show("ARM_normal")
    end
end

local function Update(inst)
    local owner = inst._owner
    if owner == nil or not owner:IsValid() or inst._form == nil then
        inst:Remove()
        return
    end
    local data = FORM_DATA[inst._form]
    if inst._forced_anim_names ~= nil then
        local current = nil
        for anim in pairs(inst._forced_anim_names) do
            if inst.AnimState:IsCurrentAnimation(anim) then
                current = anim
                break
            end
        end
        if current ~= nil and (current ~= inst._forced_final_anim
            or not inst.AnimState:AnimDone()) then
            return
        end
        inst._forced_anim_names = nil
        inst._forced_final_anim = nil
        inst._anim = nil
    end
    local attacking = owner.sg ~= nil and owner.sg:HasStateTag("attack")
    local working = owner.sg ~= nil and data.work_actions ~= nil
        and owner.sg:HasStateTag("working")
    local anim = (attacking or working) and data.attack or IsMoving(owner) and data.move or data.idle
    anim = anim or data.idle
    if anim ~= inst._anim then
        inst._anim = anim
        inst.AnimState:PlayAnimation(anim, not (attacking or working))
        RefreshPigArmSymbols(inst)
    elseif (attacking or working) and inst.AnimState:AnimDone() then
        inst._anim = nil
    end
end

local function PlayWork(inst)
    local data = FORM_DATA[inst._form]
    if data == nil or data.work_actions == nil or data.attack == nil then return end
    inst._forced_anim_names = { [data.attack] = true }
    inst._forced_final_anim = data.attack
    inst._anim = data.attack
    inst.AnimState:PlayAnimation(data.attack, false)
    RefreshPigArmSymbols(inst)
end

local function PlayBossSkill(inst, secondary)
    local data = FORM_DATA[inst._form]
    if data ~= nil and data.is_boss then
        local sequence = secondary and data.special2_sequence or data.special_sequence
        if sequence == nil then
            sequence = { secondary and (data.special2 or data.special or data.attack)
                or data.special or data.attack }
        end
        inst._forced_anim_names = {}
        for _, anim in ipairs(sequence) do
            inst._forced_anim_names[anim] = true
        end
        inst._forced_final_anim = sequence[#sequence]
        inst._anim = sequence[1]
        inst.AnimState:PlayAnimation(sequence[1], false)
        for index = 2, #sequence do
            inst.AnimState:PushAnimation(sequence[index], false)
        end
    end
end

local function PlayBossAttack(inst)
    local data = FORM_DATA[inst._form]
    if data ~= nil and data.is_boss then
        inst._forced_anim_names = { [data.attack] = true }
        inst._forced_final_anim = data.attack
        inst._anim = data.attack
        inst.AnimState:PlayAnimation(data.attack, false)
    end
end

local function PlayFlavor(inst, index)
    local data = FORM_DATA[inst._form]
    local sequences = data ~= nil and data.flavor_sequences or nil
    local sequence = sequences ~= nil and sequences[index] or nil
    if sequence == nil then return end
    inst._forced_anim_names = {}
    for _, anim in ipairs(sequence) do inst._forced_anim_names[anim] = true end
    inst._forced_final_anim = sequence[#sequence]
    inst._anim = sequence[1]
    inst.AnimState:PlayAnimation(sequence[1], false)
    for i = 2, #sequence do inst.AnimState:PushAnimation(sequence[i], false) end
end

local function PlayBossExtra(inst, index)
    local data = FORM_DATA[inst._form]
    local skill = data ~= nil and data.extra_skills ~= nil and data.extra_skills[index] or nil
    local sequence = skill ~= nil and skill.sequence or nil
    if sequence == nil then return end
    inst._forced_anim_names = {}
    for _, anim in ipairs(sequence) do inst._forced_anim_names[anim] = true end
    inst._forced_final_anim = sequence[#sequence]
    inst._anim = sequence[1]
    inst.AnimState:PlayAnimation(sequence[1], false)
    for i = 2, #sequence do inst.AnimState:PushAnimation(sequence[i], false) end
end

local function SetOwner(inst, owner, form)
    local data = FORM_DATA[form]
    if data == nil then
        inst:Remove()
        return
    end
    inst._owner = owner
    inst._form = form
    inst.AnimState:SetBank(data.bank)
    inst.AnimState:SetBuild(data.build)
    -- Pig-like native stategraphs hide the unused carrying arm.  The mimic
    -- visual has no creature stategraph, so make the same presentation choice
    -- explicitly or both arm sets are drawn at once.
    if form == "pigman" or form == "merm" or form == "bunnyman" then
        RefreshPigArmSymbols(inst)
    end
    inst.AnimState:PlayAnimation(data.idle, true)
    local scale = data.scale or 1
    inst.Transform:SetScale(scale, scale, scale)
    inst.entity:SetParent(owner.entity)
    inst.Transform:SetPosition(0, 0, 0)
    inst:DoPeriodicTask(.05, Update)
    Update(inst)
end

local function MakeFn(facing)
return function()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    if facing == 2 then
        inst.Transform:SetTwoFaced()
    elseif facing == 6 then
        inst.Transform:SetSixFaced()
    else
        inst.Transform:SetFourFaced()
    end
    inst.AnimState:SetFinalOffset(4)
    inst:AddTag("FX")
    inst:AddTag("NOCLICK")
    inst.persists = false
    inst.SetOwner = SetOwner
    inst.PlayBossSkill = PlayBossSkill
    inst.PlayWork = PlayWork
    inst.PlayBossAttack = PlayBossAttack
    inst.PlayFlavor = PlayFlavor
    inst.PlayBossExtra = PlayBossExtra
    return inst
end
end

return Prefab("rimuru_mimic_spider", MakeFn(4)),
    Prefab("rimuru_mimic_twoface", MakeFn(2)),
    Prefab("rimuru_mimic_sixface", MakeFn(6))
