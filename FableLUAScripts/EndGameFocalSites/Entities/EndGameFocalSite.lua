-- EndGameFocalSite.lua
-- Entity script for EndGameFocalSite in Q_EndGameFocalSites
-- Ported from NScript::CQ_EndGameFocalSitesScript::CEndGameFocalSite

function Main(quest, me)
    quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_CORE")
end
