-- GUARD2.lua
-- Entity script for GUARD2 in Q_HangingTreeEvil
-- Ported from NScript::CQ_HangingTreeEvilScript::CGUARD2

function Main(quest, me)
    while me:IsAlive() and quest:NewScriptFrame(me) do end
end
