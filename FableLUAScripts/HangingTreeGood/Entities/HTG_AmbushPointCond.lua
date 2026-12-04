-- HTG_AmbushPointCond.lua
-- Entity script for HTG_AmbushPointCond in Q_HangingTreeGood
-- Ported from NScript::CQ_HangingTreeGoodScript::CHTG_AmbushPointCond

function Main(quest, me)
    local S = HangingTreeGoodState
    if not me:IsAlive() then return end

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 6.0) then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local twin = quest:GetNearestWithScriptName(me, "HTG_AmbushPointCond")
    if twin and not twin:IsNull() and twin:IsAlive() then
        while quest:IsCameraPosOnScreen(twin:GetPos()) do
            if not me:IsAlive() or not twin:IsAlive() or not quest:NewScriptFrame(me) then return end
        end
        quest:Pause(1.0)
        if twin:IsAlive() then
            S.SpawnEnemies(quest, twin:GetPos(), twin:GetDataString(), 4)
            quest:RemoveThing(twin, false, true)
        end
    end

    if me:IsAlive() then
        quest:RemoveThing(me, false, true)
    end
end
