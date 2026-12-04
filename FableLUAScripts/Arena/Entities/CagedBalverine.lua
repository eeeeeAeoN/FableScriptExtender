-- CagedBalverine.lua
-- Entity script for CagedBalverine in Q_Arena
-- Ported from NScript::CQ_ArenaScript::CCagedBalverine

function Init(quest, me)
    quest:EntitySetInFaction(me, "FACTION_HERO")
end
