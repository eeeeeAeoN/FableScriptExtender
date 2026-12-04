-- TrophiesBriarTrophy.lua
-- Entity script for TrophiesBriarTrophy in V_IntroductionToTrophies
-- Port of NScript::CV_IntroductionToTrophiesScript::CTrophiesBriarTrophy

function Init(quest, me)
end

function Main(quest, me)
    local briarRose = quest:GetThingWithScriptName("BriarRose")
    while briarRose and not briarRose:IsNull() and quest:IsAlive(briarRose) do
        if not quest:NewScriptFrame() then return end
    end

    quest:RemoveThing(me, false, true)
end
