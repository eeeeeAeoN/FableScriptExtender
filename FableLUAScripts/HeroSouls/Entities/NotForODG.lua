-- NotForODG.lua
-- Entity script for NotForODG in Q_HeroSouls
-- Ported from NScript::CQ_HeroSoulsScript::CNotForODG (Main COMDAT-merged)

function Main(quest, me)
    quest:RemoveThing(me, false, true)
end
