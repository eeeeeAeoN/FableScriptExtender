-- FH_Scythe.lua
-- Entity script for FH_Scythe in Q_FireHeart
-- Ported from NScript::CQ_FireHeartScript::CFH_Scythe

function Init(quest, me)
    quest:EntitySetAsKillable(me, false, true)
    quest:EntitySetAlpha(me, 0.7, true)
end

function Main(quest, me)
    local S = FireHeartState
    S.Scythe = me
    local hero = quest:GetHero()
    if not hero or hero:IsNull() or not quest:IsDistanceBetweenThingsUnder(me, hero, 50.0) then
        quest:FadeScreenIn()
    end

    quest:DeactivateBoastUi()
    FireHeartState.PlayCutscene(quest, "CS_FIREHEART_SCYTHE")
    S.HasScytheCutscenePlayed = true
    quest:SetBoastingEnabled(true)
    quest:SetThingPersistent(me, true)
    quest:RemoveThing(me, false, true)
end
