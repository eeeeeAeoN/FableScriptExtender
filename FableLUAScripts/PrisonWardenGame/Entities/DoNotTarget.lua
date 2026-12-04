-- DoNotTarget.lua
-- Entity script for DoNotTarget in Q_PrisonWardenGame
-- Ported from NScript::CQ_PrisonWardenGameScript::CDoNotTarget

function Main(quest, me)
    quest:EntitySetTargetable(me, false)
end
