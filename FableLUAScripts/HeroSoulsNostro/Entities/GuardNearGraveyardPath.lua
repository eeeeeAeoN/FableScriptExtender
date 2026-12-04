-- GuardNearGraveyardPath.lua
-- Entity script for GuardNearGraveyardPath in Q_HeroSoulsNostro
-- Ported from NScript::CQ_HeroSoulsNostroScript::CGuardNearGraveyardPath

local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local GROUP_SELECT_NONE            = 0
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

local function SpeakWait(quest, me, hero, key)
    quest:StartMovieSequence("")
    quest:PauseAllNonScriptedEntities(true)
    if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
        me:Speak(hero, key, GROUP_SELECT_NONE, false, true, false)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                return false
            end
        end
    end
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    return true
end

function Main(quest, me)
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:SetThingHasInformation(me, false, false, false)
    local timesHit = 0

    while me:IsAlive() do
        local dataStr = me:GetDataString() or ""
        local hero = quest:GetHero()

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if not SpeakWait(quest, me, hero, "TEXT_QST_B04_" .. dataStr .. "_ONTALK") then
                me:ReleaseControl()
                return
            end
        end

        local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

        if hitByHero then
            timesHit = timesHit + 1
            local hitLine
            if timesHit == 1 then
                hitLine = "TEXT_QST_B04_" .. dataStr .. "_ONHIT_10"
            elseif timesHit == 2 then
                hitLine = "TEXT_QST_B04_" .. dataStr .. "_ONHIT_20"
            else
                hitLine = "TEXT_QST_B04_" .. dataStr .. "_ONHIT_30"
            end

            if not quest:IsInCutscene() and quest:GetHealth(me) > 0.0001 then
                if not SpeakWait(quest, me, hero, hitLine) then
                    me:ReleaseControl()
                    return
                end
            end

            hero = quest:GetHero()
            if timesHit >= 3 then
                if hero and not hero:IsNull() then
                    quest:EntityUnsetThingAsAllyOfThing(me, hero)
                    quest:EntityUnsetThingAsAllyOfThing(hero, me)
                    quest:GiveThingBestEnemyTarget(me, hero)
                end
                me:ReleaseControl()
                while me:IsAlive() and quest:NewScriptFrame(me) do
                end
                return
            elseif hero and not hero:IsNull() then
                quest:EntitySetThingAsAllyOfThing(me, hero)
                quest:EntitySetThingAsAllyOfThing(hero, me)
            end
        end

        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    me:ReleaseControl()
end
