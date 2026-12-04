-- PrisonRaceWinningPostGuard.lua
-- Entity script for PrisonRaceWinningPostGuard in Q_PrisonRace
-- Ported from NScript::CQ_PrisonRaceScript::CPrisonRaceWinningPostGuard

local SCRIPT_AI_PRIORITY_HIGHEST = 5

function Main(quest, me)
    local S = PrisonRaceState
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:EntitySheatheWeapons(me, false)
    local guardPos = quest:GetNearestWithScriptName(me, "GuardPosition")
    if guardPos and not guardPos:IsNull() and guardPos:IsAlive() then
        quest:EntityTeleportToThing(me, guardPos)
        quest:EntitySetFacingAngle(me, guardPos:GetAngleXY(), true)
    end

    while not S.HeroWonRace do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    me:PlayAnimation("ST_SALUTE", false, false, true)
    while me:IsPerformingScriptTask() do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    while me:IsAlive() and quest:NewScriptFrame(me) do end
    me:ReleaseControl()
end
