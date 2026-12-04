-- PretendGuard.lua
-- Entity script for PretendGuard in Q_AwakeningTheOracle
-- Ported from NScript::CQ_AwakeningTheOracleScript::CPretendGuard

local SCRIPT_AI_PRIORITY_HIGHEST = 5

function Main(quest, me)
    local S = AwakeningTheOracleState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    if S.PlayedOpeningNecroCS then
        quest:RemoveThing(me, false, true)
        return
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while me:IsAlive() and quest:NewScriptFrame(me) do
    end

    me:ReleaseControl()
end
