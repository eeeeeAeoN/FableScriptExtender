-- SummonerToKill.lua
-- Entity script for SummonerToKill in Q_HeroSoulsMother
-- Ported from NScript::CQ_HeroSoulsMotherScript::CSummonerToKill

function Main(quest, me)
    local S = HeroSoulsMotherState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    while not S.QuestStartScreened do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:RemoveThing(me, false, true)
end
