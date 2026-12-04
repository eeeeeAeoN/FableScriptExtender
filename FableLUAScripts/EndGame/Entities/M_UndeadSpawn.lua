-- M_UndeadSpawn.lua
-- Entity script for M_UndeadSpawn in Q_EndGame
-- Ported from NScript::CQ_EndGameScript::CM_UndeadSpawn

function Main(quest, me)
    local S = EndGameState
    quest:CreatureGeneratorSetGeneratedCreatureScriptName(me, "GatewayUndead")
    quest:SetCreatureGeneratorEnabled(me, true)

    while S.UndeadBar < S.ENDGAME_UPPER_BAR_LIMIT do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:RemoveThing(me, false, true)
end
