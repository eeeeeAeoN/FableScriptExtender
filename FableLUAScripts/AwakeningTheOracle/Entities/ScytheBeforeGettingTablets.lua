-- ScytheBeforeGettingTablets.lua
-- Entity script for ScytheBeforeGettingTablets in Q_AwakeningTheOracle
-- Ported from NScript::CQ_AwakeningTheOracleScript::CScytheBeforeGettingTablets

local SCRIPT_AI_PRIORITY_HIGHEST     = 5
local GROUP_SELECT_NONE              = 0
local GROUP_SELECT_RANDOM_NO_REPEAT  = 2
local HERO_ABILITY_HEAL_LIFE_SPELL   = 14

function Main(quest, me)
    local S = AwakeningTheOracleState
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:SetIsPushableByHero(me, false)
    quest:EntityAttachToScript(me, S.GetQuestName(quest))

    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end
    quest:SetThingPersistent(me, true)

    while not S.PlayedOpeningCS do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:SetThingHasInformation(me, false, false, false)
    local lookAt = quest:GetThingWithScriptName("MK_OW_SCYTHE3")
    if lookAt and not lookAt:IsNull() then
        quest:EntitySetFacingAngleTowardsThing(me, lookAt, false)
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local nextLine = 10
    while S.TabletsCollected < 4 do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end

        local hero = quest:GetHero()
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            local key = "TEXT_QST_B03_SCYTHE_ON_SPEAK_" .. nextLine
            if not quest:TextEntryExists(key) then
                nextLine = 10
                key = "TEXT_QST_B03_SCYTHE_ON_SPEAK_10"
            end
            quest:StartMovieSequence("")
            quest:PauseAllNonScriptedEntities(true)
            if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
                me:Speak(hero, key, GROUP_SELECT_NONE, false, true, false)
                while me:IsPerformingScriptTask() do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        me:ReleaseControl()
                        return
                    end
                end
            end
            nextLine = nextLine + 10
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
                me:Speak(hero, "TEXT_QST_B03_SCYTHE_ON_HIT_NEW", GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false)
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
    quest:RemoveThing(me, false, true)
end
