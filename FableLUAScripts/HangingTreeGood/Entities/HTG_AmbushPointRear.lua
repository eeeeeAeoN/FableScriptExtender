-- HTG_AmbushPointRear.lua
-- Entity script for HTG_AmbushPointRear in Q_HangingTreeGood
-- Ported from NScript::CQ_HangingTreeGoodScript::CHTG_AmbushPointRear

function Main(quest, me)
    local S = HangingTreeGoodState
    if not me:IsAlive() then return end

    while true do
        while not (S.Leader and not S.Leader:IsNull() and S.Leader:IsAlive()
                   and quest:IsDistanceBetweenThingsUnder(me, S.Leader, 15.0)) do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
        end

        while not (S.Leader and not S.Leader:IsNull() and S.Leader:IsAlive()
                   and quest:IsDistanceBetweenThingsOver(me, S.Leader, 20.0)) do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
        end

        while quest:IsCameraPosOnScreen(me:GetPos()) do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
        end

        quest:Pause(1.0)
        if me:IsAlive() and not quest:IsCameraPosOnScreen(me:GetPos()) then
            S.SpawnEnemies(quest, me:GetPos(), me:GetDataString(), 4)
            return
        end

        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
end
