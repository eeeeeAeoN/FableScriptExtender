-- AttackingAssassin entity script (ported from NScript::CV_AssassinAttacksScript::CAttackingAssassin)

local CUTSCENE_BEHAVIOUR_PAUSED = 1
local SCREAM_PROXIMITY          = 10.0

local SCREAM_SOUNDS = {
    "SND_MAN_06_NONSPEECH_BATTLECRY_01",
    "SND_MAN_06_NONSPEECH_BATTLECRY_02",
    "SND_MAN_06_NONSPEECH_BATTLECRY_03",
    "SND_MAN_06_NONSPEECH_BATTLECRY_04",
}

local Screamed = false

function Init(quest, me)
    Screamed = false
    quest:EntityAttachToScript(me, quest:GetActiveQuestName())
    quest:EntitySetAsOpinionSourceByString(me, "OPINION_SOURCE_SCRIPTED_ASSASSIN")
    quest:SetThingPersistent(me, true)
    quest:EntitySetCutsceneBehaviour(me, CUTSCENE_BEHAVIOUR_PAUSED)

    table.insert(AssassinAttacksState.WatchAssassinQueue, me)
    quest:CreateThread("WatchForAssassinDead")
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGH) do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end

    local hero = quest:GetHero()
    quest:EntitySetThingAsEnemyOfThing(me, hero)
    me:FollowThing_NonBlocking(hero, 1.0, true)

    if not Screamed then
        while not quest:IsDistanceBetweenThingsUnder(me, quest:GetHero(), SCREAM_PROXIMITY) do
            if not me:IsAlive() or not quest:NewScriptFrame() then return end
        end

        local sound = SCREAM_SOUNDS[math.random(1, #SCREAM_SOUNDS)]
        quest:PlaySoundOnThing(me, sound)
        Screamed = true
        me:StopFollowingThing_NonBlocking(quest:GetHero())
    end

    while me:IsAlive() and quest:NewScriptFrame() do
    end
end
