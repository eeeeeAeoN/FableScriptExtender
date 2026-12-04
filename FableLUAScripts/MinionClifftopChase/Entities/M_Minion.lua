-- M_Minion.lua
-- Entity script for M_Minion in Q_MinionClifftopChase
-- Ported from NScript::CQ_MinionClifftopChaseScript::CM_Minion

function Main(quest, me)
    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 20.0) then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:CreateCreature("CREATURE_MINION_WARDOG", me:GetPos(), "MinionAttackingGuard", true)
    quest:RemoveThing(me, false, true)
end
