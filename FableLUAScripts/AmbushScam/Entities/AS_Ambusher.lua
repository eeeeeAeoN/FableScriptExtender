-- AS_Ambusher entity script (ported from NScript::CV_AmbushScamScript::CAS_Ambusher)

local SCREAM_PROXIMITY = 3.0
local SCREAM_SOUNDS = {
    "SND_MAN_06_NONSPEECH_BATTLECRY_01",
    "SND_MAN_06_NONSPEECH_BATTLECRY_02",
    "SND_MAN_06_NONSPEECH_BATTLECRY_03",
    "SND_MAN_06_NONSPEECH_BATTLECRY_04",
}

function Init(quest, me)
    local hero = quest:GetHero()
    quest:EntitySetThingAsEnemyOfThing(me, hero)
    quest:EntitySetThingAsEnemyOfThing(hero, me)
end

function Main(quest, me)
    local trickster = AmbushScamState.GetTrickster(quest)
    if trickster and not trickster:IsNull() and trickster:IsAlive() then
        quest:EntitySetThingAsAllyOfThing(me, trickster)
        quest:EntitySetThingAsAllyOfThing(trickster, me)
    end

    local hero = quest:GetHero()
    quest:GiveThingBestEnemyTarget(me, hero)

    while not quest:IsDistanceBetweenThingsUnder(me, hero, SCREAM_PROXIMITY) do
        if not quest:NewScriptFrame() then return end
    end

    local sound = SCREAM_SOUNDS[math.random(1, #SCREAM_SOUNDS)]
    quest:PlaySoundOnThing(me, sound)

    while quest:NewScriptFrame() do
    end
end
