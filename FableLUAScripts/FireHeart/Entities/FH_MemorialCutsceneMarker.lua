-- FH_MemorialCutsceneMarker.lua
-- Entity script for FH_MemorialCutsceneMarker in Q_FireHeart
-- Ported from NScript::CQ_FireHeartScript::CFH_MemorialCutsceneMarker

function Main(quest, me)
    quest:SetHeroAge(quest:GetHeroAge() + 1.0)
    FireHeartState.PlayCutscene(quest, "CS_FIREHEART_PREINTRO")
    quest:SetThingPersistent(me, true)
    quest:RemoveThing(me, false, true)
end
