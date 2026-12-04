-- BanditCronies.lua
-- Entity script for BanditCronies in Darkwood (TraderEscort)
-- Port of NScript::CQ_TraderEscortScript::CBanditCronies

local ASSASSIN_SCREAM_SOUNDS = {
    "SND_MAN_06_NONSPEECH_BATTLECRY_01",
    "SND_MAN_06_NONSPEECH_BATTLECRY_02",
    "SND_MAN_06_NONSPEECH_BATTLECRY_03",
    "SND_MAN_06_NONSPEECH_BATTLECRY_04",
}

function Init(quest, me)
end

function Main(quest, me)
    if not quest:NewScriptFrame(me) or not me:IsAlive() then return end

    local hero = quest:GetHero()
    while not (hero and quest:IsDistanceBetweenThingsUnder(me, hero, 13.0)) do
        if not quest:NewScriptFrame(me) or not me:IsAlive() then return end
        hero = quest:GetHero()
    end

    local screamSound = ASSASSIN_SCREAM_SOUNDS[math.random(1, #ASSASSIN_SCREAM_SOUNDS)]
    quest:PlaySoundOnThing(me, screamSound)
    quest:GiveThingBestEnemyTarget(me, hero)

    while me:IsAlive() do
        if not quest:NewScriptFrame(me) then return end
    end
end
