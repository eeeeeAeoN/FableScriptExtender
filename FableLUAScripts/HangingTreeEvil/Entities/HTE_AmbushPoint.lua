-- HTE_AmbushPoint.lua
-- Entity script for HTE_AmbushPoint in Q_HangingTreeEvil
-- Ported from NScript::CQ_HangingTreeEvilScript::CHTE_AmbushPoint

function Main(quest, me)
    local S = HangingTreeEvilState
    if not me:IsAlive() then return end

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 35.0) then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local pos       = me:GetPos()
    local enemyType = me:GetDataString()
    S.SpawnEnemies(quest, pos, enemyType, 2)
    S.SpawnEnemies(quest, pos, "CREATURE_BS_GUARD_CROSSBOW", 1)
    quest:RemoveThing(me, false, true)
end
