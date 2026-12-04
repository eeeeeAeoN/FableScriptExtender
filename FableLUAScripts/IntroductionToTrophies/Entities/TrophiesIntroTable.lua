-- TrophiesIntroTable.lua
-- Entity script for TrophiesIntroTable in V_IntroductionToTrophies
-- Port of NScript::CV_IntroductionToTrophiesScript::CTrophiesIntroTable

function Init(quest, me)
end

function Main(quest, me)
    quest:SetTavernTableAvailableForUse(me, false)
end
