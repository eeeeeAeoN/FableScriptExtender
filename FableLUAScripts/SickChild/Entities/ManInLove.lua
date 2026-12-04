-- ManInLove.lua
-- Entity script for ManInLove in Oakvale
-- Port of NScript::CV_SickChildScript::CManInLove

local HERO_ABILITY_HEAL_LIFE_SPELL              = 14
local GROUP_SELECT_NONE                         = 0
local SCRIPT_AI_PRIORITY_HIGHEST                = 5
local ENTITY_MOVE_RUN                           = 1

local INGREDIENT_OBJECT                         = "OBJECT_MUSHROOM_BLUE_01"
local OBJECT_TO_GIVE_TO_MANS_LOVER              = "OBJECT_SICK_CHILD_MANS_LETTER"
local OBJECT_FROM_MANS_LOVER                    = "OBJECT_SICK_CHILD_WOMANS_LETTER"
local OBJECT_WOMANS_HERO_LETTER                 = "OBJECT_SICK_CHILD_WOMANS_HERO_LETTER"

local KILLED_SOMEONE_MORALITY                   = -0.03
local TELLING_THE_TRUTH_MORALITY                = 0.01
local LYING_NOT_LIKING_MORALITY                 = -0.02
local LYING_LIKING_MORALITY                     = -0.02

local function acquireManControl(quest, me)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then
            return false
        end
    end
    return true
end

local function speakLine(quest, me, textKey)
    if quest:IsActiveThreadTerminating() then
        return false
    end
    if (quest:GetHealth(me) or 0.0) > 0.0 then
        local hero = quest:GetHero()
        if hero then
            me:Speak(hero, textKey, GROUP_SELECT_NONE, false, true, false)
        end
    end
    return not quest:IsActiveThreadTerminating()
end

function Init(quest, me)
    quest:SetStateBool("ManInLove_HelpedGuyOut", false)
    quest:SetStateBool("ManInLove_GivenLetter", false)
    quest:SetStateBool("ManInLove_GotReward", false)
    quest:SetThingPersistent(me, true)
end

function OnPersist(quest, me, context)
    local givenLetter = quest:GetStateBool("ManInLove_GivenLetter") or false
    givenLetter = quest:PersistTransferBool(context, "GivenLetter", givenLetter)
    quest:SetStateBool("ManInLove_GivenLetter", givenLetter)

    local gotReward = quest:GetStateBool("ManInLove_GotReward") or false
    gotReward = quest:PersistTransferBool(context, "GotReward", gotReward)
    quest:SetStateBool("ManInLove_GotReward", gotReward)
end

function OnPredicateFail(quest, me)
    if not quest:GetStateBool("ManInLove_GotReward") and me:MsgIsKilledBy("") then
        quest:GiveHeroObject(INGREDIENT_OBJECT, -1, false)
        quest:GiveHeroMorality(KILLED_SOMEONE_MORALITY)
    end
end

function Main(quest, me)
    if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then return end

    local heroInit = quest:GetHero()
    local hasWomanLetter = heroInit and (
        quest:IsObjectInThingsPossession(OBJECT_FROM_MANS_LOVER, heroInit)
        or quest:IsObjectInThingsPossession(OBJECT_WOMANS_HERO_LETTER, heroInit)
    )
    local needsInfo = hasWomanLetter
        or not quest:GetStateBool("ManInLove_GivenLetter")
        or (quest:GetStateInt("MansLoverState") == 3)

    if needsInfo then
        if quest:IsActiveThreadTerminating() then return end
        quest:SetThingHasInformation(me, true, true, false)
    end

    quest:SetIsPushableByHero(me, false)
    quest:SetCreatureBrain(me, "BRAIN_PASSIVE_OVERRIDE")
    local myPos = me:GetPos()
    if myPos then
        quest:SetWanderCentrePoint(me, myPos)
    end
    quest:SetWanderMinDistance(me, 0.0)
    quest:SetWanderMaxDistance(me, 10.0)
    quest:SetScriptingStateGroup(me, 4)

    if quest:IsActiveThreadTerminating() then return end

    while true do
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if quest:IsActiveThreadTerminating() then return end

            me:ReleaseControl()
            if not acquireManControl(quest, me) then return end

            local loverState = quest:GetStateInt("MansLoverState") or 0
            local givenLetter = quest:GetStateBool("ManInLove_GivenLetter")

            if not givenLetter and loverState ~= 3 then
                if quest:IsActiveThreadTerminating() then
                    me:ReleaseControl()
                    return
                end

                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)

                if speakLine(quest, me, "TEXT_QST_B10_MAN_IN_LOVE_INTRO")
                    and speakLine(quest, me, "TEXT_QST_B10_MAN_IN_LOVE_INTRO_50")
                then
                    quest:GiveHeroObject(OBJECT_TO_GIVE_TO_MANS_LOVER, -1, false)
                    if speakLine(quest, me, "TEXT_QST_B10_MAN_IN_LOVE_INTRO_60")
                        and speakLine(quest, me, "TEXT_QST_B10_MAN_IN_LOVE_INTRO_70")
                    then
                        quest:SetStateBool("ManInLove_GivenLetter", true)
                        quest:ClearThingHasInformation(me)
                    end
                end

                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                me:ReleaseControl()

                if quest:IsActiveThreadTerminating() then return end
            else
                if quest:IsActiveThreadTerminating() then
                    me:ReleaseControl()
                    return
                end

                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)

                local hero = quest:GetHero()
                local heroHasLetter = hero and (
                    quest:IsObjectInThingsPossession(OBJECT_FROM_MANS_LOVER, hero)
                    or quest:IsObjectInThingsPossession(OBJECT_WOMANS_HERO_LETTER, hero)
                )
                local gotReward = quest:GetStateBool("ManInLove_GotReward")

                if heroHasLetter and not gotReward then
                    local answerReturn = quest:GiveHeroYesNoQuestion(
                        "TEXT_QST_B10_MAN_IN_LOVE_RETURNING_OBJECT_QUESTION",
                        "TEXT_OBJECT_HERO_ANSWER_YES",
                        "TEXT_OBJECT_HERO_ANSWER_NO",
                        "",
                        true
                    )

                    if answerReturn < 0 or quest:IsActiveThreadTerminating() or not quest:IsAlive(me) then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        me:ReleaseControl()
                        return
                    end

                    if answerReturn == 1 then
                        quest:TakeObjectFromHero(OBJECT_FROM_MANS_LOVER)
                        quest:TakeObjectFromHero(OBJECT_WOMANS_HERO_LETTER)

                        speakLine(quest, me, "TEXT_QST_B10_MAN_IN_LOVE_RETURNED_OBJECT_TO_ME")

                        quest:GiveHeroObject(INGREDIENT_OBJECT, -1, false)
                        quest:RemoveItemFromContainer(me, INGREDIENT_OBJECT)

                        if (quest:GetStateInt("MansLoverState") or 0) == 2 then
                            quest:GiveHeroMorality(TELLING_THE_TRUTH_MORALITY)
                        else
                            quest:GiveHeroMorality(LYING_LIKING_MORALITY)
                        end
                        quest:SetStateBool("ManInLove_GotReward", true)
                        quest:SetStateBool("ManInLove_HelpedGuyOut", true)
                        quest:ClearThingHasInformation(me)
                    else
                        speakLine(quest, me, "TEXT_QST_B10_MAN_IN_LOVE_DIDNT_RETURN_OBJECT_TO_ME")

                        if quest:IsActiveThreadTerminating() then
                            quest:PauseAllNonScriptedEntities(false)
                            quest:EndMovieSequence()
                            me:ReleaseControl()
                            return
                        end

                        local answerOpinion = quest:GiveHeroYesNoQuestion(
                            "TEXT_QST_B10_MAN_IN_LOVE_WOMANS_OPINION_QUESTION",
                            "TEXT_OBJECT_HERO_ANSWER_YES",
                            "TEXT_OBJECT_HERO_ANSWER_NO",
                            "",
                            true
                        )

                        if answerOpinion < 0 or quest:IsActiveThreadTerminating() or not quest:IsAlive(me) then
                            quest:PauseAllNonScriptedEntities(false)
                            quest:EndMovieSequence()
                            me:ReleaseControl()
                            return
                        end

                        if answerOpinion == 1 then
                            speakLine(quest, me, "TEXT_QST_B10_MAN_IN_LOVE_HAPPY")
                            quest:GiveHeroObject(INGREDIENT_OBJECT, -1, false)
                            quest:RemoveItemFromContainer(me, INGREDIENT_OBJECT)
                            quest:SetStateBool("ManInLove_GotReward", true)
                            quest:SetStateBool("ManInLove_HelpedGuyOut", true)

                            if (quest:GetStateInt("MansLoverState") or 0) == 2 then
                                quest:GiveHeroMorality(TELLING_THE_TRUTH_MORALITY)
                            else
                                quest:GiveHeroMorality(LYING_LIKING_MORALITY)
                            end
                        else
                            speakLine(quest, me, "TEXT_QST_B10_MAN_IN_LOVE_UNHAPPY")
                            quest:GiveHeroObject(INGREDIENT_OBJECT, -1, false)
                            quest:RemoveItemFromContainer(me, INGREDIENT_OBJECT)
                            quest:SetStateBool("ManInLove_GotReward", true)

                            if (quest:GetStateInt("MansLoverState") or 0) == 2 then
                                quest:GiveHeroMorality(LYING_NOT_LIKING_MORALITY)
                            else
                                quest:GiveHeroMorality(TELLING_THE_TRUTH_MORALITY)
                            end
                        end

                        quest:ClearThingHasInformation(me)
                    end
                elseif gotReward then
                    me:ClearCommands_NonBlocking()
                    if quest:GetStateBool("ManInLove_HelpedGuyOut") then
                        speakLine(quest, me, "TEXT_QST_B10_MAN_IN_LOVE_POST_QUEST_HAPPY_10")
                    elseif (quest:GetStateInt("MansLoverState") or 0) == 3 then
                        speakLine(quest, me, "TEXT_QST_B10_MAN_IN_LOVE_POST_QUEST_MYRA_DIED_10")
                    else
                        speakLine(quest, me, "TEXT_QST_B10_MAN_IN_LOVE_POST_QUEST_UNHAPPY_10")
                    end
                elseif (quest:GetStateInt("MansLoverState") or 0) == 3 then
                    speakLine(quest, me, "TEXT_QST_B10_MAN_IN_LOVE_MYRA_DIED")
                    quest:GiveHeroObject(INGREDIENT_OBJECT, -1, false)
                    quest:RemoveItemFromContainer(me, INGREDIENT_OBJECT)
                    quest:SetStateBool("ManInLove_GotReward", true)
                else
                    speakLine(quest, me, "TEXT_QST_B10_MAN_IN_LOVE_DELIVER_LETTER")
                end

                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                me:ReleaseControl()

                if quest:IsActiveThreadTerminating() then return end
            end
        end

        local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

        if hitByHero then
            if quest:IsActiveThreadTerminating() then return end

            me:ClearCommands_NonBlocking()
            me:ReleaseControl()
            if not acquireManControl(quest, me) then return end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            speakLine(quest, me, "TEXT_QST_B10_MAN_IN_LOVE_ON_HIT")
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            me:ReleaseControl()

            if quest:IsActiveThreadTerminating() then return end
        end

        if quest:GetStateBool("ManInLove_GotReward") and not me:IsPerformingScriptTask() then
            if quest:IsActiveThreadTerminating() then return end

            local exitPoint = quest:GetNearestWithDefName(me, "REGION_EXIT_POINT")
            me:ReleaseControl()
            if not acquireManControl(quest, me) then return end

            if exitPoint then
                if quest:IsDistanceBetweenThingsOver(me, exitPoint, 2.0) then
                    me:MoveToThing_NonBlocking(exitPoint, 1.0, ENTITY_MOVE_RUN)
                else
                    me:FadeOutAndKillEntity(true, 1.5, true)
                    return
                end
            end
        end

        if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then
            me:ReleaseControl()
            return
        end
    end
end
