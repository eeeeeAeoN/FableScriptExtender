-- Witch.lua
-- Entity script for Witch in BarrowFields
-- Port of NScript::CV_SickChildScript::CWitch

local HERO_ABILITY_HEAL_LIFE_SPELL  = 14
local GROUP_SELECT_NONE             = 0
local GROUP_SELECT_RANDOM_NO_REPEAT = 2
local SCRIPT_AI_PRIORITY_HIGHEST    = 5
local INGREDIENT_OBJECT             = "OBJECT_MUSHROOM_BLUE_01"
local END_POTION                    = "OBJECT_MUSHROOM_POTION_01"

local function acquireWitchControl(quest, me)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then
            return false
        end
    end
    return true
end

local function buildCutsceneActors(quest, me)
    local actors = { WITCH = me }
    local hero = quest:GetHero()
    if hero then
        actors.HERO = hero
    end
    local mum = quest:GetThingWithScriptName("SickChildsMother")
    if mum then
        actors.MUM = mum
    end
    return actors
end

local function speakMovie(quest, me, textKey, selectMethod)
    if quest:IsActiveThreadTerminating() then
        return false
    end

    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)

    if (quest:GetHealth(me) or 0.0) > 0.0 then
        local hero = quest:GetHero()
        if hero then
            me:Speak(hero, textKey, selectMethod, false, true, false)
        end
    end

    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    return not quest:IsActiveThreadTerminating()
end

local function handleWitchHit(quest, me, timesHit, initialAngle)
    local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
        or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
            and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

    if not hitByHero then
        return true, timesHit
    end

    if quest:IsActiveThreadTerminating() then
        return false, timesHit
    end

    timesHit = timesHit + 1
    local textToSpeak
    if timesHit == 1 then
        textToSpeak = "TEXT_QST_B10_WITCH_ONHIT_10"
    elseif timesHit == 2 then
        textToSpeak = "TEXT_QST_B10_WITCH_ONHIT_20"
    elseif timesHit == 3 then
        textToSpeak = "TEXT_QST_B10_WITCH_ONHIT_30"
        timesHit = 0
    else
        textToSpeak = "TEXT_QST_B10_WITCH_ONHIT_20"
        timesHit = 0
    end

    local ok = speakMovie(quest, me, textToSpeak, GROUP_SELECT_NONE)
    if ok and initialAngle then
        quest:EntitySetFacingAngle(me, initialAngle, false)
    end
    return ok, timesHit
end

function Init(quest, me)
    if quest:GetStateBool("MotherIntroDone") then
        quest:SetIsPushableByHero(me, false)
        quest:SetThingHasInformation(me, false, true, false)
        quest:EntitySetAsKillable(me, false, false)
        quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    else
        quest:RemoveThing(me, false, true)
    end
end

function OnPersist(quest, me, context)
    local introDone = quest:GetStateBool("Witch_IntroDone") or false
    introDone = quest:PersistTransferBool(context, "IntroDone", introDone)
    quest:SetStateBool("Witch_IntroDone", introDone)

    local thingsForPotionGot = quest:GetStateInt("Witch_ThingsForPotionGot") or 0
    thingsForPotionGot = quest:PersistTransferInt(context, "ThingsForPotionGot", thingsForPotionGot)
    quest:SetStateInt("Witch_ThingsForPotionGot", thingsForPotionGot)
end

function Main(quest, me)
    if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then return end
    if not acquireWitchControl(quest, me) then return end

    local initialAngle = me:GetAngleXY()
    local pos = me:GetPos()
    if pos then
        quest:SetWanderCentrePoint(me, pos)
        quest:SetWanderMaxDistance(me, 0.0)
    end

    local timesHit = 0

    while (quest:GetStateInt("Witch_ThingsForPotionGot") or 0) < 4 do
        if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then
            me:ReleaseControl()
            return
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if quest:IsActiveThreadTerminating() then
                me:ReleaseControl()
                return
            end

            if not quest:GetStateBool("Witch_IntroDone") then
                me:ReleaseControl()
                if quest:StartCutscene(buildCutsceneActors(quest, me), {}, true) then
                    quest:RunCutscene("CS_SICK_WITCH", true, false)
                    quest:SetQuestCardObjective(quest:GetActiveQuestName(), "TEXT_QUEST_SICK_CHILD_OBJECTIVE_02", "", "")
                    quest:SetStateBool("Witch_IntroDone", true)
                    quest:EndCutscene()
                end

                if quest:IsActiveThreadTerminating() or not quest:IsAlive(me) then
                    return
                end
                if not acquireWitchControl(quest, me) then
                    return
                end
            else
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)

                local hero = quest:GetHero()
                local gotCount = quest:GetStateInt("Witch_ThingsForPotionGot") or 0
                local canGiveMushroom = hero
                    and quest:IsObjectInThingsPossession(INGREDIENT_OBJECT, hero)
                    and gotCount < 4

                if canGiveMushroom then
                    if quest:IsActiveThreadTerminating() then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        me:ReleaseControl()
                        return
                    end

                    local answer = quest:GiveHeroYesNoQuestion(
                        "TEXT_QST_B10_QUESTION_GIVE_MUSHROOM",
                        "TEXT_OBJECT_HERO_ANSWER_YES",
                        "TEXT_OBJECT_HERO_ANSWER_NO",
                        "",
                        true
                    )

                    if quest:IsActiveThreadTerminating() then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        me:ReleaseControl()
                        return
                    end

                    if answer == 1 then
                        local curHero = quest:GetHero()
                        if curHero and quest:IsObjectInThingsPossession(INGREDIENT_OBJECT, curHero) then
                            repeat
                                if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then
                                    quest:PauseAllNonScriptedEntities(false)
                                    quest:EndMovieSequence()
                                    me:ReleaseControl()
                                    return
                                end
                                quest:TakeObjectFromHero(INGREDIENT_OBJECT)
                                gotCount = (quest:GetStateInt("Witch_ThingsForPotionGot") or 0) + 1
                                quest:SetStateInt("Witch_ThingsForPotionGot", gotCount)
                                curHero = quest:GetHero()
                            until not (curHero and quest:IsObjectInThingsPossession(INGREDIENT_OBJECT, curHero))
                        end

                        if quest:IsActiveThreadTerminating() then
                            quest:PauseAllNonScriptedEntities(false)
                            quest:EndMovieSequence()
                            me:ReleaseControl()
                            return
                        end

                        if (quest:GetStateInt("Witch_ThingsForPotionGot") or 0) >= 4 then
                            quest:PauseAllNonScriptedEntities(false)
                            quest:EndMovieSequence()
                            me:ReleaseControl()

                            if quest:StartCutscene(buildCutsceneActors(quest, me), {}, true, { ["$ARG1"] = END_POTION }) then
                                quest:RunCutscene("CS_SICK_POTION", true, false)
                                quest:SetQuestCardObjective(quest:GetActiveQuestName(), "TEXT_QUEST_SICK_CHILD_OBJECTIVE_03", "", "")
                                quest:ClearThingHasInformation(me)
                                quest:EndCutscene()
                            end

                            if quest:IsActiveThreadTerminating() or not quest:IsAlive(me) then
                                return
                            end
                            if not acquireWitchControl(quest, me) then
                                return
                            end
                            break
                        else
                            if (quest:GetHealth(me) or 0.0) > 0.0 and curHero then
                                me:Speak(curHero, "TEXT_QST_B10_WITCH_NEED_MORE_CURE_10", GROUP_SELECT_NONE, false, true, false)
                            end
                        end
                    else
                        if (quest:GetHealth(me) or 0.0) > 0.0 and hero then
                            me:Speak(hero, "TEXT_QST_B10_WITCH_NOT_GIVEN_MORE_MUSHROOMS_10", GROUP_SELECT_NONE, false, true, false)
                        end
                    end
                else
                    if (quest:GetHealth(me) or 0.0) > 0.0 and hero then
                        me:Speak(hero, "TEXT_QST_B10_WITCH_WAITING_FOR_CURE", GROUP_SELECT_NONE, false, true, false)
                    end
                end

                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                quest:EntitySetFacingAngle(me, initialAngle, false)

                if quest:IsActiveThreadTerminating() then
                    me:ReleaseControl()
                    return
                end
            end
        end

        local ok
        ok, timesHit = handleWitchHit(quest, me, timesHit, initialAngle)
        if not ok then
            me:ReleaseControl()
            return
        end
    end

    if quest:IsActiveThreadTerminating() then
        me:ReleaseControl()
        return
    end

    while true do
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            local ok = speakMovie(quest, me, "TEXT_QST_B10_WITCH_GOT_CURE", GROUP_SELECT_RANDOM_NO_REPEAT)
            if ok then
                quest:EntitySetFacingAngle(me, initialAngle, false)
            else
                me:ReleaseControl()
                return
            end
        end

        local ok
        ok, timesHit = handleWitchHit(quest, me, timesHit, initialAngle)
        if not ok then
            me:ReleaseControl()
            return
        end

        if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then
            me:ReleaseControl()
            return
        end
    end
end
