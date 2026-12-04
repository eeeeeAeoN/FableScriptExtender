-- HTG_AmbushPoint.lua
-- Entity script for HTG_AmbushPoint in Q_HangingTreeGood
-- Ported from NScript::CQ_HangingTreeGoodScript::CHTG_AmbushPoint

function Main(quest, me)
    local S = HangingTreeGoodState
    if not me:IsAlive() then return end

    while true do
        local leader = S.Leader
        if leader and not leader:IsNull() and leader:IsAlive()
           and quest:IsDistanceBetweenThingsUnder(me, leader, 15.0) then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    S.SpawnEnemies(quest, me:GetPos(), me:GetDataString(), 4)
    quest:Pause(0.5)
    quest:RemoveThing(me, false, true)
end
