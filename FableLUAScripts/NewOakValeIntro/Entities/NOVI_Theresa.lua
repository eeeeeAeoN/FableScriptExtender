-- NOVI_Theresa.lua
-- Entity script for NOVI_Theresa (Theresa before the bandit attack)
-- Functional parity port of NScript::CQ_NewOakValeIntroScript::CNOVI_Theresa (Q_NewOakValeIntro.c)

local BD_VIOLENCE = 2
local MORALITY_CHANGE_PER_DEED = 0.001
local MUSIC_SET_PRISON = 25

local function AddBadDeed(quest, whichDeed)
    local badDeeds = (quest:GetStateInt("BadDeedsPerformed") or 0) + 1
    quest:SetStateInt("BadDeedsPerformed", badDeeds)
    local goodDeeds = quest:GetStateInt("GoodDeedsPerformed") or 0

    quest:GiveHeroMorality(-MORALITY_CHANGE_PER_DEED)

    local alreadyDone = quest:GetStateBool("WhichBadDeedsPerformed_" .. whichDeed) or false

    if badDeeds == 1 and goodDeeds == 0 then
        quest:DisplayGameInfo("TEXT_QST_048_SCRMSG_DID_FIRST_BAD_DEED")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame() then return end
        end
        quest:AddLogbookTutorialEntry("TEXT_QST_LOG_BASICS_MAP")
        quest:SetStateBool("WhichBadDeedsPerformed_" .. whichDeed, true)
        return
    end

    if not alreadyDone then
        quest:DisplayGameInfo("TEXT_QST_048_SCRMSG_DID_BAD_DEED")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame() then return end
        end
        quest:SetStateBool("WhichBadDeedsPerformed_" .. whichDeed, true)
    end
end

local function KillGuards(quest)
    local guards = quest:GetAllThingsWithScriptName("NOVI_Guard")
    if guards then
        for i = 1, #guards do
            quest:SetThingAsKilled(guards[i])
        end
    end
end

function Init(quest, me)
    quest:Log("NOVI_Theresa: Init() started.")
    me:TakeExclusiveControl()
    quest:EntitySetAsDamageable(me, false)
    quest:EntitySetAsKillable(me, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:SetThingHasInformation(me, false, true, false)
    quest:SetIsPushableByHero(me, false)
    quest:EntitySetAsUseMovementInActions(me, false)
end

function Main(quest, me)
    quest:Log("NOVI_Theresa: Main() started.")

    if not quest:NewScriptFrame(me) then return end

    local hero = quest:GetHero()
    local leavingSisterSwitch = quest:GetThingWithScriptName("M_TriggerOutro")

    -- Ensure continuous control from startup (both fresh start and save load)
    me:TakeExclusiveControl()
    while not me:AcquireControl() do
        if not quest:NewScriptFrame(me) then return end
    end

    local doneIntro = quest:GetStateBool("TheresaDoneIntro") or false
    local giftGiven = quest:GetStateBool("GivenTheresaChocs") or false
    local spoken_already = false

    -- Theresa skipping until hero approaches
    if not doneIntro then
        while true do
            me:PlayCombatAnimation_NonBlocking("SKIP")
            while hero and not quest:IsDistanceBetweenThingsUnder(me, hero, 5.0) and me:IsPerformingTask() do
                if not quest:NewScriptFrame(me) then
                    me:ReleaseControl()
                    return
                end
            end
            if hero and quest:IsDistanceBetweenThingsUnder(me, hero, 5.0) then
                break
            end
            if not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end

        me:ClearAllActionsIncludingLoopingAnimations()
        me:ClearCommands_NonBlocking()
        me:ReleaseControl()

        if hero then
            quest:StartCutscene({ HERO = hero, THER = me })
            quest:RunCutscene("CS_OAKVALE_INTRO_THERESA_MEET", true, false)

            if quest:IsObjectInThingsPossession("OBJECT_CHOCOLATE_BOX_UNGIVEABLE", hero) then
                local ans = quest:GiveHeroYesNoQuestion("TEXT_QST_048_GIVE_CHOCOLATE_BOX", "TEXT_OBJECT_HERO_ANSWER_YES", "TEXT_OBJECT_HERO_ANSWER_NO", "")
                if ans < 0 or quest:IsActiveThreadTerminating() then
                    quest:EndCutscene()
                    return
                end

                if ans == 1 then
                    KillGuards(quest)
                    quest:RunCutscene("CS_OAKVALE_INTRO_THERESA_MEET_YES", true, false)

                    quest:SetStateBool("GivenTheresaChocs", true)
                    quest:TakeObjectFromHero("OBJECT_CHOCOLATE_BOX_UNGIVEABLE")
                    local activeQuest = quest:GetActiveQuestName()
                    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_OAKVALE_INTRO_OBJECTIVE_05", "", "")
                    quest:ClearThingHasInformation(me)
                    me:ClearAllActionsIncludingLoopingAnimations()
                    me:ClearCommands_NonBlocking()
                    giftGiven = true
                end
            end

            quest:EndCutscene()
        end

        me:TakeExclusiveControl()
        while not me:AcquireControl() do
            if not quest:NewScriptFrame(me) then return end
        end
        doneIntro = true
        quest:SetStateBool("TheresaDoneIntro", true)
    end

    while true do
        local hasChocs = hero and quest:IsObjectInThingsPossession("OBJECT_CHOCOLATE_BOX_UNGIVEABLE", hero)

        if me:IsTalkedToByHero() and hasChocs then
            me:ClearCommands_NonBlocking()

            if hero then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
            end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            local ans = quest:GiveHeroYesNoQuestion("TEXT_QST_048_GIVE_CHOCOLATE_BOX", "TEXT_OBJECT_HERO_ANSWER_YES", "TEXT_OBJECT_HERO_ANSWER_NO", "")
            if ans < 0 or quest:IsActiveThreadTerminating() then
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                me:ReleaseControl()
                return
            end

            if ans == 1 then
                KillGuards(quest)
                if quest:GetHealth(me) > 0.0 then
                    me:Speak(hero, "TEXT_QST_048_THERESA_HELLO", 0, false, true, false)
                    while me:IsPerformingTask() do
                        if not quest:NewScriptFrame(me) then break end
                    end
                end
                quest:SetStateBool("GivenTheresaChocs", true)
                quest:TakeObjectFromHero("OBJECT_CHOCOLATE_BOX_UNGIVEABLE")
                local activeQuest = quest:GetActiveQuestName()
                quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_OAKVALE_INTRO_OBJECTIVE_05", "", "")
                quest:ClearThingHasInformation(me)
                me:ClearAllActionsIncludingLoopingAnimations()
                me:ClearCommands_NonBlocking()
                giftGiven = true
            else
                if quest:GetHealth(me) > 0.0 then
                    me:Speak(hero, "TEXT_QST_048_THERESA_REALLY_GET_PRESENT", 0, false, true, false)
                    while me:IsPerformingTask() do
                        if not quest:NewScriptFrame(me) then break end
                    end
                end
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

        elseif me:MsgIsPresentedWithItem() then
            local presented = g_PresentedItemName or ""
            me:ClearCommands_NonBlocking()

            if hero then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
            end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if presented == "OBJECT_CHOCOLATE_BOX_UNGIVEABLE" then
                KillGuards(quest)
                if quest:GetHealth(me) > 0.0 then
                    me:Speak(hero, "TEXT_QST_048_THERESA_HELLO", 0, false, true, false)
                    while me:IsPerformingTask() do
                        if not quest:NewScriptFrame(me) then break end
                    end
                end
                quest:SetStateBool("GivenTheresaChocs", true)
                quest:TakeObjectFromHero("OBJECT_CHOCOLATE_BOX_UNGIVEABLE")
                local activeQuest = quest:GetActiveQuestName()
                quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_OAKVALE_INTRO_OBJECTIVE_05", "", "")
                quest:ClearThingHasInformation(me)
                me:ClearAllActionsIncludingLoopingAnimations()
                me:ClearCommands_NonBlocking()
                giftGiven = true
            else
                if quest:GetHealth(me) > 0.0 then
                    me:Speak(hero, "TEXT_QST_048_THERESA_BETTER_PRESENT", 0, false, true, false)
                    while me:IsPerformingTask() do
                        if not quest:NewScriptFrame(me) then break end
                    end
                end
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

        elseif me:IsTalkedToByHero() then
            me:ClearCommands_NonBlocking()

            if hero then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
            end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if giftGiven then
                if quest:GetHealth(me) > 0.0 then
                    me:Speak(hero, "TEXT_QST_048_THERESA_HELLO", 0, false, true, false)
                    while me:IsPerformingTask() do
                        if not quest:NewScriptFrame(me) then break end
                    end
                end
            elseif spoken_already then
                if quest:GetHealth(me) > 0.0 then
                    me:Speak(hero, "TEXT_QST_048_THERESA_REALLY_GET_PRESENT", 0, false, true, false)
                    while me:IsPerformingTask() do
                        if not quest:NewScriptFrame(me) then break end
                    end
                end
            else
                spoken_already = true
                if quest:GetHealth(me) > 0.0 then
                    me:Speak(hero, "TEXT_QST_048_THERESA_GET_PRESENT", 0, false, true, false)
                    while me:IsPerformingTask() do
                        if not quest:NewScriptFrame(me) then break end
                    end
                end
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

        else
            local wasHit = me:MsgIsHitByHero() or me:MsgIsHitByAnySpecialAbilityFromHero()
            if wasHit and not me:MsgIsHitByHealLifeFromHero() then
                if hero then
                    quest:EntitySetThingAsAllyOfThing(me, hero)
                    quest:EntitySetThingAsAllyOfThing(hero, me)
                end
                AddBadDeed(quest, BD_VIOLENCE)

                me:ClearCommands_NonBlocking()

                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)

                if quest:GetHealth(me) > 0.0 then
                    me:Speak(hero, "TEXT_QST_048_THERESA_DONT_HIT", 0, false, true, false)
                    while me:IsPerformingTask() do
                        if not quest:NewScriptFrame(me) then break end
                    end
                end

                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            end
        end

        -- Idle behavior: keep skipping while gift is not yet given
        if not giftGiven then
            if not me:IsPerformingTask() then
                me:PlayCombatAnimation_NonBlocking("SKIP")
            end
        end

        -- Outro check when gift is given and hero reaches exit trigger
        if giftGiven and leavingSisterSwitch then
            if hero and quest:IsDistanceBetweenThingsUnder(hero, leavingSisterSwitch, 2.0) then
                quest:DisplayQuestInfo(false)

                local bullyCounter = quest:GetStateInt("GUIBullyHealthCounter")
                if bullyCounter and bullyCounter >= 0 then
                    quest:RemoveQuestInfoElement(bullyCounter)
                end
                local deedCounter = quest:GetStateInt("GUIGoodDeedCounter")
                if deedCounter and deedCounter >= 0 then
                    quest:RemoveQuestInfoElement(deedCounter)
                end
                local barrelCounter = quest:GetStateInt("GUIBarrelCounter")
                if barrelCounter and barrelCounter >= 0 then
                    quest:RemoveQuestInfoElement(barrelCounter)
                end

                hero = quest:GetHero()
                me:ClearAllActionsIncludingLoopingAnimations()
                me:ClearCommands_NonBlocking()
                me:ReleaseControl()

                quest:StartCutscene({ HERO = hero, Theresa = me })
                quest:RunCutscene("CS_OAKVALE_INTRO_THERESA", true, false)
                quest:PlayAVIMovie("Data\\Video\\1_raid_on_oak_vale_comp.xmv")
                quest:FadeScreenOut(0.5, 0.0)
                quest:OverrideMusic(MUSIC_SET_PRISON, false, false)
                quest:SetStateBool("AttackOver", true)
                quest:EndCutscene()
                return
            end
        end

        if not quest:NewScriptFrame(me) then break end
    end

    me:ReleaseControl()
end
