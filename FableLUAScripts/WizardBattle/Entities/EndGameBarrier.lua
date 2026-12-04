-- EndGameBarrier.lua
-- Entity script for EndGameBarrier in Q_WizardBattle
-- Ported from NScript::CQ_WizardBattleScript::CEndGameBarrier (Init COMDAT-merged with CEndGameFocalSite::Main)

function Init(quest, me)
    quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_CORE")
end

function Main(quest, me)
end
