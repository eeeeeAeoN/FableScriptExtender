-- BanditAttacker.lua
-- Entity script for BanditAttacker in Q_BreakSiege
-- Ported from NScript::CQ_BreakSiegeScript::CBanditAttacker

local SCRIPT_AI_PRIORITY_HIGH     = 4
local ENTITY_MOVE_RUN             = 1
local BS_BANDIT_AWARENESS_RANGE   = 3.0

function Init(quest, me)
    quest:EntitySetAsDisplayingEmoteIcon(me, false)
end

function Main(quest, me)
    local S = BreakSiegeState
    if not me:IsAlive() then return end

    while not S.HeroLetInTown do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
    while not S.StartSecondWave do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGH) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:SetCombatNearbyBreakOffRange(me, BS_BANDIT_AWARENESS_RANGE)
    local prisoner = quest:GetThingWithScriptName("ImprisonedBanditLeader")

    while not S.BanditLeaderFree and prisoner and not prisoner:IsNull() and prisoner:IsAlive()
          and quest:IsDistanceBetweenThingsOver(me, prisoner, 5.0) do
        if not me:IsPerformingScriptTask() then
            me:MoveToThing(prisoner, 0.0, ENTITY_MOVE_RUN)
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    S.BanditLeaderFree = true
    me:ReleaseControl()

    if prisoner and not prisoner:IsNull() and prisoner:IsAlive() then
        quest:EntityFollowThing(me, prisoner, 1.0, true)
    end

    while me:IsAlive() and quest:NewScriptFrame(me) do end
end
