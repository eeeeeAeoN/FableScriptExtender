-- M_HeroInsideHouse entity script (ported from NScript::CV_HauntedHouseScript::CM_HeroInsideHouse)

local function SendBodyguardsToTheRightPlace(quest, tp1Name, tp2Name)
    local bodyguards = quest:GetAllThingsWithScriptName("BodyGuard")
    if #bodyguards == 1 then
        local tp1 = quest:GetThingWithScriptName(tp1Name)
        if tp1 and not tp1:IsNull() and bodyguards[1] and not bodyguards[1]:IsNull() then
            quest:EntityTeleportToThing(bodyguards[1], tp1, false)
        end
    elseif #bodyguards == 2 then
        local tp1 = quest:GetThingWithScriptName(tp1Name)
        local tp2 = quest:GetThingWithScriptName(tp2Name)
        if tp1 and not tp1:IsNull() and bodyguards[1] and not bodyguards[1]:IsNull() then
            quest:EntityTeleportToThing(bodyguards[1], tp1, false)
        end
        if tp2 and not tp2:IsNull() and bodyguards[2] and not bodyguards[2]:IsNull() then
            quest:EntityTeleportToThing(bodyguards[2], tp2, false)
        end
    end
end

function Main(quest, me)
    local lockableDoor = quest:GetThingWithScriptName("DoorToLock")
    if lockableDoor and not lockableDoor:IsNull() then
        quest:OpenDoor(lockableDoor)
        quest:EntitySetAsDrawable(lockableDoor, false)
    end

    while not quest:IsDistanceBetweenThingsUnder(me, quest:GetHero(), 1.0) do
        if not quest:NewScriptFrame() then return end
    end

    local fxBarrier = quest:GetThingWithScriptName("BarrierHere")
    local forcefield1 = nil
    local forcefield2 = nil
    if fxBarrier and not fxBarrier:IsNull() then
        local pos = fxBarrier:GetPos()
        forcefield1 = quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_SMALL_01", pos, 0.0, false, false)
        forcefield2 = quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_SMALL_02", pos, 0.0, false, false)
    end

    quest:SetTeleportingAsActive(false)
    SendBodyguardsToTheRightPlace(quest, "HH_BGuard1", "HH_BGuard2")

    local physBarrierMkr = quest:GetThingWithScriptName("M_ThePhysBarrier")
    local physBarrier = nil
    if physBarrierMkr and not physBarrierMkr:IsNull() then
        physBarrier = quest:CreatePhysicalBarrier(8.0, physBarrierMkr:GetPos(), nil, "")
    end

    local hero = quest:GetHero()
    quest:PlayCutscene("CS_HAUNTED_DOORCLOSES", { HERO = hero }, {}, {}, true)

    local S = HauntedHouseState
    S.InHouse = true

    while not S.CellarDoorOpen do
        if not quest:NewScriptFrame() then return end
    end

    quest:SetTeleportingAsActive(true)
    if physBarrier and not physBarrier:IsNull() then
        quest:RemoveThing(physBarrier, false, true)
    end
    if lockableDoor and not lockableDoor:IsNull() then
        quest:RemoveThing(lockableDoor, false, true)
    end
    if forcefield1 and not forcefield1:IsNull() then
        quest:RemoveThing(forcefield1, false, true)
    end
    if forcefield2 and not forcefield2:IsNull() then
        quest:RemoveThing(forcefield2, false, true)
    end

    if fxBarrier and not fxBarrier:IsNull() then
        local pos = fxBarrier:GetPos()
        quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_SMALL_01_OFF", pos, 0.0, false, false)
        quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_SMALL_02_OFF", pos, 0.0, false, false)
    end
end
