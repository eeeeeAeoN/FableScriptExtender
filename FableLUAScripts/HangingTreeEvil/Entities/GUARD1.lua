-- GUARD1.lua
-- Entity script for GUARD1 in Q_HangingTreeEvil
-- Ported from NScript::CQ_HangingTreeEvilScript::CGUARD1

function Main(quest, me)
    while me:IsAlive() and quest:NewScriptFrame(me) do end
end
