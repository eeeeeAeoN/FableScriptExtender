-- WomanToAttract.lua
-- Entity script for WomanToAttract in BowerstoneSouth
-- Port of NScript::CV_SickChildScript::CWomanToAttract

local GROUP_SELECT_NONE           = 0
local SCRIPT_AI_PRIORITY_HIGHEST  = 5
local INGREDIENT_OBJECT           = "OBJECT_MUSHROOM_BLUE_01"
local KILLED_SOMEONE_MORALITY     = -0.03
local MADE_WOMAN_LAUGH_MORALITY   = 0.02

local LAUGH_EXPRESSIONS = {
    EXPRESSION_PELVIC_THRUST        = "TEXT_QST_B10_LAUGHING_WOMAN_LAUGH_VULGAR_ONCE",
    EXPRESSION_COCK_A_DOODLE_DO     = "TEXT_QST_B10_LAUGHING_WOMAN_LAUGH_COCK_ONCE",
    EXPRESSION_CROTCH_GRAB          = "TEXT_QST_B10_LAUGHING_WOMAN_LAUGH_CROTCH_ONCE",
    EXPRESSION_KISS_MY_ASS          = "TEXT_QST_B10_LAUGHING_WOMAN_LAUGH_KISSARSE_ONCE",
    EXPRESSION_FLAMENCO             = "TEXT_QST_B10_LAUGHING_WOMAN_LAUGH_DANCE_ONCE",
    EXPRESSION_COSSACK              = "TEXT_QST_B10_LAUGHING_WOMAN_LAUGH_DANCE_ONCE",
    EXPRESSION_AIR_GUITAR           = "TEXT_QST_B10_LAUGHING_WOMAN_LAUGH_DANCE_ONCE",
    EXPRESSION_BALLET               = "TEXT_QST_B10_LAUGHING_WOMAN_LAUGH_DANCE_ONCE",
    EXPRESSION_SATURDAY_NIGHT_FEVER = "TEXT_QST_B10_LAUGHING_WOMAN_LAUGH_DANCE_ONCE",
    EXPRESSION_TAP                  = "TEXT_QST_B10_LAUGHING_WOMAN_LAUGH_DANCE_ONCE",
    EXPRESSION_GIGGLE               = "TEXT_QST_B10_LAUGHING_WOMAN_LAUGH_GIGGLE_ONCE",
}

local OTHER_REACTIONS = {
    EXPRESSION_SHIT          = "TEXT_QST_B10_LAUGHING_WOMAN_RUDE",
    EXPRESSION_FLIRT         = "TEXT_QST_B10_LAUGHING_WOMAN_FLIRT",
    EXPRESSION_HEROIC_STANCE = "TEXT_QST_B10_LAUGHING_WOMAN_HEROPOSE",
    EXPRESSION_VICTORY_PUMP  = "TEXT_QST_B10_LAUGHING_WOMAN_ARMPUMP",
}

local function speakMovie(quest, me, textKey)
    if quest:IsActiveThreadTerminating() then
        return false
    end

    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)

    if (quest:GetHealth(me) or 0.0) > 0.0 then
        local hero = quest:GetHero()
        if hero then
            me:Speak(hero, textKey, GROUP_SELECT_NONE, false, true, false)
        end
    end

    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    return not quest:IsActiveThreadTerminating()
end

function Init(quest, me)
    quest:SetStateBool("WomanToAttract_GivenObject", false)
    quest:SetStateInt("WomanToAttract_TimesMadeLaugh", 0)
end

function OnPersist(quest, me, context)
    local givenObject = quest:GetStateBool("WomanToAttract_GivenObject") or false
    givenObject = quest:PersistTransferBool(context, "GivenObject", givenObject)
    quest:SetStateBool("WomanToAttract_GivenObject", givenObject)
end

function OnPredicateFail(quest, me)
    if not quest:GetStateBool("WomanToAttract_GivenObject") and me:MsgIsKilledBy("") then
        quest:GiveHeroObject(INGREDIENT_OBJECT, -1, false)
        quest:GiveHeroMorality(KILLED_SOMEONE_MORALITY)
        quest:SetStateBool("LaughingWomanKilled", true)
    end
end

function Main(quest, me)
    if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then return end
    end

    if quest:IsActiveThreadTerminating() then
        me:ReleaseControl()
        return
    end

    if quest:GetStateBool("LaughingWomanKilled") then
        quest:RemoveThing(me, false, true)
        me:ReleaseControl()
        return
    end

    quest:SetIsPushableByHero(me, false)
    if not quest:GetStateBool("WomanToAttract_GivenObject") then
        quest:SetThingHasInformation(me, false, false, false)
    end

    local talkOutLoudTimer = quest:RegisterTimer()

    local function cleanup()
        quest:DeregisterTimer(talkOutLoudTimer)
        me:ReleaseControl()
    end

    while not quest:GetStateBool("WomanToAttract_GivenObject") do
        local timesMadeLaugh = quest:GetStateInt("WomanToAttract_TimesMadeLaugh") or 0

        if (quest:GetTimer(talkOutLoudTimer) or 0) <= 0 then
            local hero = quest:GetHero()
            if hero and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0) then
                if quest:IsActiveThreadTerminating() then
                    cleanup()
                    return
                end

                local convoID = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(convoID, hero)

                if timesMadeLaugh == 0 then
                    quest:AddLineToConversation(convoID, "TEXT_QST_B10_LAUGHING_WOMAN_NOT_LAUGHED", me, hero, false)
                    me:PlayAnimation_NonBlocking("STANDARD_TALK_SADNESS", false, true, false)
                elseif timesMadeLaugh == 1 then
                    quest:AddLineToConversation(convoID, "TEXT_QST_B10_LAUGHING_WOMAN_LAUGHED_A_BIT", me, hero, false)
                    me:PlayAnimation_NonBlocking("ST_OPINION_RIDICULE_SNIGGER", false, true, false)
                    quest:AddLineToConversation(convoID, "TEXT_QST_B10_LAUGHING_WOMAN_MADE_LAUGH_ONCE", me, hero, false)
                elseif timesMadeLaugh == 2 then
                    quest:AddLineToConversation(convoID, "TEXT_QST_B10_LAUGHING_WOMAN_NEARLY_HYSTERICAL", me, hero, false)
                    me:PlayAnimation_NonBlocking("ST_OPINION_RIDICULE_POINT_AND_LAUGH", false, true, false)
                    quest:AddLineToConversation(convoID, "TEXT_QST_B10_LAUGHING_WOMAN_MADE_LAUGH_TWICE", me, hero, false)
                end

                quest:SetTimer(talkOutLoudTimer, 20)
            end
        end

        local expression = me:MsgExpressionPerformedTo()
        if expression and not quest:GetStateBool("WomanToAttract_GivenObject") then
            if quest:IsActiveThreadTerminating() then
                cleanup()
                return
            end

            local laughSay = LAUGH_EXPRESSIONS[expression]
            if laughSay then
                timesMadeLaugh = timesMadeLaugh + 1
                quest:SetStateInt("WomanToAttract_TimesMadeLaugh", timesMadeLaugh)

                if timesMadeLaugh == 3 then
                    local hero = quest:GetHero()
                    local actors = { WOMAN = me }
                    if hero then
                        actors.HERO = hero
                    end

                    me:ReleaseControl()
                    if quest:StartCutscene(actors, {}, true, { ["$ITEM"] = INGREDIENT_OBJECT }) then
                        quest:RunCutscene("CS_SICK_LAUGHING_WOMAN_LEAVES", true, false)
                        quest:EndCutscene()
                    end

                    quest:SetStateBool("WomanToAttract_GivenObject", true)
                    quest:GiveHeroMorality(MADE_WOMAN_LAUGH_MORALITY)
                    quest:SetTimer(talkOutLoudTimer, 20)
                    break
                else
                    local lineToSpeak = laughSay
                    if timesMadeLaugh == 2 then
                        lineToSpeak = "TEXT_QST_B10_LAUGHING_WOMAN_MADE_LAUGH_TWICE"
                    elseif timesMadeLaugh ~= 1 then
                        lineToSpeak = "TEXT_QST_B10_LAUGHING_WOMAN_MADE_LAUGH_ONCE"
                    end

                    if not speakMovie(quest, me, lineToSpeak) then
                        cleanup()
                        return
                    end
                    quest:SetTimer(talkOutLoudTimer, 20)
                end
            else
                local sayOther = OTHER_REACTIONS[expression] or "TEXT_QST_B10_LAUGHING_WOMAN_NOT_FUNNY"
                if not speakMovie(quest, me, sayOther) then
                    cleanup()
                    return
                end
            end
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") and not quest:GetStateBool("WomanToAttract_GivenObject") then
            if quest:IsActiveThreadTerminating() then
                cleanup()
                return
            end

            timesMadeLaugh = quest:GetStateInt("WomanToAttract_TimesMadeLaugh") or 0
            local talkKey = nil
            if timesMadeLaugh == 0 then
                talkKey = "TEXT_QST_B10_LAUGHING_WOMAN_INTRO"
            elseif timesMadeLaugh == 1 then
                talkKey = "TEXT_QST_B10_LAUGHING_WOMAN_ON_SPEAK_MADE_LAUGH_ONCE"
            elseif timesMadeLaugh == 2 then
                talkKey = "TEXT_QST_B10_LAUGHING_WOMAN_ON_SPEAK_MADE_LAUGH_TWICE"
            end

            if talkKey then
                if not speakMovie(quest, me, talkKey) then
                    cleanup()
                    return
                end
            end

            local curTimer = quest:GetTimer(talkOutLoudTimer) or 0
            quest:SetTimer(talkOutLoudTimer, curTimer + 5)
        end

        if quest:GetStateBool("WomanToAttract_GivenObject") then
            break
        end

        if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then
            cleanup()
            return
        end
    end

    if not quest:IsActiveThreadTerminating() then
        me:ReleaseControl()
        if not quest:IsActiveThreadTerminating() and quest:IsAlive(me) then
            quest:RemoveThing(me, false, true)
        end
    end

    quest:DeregisterTimer(talkOutLoudTimer)
end
