-- EndBriarRose.lua
-- Entity script for EndBriarRose in Q_HeroSouls
-- Ported from NScript::CQ_HeroSoulsScript::CEndBriarRose

local SCRIPT_AI_PRIORITY_HIGHEST    = 5
local GROUP_SELECT_RANDOM_NO_REPEAT = 2
local HERO_ABILITY_HEAL_LIFE_SPELL  = 14

function Main(quest, me)
    local S = HeroSoulsState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    while not S.HeardJackMessage do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:SetThingHasInformation(me, false, false, false)
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while me:IsAlive() do
        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end

        local hero = quest:GetHero()
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            quest:StartMovieSequence("")
            quest:PauseAllNonScriptedEntities(true)
            if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
                me:Speak(hero, "TEXT_QST_B04_BRIAR_ONTALK", GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false)
                while me:IsPerformingScriptTask() do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        me:ReleaseControl()
                        return
                    end
                end
            end
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end

        local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

        if hitByHero then
            quest:StartMovieSequence("")
            quest:PauseAllNonScriptedEntities(true)
            if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
                me:Speak(hero, "TEXT_QST_B04_BRIAR_ONHIT", GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false)
                while me:IsPerformingScriptTask() do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        me:ReleaseControl()
                        return
                    end
                end
            end
            if hero and not hero:IsNull() then
                quest:EntitySetThingAsAllyOfThing(me, hero)
                quest:EntitySetThingAsAllyOfThing(hero, me)
            end
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end
    end

    me:ReleaseControl()
end
