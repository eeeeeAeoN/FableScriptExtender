-- SickChildsMother.lua
-- Entity script for SickChildsMother in BowerstoneSlums
-- Port of NScript::CV_SickChildScript::CSickChildsMother

local HERO_ABILITY_HEAL_LIFE_SPELL = 14
local GROUP_SELECT_NONE            = 0
local GROUP_SELECT_RANDOM_NO_REPEAT = 2
local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local END_POTION                   = "OBJECT_MUSHROOM_POTION_01"

local function acquireMotherControl(quest, me)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then
            return false
        end
    end
    return true
end

local function buildCutsceneActors(quest, me)
    local actors = { MUM = me }
    local hero = quest:GetHero()
    if hero then
        actors.HERO = hero
    end
    local witch = quest:GetThingWithScriptName("Witch")
    if witch then
        actors.WITCH = witch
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

function Main(quest, me)
    if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then return end

    if not acquireMotherControl(quest, me) then return end
    if quest:IsActiveThreadTerminating() then
        me:ReleaseControl()
        return
    end

    local heroInit = quest:GetHero()
    local needsInfo = not quest:GetStateBool("MotherIntroDone")
        or (heroInit and quest:IsObjectInThingsPossession(END_POTION, heroInit))
    if needsInfo then
        if quest:IsActiveThreadTerminating() then
            me:ReleaseControl()
            return
        end
        quest:SetThingHasInformation(me, false, true, false)
    end

    if quest:IsActiveThreadTerminating() then
        me:ReleaseControl()
        return
    end

    while true do
        local hero = quest:GetHero()
        if not quest:GetStateBool("MotherIntroDone") and hero and quest:IsDistanceBetweenThingsUnder(me, hero, 7.0) then
            if quest:IsActiveThreadTerminating() then
                me:ReleaseControl()
                return
            end

            me:ReleaseControl()
            if quest:StartCutscene(buildCutsceneActors(quest, me), {}, true) then
                quest:RunCutscene("CS_SICK_INTRO", true, false)
                local activeName = quest:GetActiveQuestName()
                quest:GiveHeroQuestCardDirectly("OBJECT_QUEST_CARD_SICK_CHILD", activeName, false)
                quest:SetQuestCardObjective(activeName, "TEXT_QUEST_SICK_CHILD_OBJECTIVE_01", "", "")
                quest:SetStateBool("MotherIntroDone", true)
                quest:ClearThingHasInformation(me)
                quest:EndCutscene()
            end

            if quest:IsActiveThreadTerminating() or not quest:IsAlive(me) then
                return
            end
            if not acquireMotherControl(quest, me) then
                return
            end
        end

        if quest:GetStateBool("MotherIntroDone") and me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if quest:IsActiveThreadTerminating() then
                me:ReleaseControl()
                return
            end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            local currentHero = quest:GetHero()
            local hasPotion = currentHero and quest:IsObjectInThingsPossession(END_POTION, currentHero)

            if hasPotion then
                if quest:IsActiveThreadTerminating() then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    me:ReleaseControl()
                    return
                end

                local answer = quest:GiveHeroYesNoQuestion(
                    "TEXT_QST_B10_MOTHER_CURE_QUESTION",
                    "TEXT_OBJECT_HERO_ANSWER_YES",
                    "TEXT_OBJECT_HERO_ANSWER_NO",
                    "",
                    true
                )

                if answer < 0 or quest:IsActiveThreadTerminating() or not quest:IsAlive(me) then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    me:ReleaseControl()
                    return
                end

                if answer == 1 then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    me:ReleaseControl()

                    if quest:StartCutscene(buildCutsceneActors(quest, me), {}, true) then
                        quest:RunCutscene("CS_SICK_OUTRO", true, false)
                        quest:TakeObjectFromHero(END_POTION)
                        quest:ClearThingHasInformation(me)
                        quest:SetStateBool("FinishedQuest", true)
                        quest:EndCutscene()
                    end

                    while quest:NewScriptFrame(me) and quest:IsAlive(me) do
                    end
                    return
                else
                    if (quest:GetHealth(me) or 0.0) > 0.0 and currentHero then
                        me:Speak(currentHero, "TEXT_QST_B10_MOTHER_ASK_CURE", GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false)
                    end
                end
            else
                if quest:IsActiveThreadTerminating() then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    me:ReleaseControl()
                    return
                end

                if (quest:GetHealth(me) or 0.0) > 0.0 and currentHero then
                    me:Speak(currentHero, "TEXT_QST_B10_MOTHER_CURE_REMIND_10", GROUP_SELECT_NONE, false, true, false)
                end
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

            if quest:IsActiveThreadTerminating() then
                me:ReleaseControl()
                return
            end
        end

        local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

        if hitByHero then
            if not speakMovie(quest, me, "TEXT_QST_B10_MOTHER_HIT", GROUP_SELECT_NONE) then
                me:ReleaseControl()
                return
            end
            local currentHero = quest:GetHero()
            if currentHero then
                quest:EntitySetThingAsAllyOfThing(me, currentHero)
                quest:EntitySetThingAsAllyOfThing(currentHero, me)
            end
        end

        if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then
            me:ReleaseControl()
            return
        end
    end
end
