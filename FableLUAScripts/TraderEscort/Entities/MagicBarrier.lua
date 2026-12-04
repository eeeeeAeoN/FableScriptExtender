-- MagicBarrier.lua
-- Entity script for MagicBarrier in Darkwood (TraderEscort)
-- Port of NScript::CQ_TraderEscortScript::CMagicBarrier

local function GetBarrierTransform(barrierLoc, fallbackMe)
    if barrierLoc and not barrierLoc:IsNull() then
        return barrierLoc:GetPos(), barrierLoc:GetAngleXY()
    end
    return fallbackMe:GetPos(), 0.0
end

local function SpawnForcefields(quest, barrierLoc, fallbackMe)
    local pos, angle = GetBarrierTransform(barrierLoc, fallbackMe)
    local ff1 = quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_01", pos, angle, false, false)
    local ff2 = quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_02", pos, angle, false, false)
    return ff1, ff2
end

function Init(quest, me)
    quest:EntitySetAsDrawable(me, false)
end

function Main(quest, me)
    local barrierLoc = quest:GetThingWithScriptName("BarrierFX")
    local ff1, ff2 = SpawnForcefields(quest, barrierLoc, me)

    while not quest:GetStateBool("TradersShouldBeScared") do
        if not quest:NewScriptFrame(me) then return end
        if (not ff1 or not ff1:IsAlive()) and (not ff2 or not ff2:IsAlive()) then
            ff1, ff2 = SpawnForcefields(quest, barrierLoc, me)
        end
    end

    local _rockTroll = quest:GetThingWithScriptName("DarkwoodRockTroll")

    while quest:GetStateBool("TradersShouldBeScared") do
        if not quest:NewScriptFrame(me) then return end
        if (not ff1 or not ff1:IsAlive()) and (not ff2 or not ff2:IsAlive()) then
            ff1, ff2 = SpawnForcefields(quest, barrierLoc, me)
        end
    end

    if ff1 and not ff1:IsNull() then
        quest:RemoveThing(ff1, false, true)
    end
    if ff2 and not ff2:IsNull() then
        quest:RemoveThing(ff2, false, true)
    end

    local pos, angle = GetBarrierTransform(barrierLoc, me)
    quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_01_OFF", pos, angle, false, false)
    quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_02_OFF", pos, angle, false, false)

    quest:RemoveThing(me, false, true)
end
