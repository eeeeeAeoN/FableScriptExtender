-- ChunkCollectionIndicator.lua
-- Entity script for ChunkCollectionIndicator in Q_AwakeningTheOracle
-- Ported from NScript::CQ_AwakeningTheOracleScript::CChunkCollectionIndicator

function Main(quest, me)
    local S = AwakeningTheOracleState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    quest:DisplayQuestInfo(true)
    local barID = quest:AddQuestInfoCounter("HUD_EXPR_TABLET_Y", 4, 1.0)

    while me:IsAlive() and quest:NewScriptFrame(me) do
        quest:UpdateQuestInfoCounter(barID, S.TabletsCollected, -1)
    end

    quest:RemoveQuestInfoElement(barID)
end
