-- M_NotThisWay.lua
-- Entity script for M_NotThisWay in Q_MinionClifftopChase
-- Ported from NScript::CQ_MinionClifftopChaseScript::CM_NotThisWay

function Main(quest, me)
    quest:CreateCreature("CREATURE_BS_GUARD", me:GetPos(), "GuardNotThisWay", false)
    while me:IsAlive() do
        if not quest:NewScriptFrame(me) then return end
    end
end
