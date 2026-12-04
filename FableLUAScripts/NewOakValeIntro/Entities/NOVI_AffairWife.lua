-- NOVI_AffairWife.lua
-- Entity script for NOVI_AffairWife (Wife looking for her husband)
-- Functional parity port of NScript::CQ_NewOakValeIntroScript::CNOVI_AffairWife (Q_NewOakValeIntro.c)

local BD_VIOLENCE = 2
local MORALITY_CHANGE_PER_DEED = 0.001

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

local function AddGoodDeed(quest)
    local goodDeeds = (quest:GetStateInt("GoodDeedsPerformed") or 0) + 1
    quest:SetStateInt("GoodDeedsPerformed", goodDeeds)
    local badDeeds = quest:GetStateInt("BadDeedsPerformed") or 0

    quest:GiveHeroMorality(MORALITY_CHANGE_PER_DEED)

    if goodDeeds ~= 1 or badDeeds > 0 then
        quest:DisplayGameInfo("TEXT_QST_048_SCRMSG_DID_GOOD_DEED")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame() then return end
        end
    else
        quest:DisplayGameInfo("TEXT_QST_048_SCRMSG_DID_FIRST_GOOD_DEED")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame() then return end
        end
        quest:AddLogbookTutorialEntry("TEXT_QST_LOG_BASICS_MAP")
    end

    if quest:GetHeroGold() < 3 and not quest:GetStateBool("GivenSweets") then
        local activeQuestName = quest:GetActiveQuestName()
        quest:SetQuestCardObjective(activeQuestName, "TEXT_QUEST_OAKVALE_INTRO_OBJECTIVE_02", "", "")
    end

    local guiGoodDeedCounter = quest:GetStateInt("GUIGoodDeedCounter") or -1
    if guiGoodDeedCounter >= 0 then
        quest:UpdateQuestInfoCounter(guiGoodDeedCounter, goodDeeds, -1)
    end
end

local goingForHusband = false
local forceFirstTimeSpeak = true
local saidRunningLine = false

function Init(quest, me)
    quest:Log("NOVI_AffairWife: Init() started.")
    goingForHusband = false
    forceFirstTimeSpeak = true
    saidRunningLine = false
    me:TakeExclusiveControl()
    quest:EntitySetAsDamageable(me, false)
    quest:EntitySetAsKillable(me, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:SetThingHasInformation(me, false, true, false)
    quest:EntitySetAsUseMovementInActions(me, false)
    quest:SetIsPushableByHero(me, false)
    quest:EntitySetDeedReactionsEnabled(me, false)
end

function Main(quest, me)
    quest:Log("NOVI_AffairWife: Main() started.")

    if not quest:NewScriptFrame(me) then return end

    local hero = quest:GetHero()
    local husband = nil
    local homePos = me:GetPos()

    while true do
        if goingForHusband or quest:GetStateBool("GoingForHusband") then
            goingForHusband = true
            if not husband then
                husband = quest:GetThingWithScriptName("NOVI_AffairMan")
            end
            quest:EntitySetAsUseMovementInActions(me, true)

            local husbandPos = husband and husband:GetPos()
            if husbandPos then
                me:AcquireControl()
                me:MoveToPosition(husbandPos, 2.0, 1)
            end

            quest:ClearThingHasInformation(me)

            while husband and quest:GetDistanceBetweenThings(me, husband) >= 3.0 do
                if not quest:NewScriptFrame(me) then
                    me:ReleaseControl()
                    return
                end

                if not saidRunningLine and homePos then
                    if quest:GetDistanceBetweenThingAndPos(me, homePos) > 10.0 then
                        local runConv = quest:AddNewConversation(me, 0, 0)
                        quest:AddLineToConversation(runConv, "TEXT_QST_048_AFFAIR_WIFE_RUNNING_TO_HUBBY", false, me, nil)
                        saidRunningLine = true
                    end
                end
            end

            me:ClearCommands()
            me:ReleaseControl()
            quest:EntitySetAsUseMovementInActions(me, false)
            local badger_index = 0
            local HaranguingConversation = 0

            while true do
                -- Wait until hero is within 15m
                while quest:GetDistanceBetweenThings(me, hero) >= 15.0 do
                    if not quest:NewScriptFrame(me) then
                        return
                    end
                end

                -- Play argument animation
                me:AcquireControl()
                if math.random(0, 1) == 0 then
                    me:PlayAnimation("ST_ARGUING_POINT_AWAY", false, false, false)
                else
                    me:PlayAnimation("ST_ARGUING_POINT_AT", false, false, false)
                end

                while true do
                    while me:IsPerformingTask() do
                        if not quest:NewScriptFrame(me) then
                            me:ReleaseControl()
                            return
                        end

                        if husband then
                            quest:EntitySetFacingAngleTowardsThing(me, husband, false)
                        end

                        local wasHit = me:MsgIsHitByHero() or me:MsgIsHitByAnySpecialAbilityFromHero()
                        if wasHit and not me:MsgIsHitByHealLifeFromHero() then
                            if hero then
                                quest:EntitySetThingAsAllyOfThing(me, hero)
                                quest:EntitySetThingAsAllyOfThing(hero, me)
                            end
                            AddBadDeed(quest, BD_VIOLENCE)

                            quest:StartMovieSequence()
                            quest:PauseAllNonScriptedEntities(true)

                            if quest:GetHealth(me) > 0.0 and hero then
                                me:AcquireControl(5)
                                me:Speak(hero, "TEXT_QST_048_AFFAIR_WIFE_ON_HIT", 0, false, true, false)
                                while me:IsPerformingTask() do
                                    if not quest:NewScriptFrame(me) then
                                        quest:PauseAllNonScriptedEntities(false)
                                        me:ReleaseControl()
                                        return
                                    end
                                end
                                me:ReleaseControl()
                            end

                            if husband then
                                quest:EntitySetFacingAngleTowardsThing(me, husband, false)
                            end
                            quest:PauseAllNonScriptedEntities(false)
                            quest:EndMovieSequence()
                        end

                        if me:IsTalkedToByHero() then
                            me:ClearAllActions()
                            me:ClearCommands()

                            quest:StartMovieSequence()
                            quest:PauseAllNonScriptedEntities(true)

                            if quest:GetHealth(me) > 0.0 and hero then
                                me:AcquireControl(5)
                                me:Speak(hero, "TEXT_QST_048_AFFAIR_WIFE_THANKYOU_SINGLE", 0, false, true, false)
                                while me:IsPerformingTask() do
                                    if not quest:NewScriptFrame(me) then
                                        quest:PauseAllNonScriptedEntities(false)
                                        me:ReleaseControl()
                                        return
                                    end
                                end
                                me:ReleaseControl()
                            end

                            if husband then
                                quest:EntitySetFacingAngleTowardsThing(me, husband, false)
                            end
                            quest:PauseAllNonScriptedEntities(false)
                            quest:EndMovieSequence()
                        end
                    end
                    me:ReleaseControl()

                    if HaranguingConversation == 0 or not quest:IsConversationActive(HaranguingConversation) then
                        HaranguingConversation = quest:AddNewConversation(me, 0, 0)
                        if husband then
                            quest:AddPersonToConversation(HaranguingConversation, husband)
                        end

                        badger_index = badger_index + 10
                        local badgerKey = "TEXT_QST_048_AFFAIR_WIFE_WHATS_THIS_" .. badger_index
                        if not quest:TextEntryExists(badgerKey) then
                            badger_index = 10
                            badgerKey = "TEXT_QST_048_AFFAIR_WIFE_WHATS_THIS_10"
                        end

                        quest:AddLineToConversation(HaranguingConversation, badgerKey, false, me, husband)
                        if math.random(0, 1) == 0 then
                            quest:AddLineToConversation(HaranguingConversation, "TEXT_QST_048_AFFAIRMAN_IN_TROUBLE", false, husband, me)
                        end
                    end

                    if not quest:NewScriptFrame(me) then
                        return
                    end

                    -- Check if distance to hero is still under 15m; if not, loop outer wait
                    if quest:GetDistanceBetweenThings(me, hero) >= 15.0 then
                        break
                    end
                end
            end
        end

        local wasHit = me:MsgIsHitByHero() or me:MsgIsHitByAnySpecialAbilityFromHero()
        if wasHit and not me:MsgIsHitByHealLifeFromHero() then
            if hero then
                quest:EntitySetThingAsAllyOfThing(me, hero)
                quest:EntitySetThingAsAllyOfThing(hero, me)
            end
            AddBadDeed(quest, BD_VIOLENCE)

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if quest:GetHealth(me) > 0.0 and hero then
                me:AcquireControl(5)
                me:Speak(hero, "TEXT_QST_048_AFFAIR_WIFE_ON_HIT", 0, false, true, false)
                while me:IsPerformingTask() do
                    if not quest:NewScriptFrame(me) then
                        quest:PauseAllNonScriptedEntities(false)
                        me:ReleaseControl()
                        return
                    end
                end
                me:ReleaseControl()
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

        elseif me:IsTalkedToByHero() then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            me:AcquireControl(5)
            if quest:GetHealth(me) > 0.0 and hero then
                me:Speak(hero, "TEXT_QST_048_AFFAIR_WIFE_LAYABOUT", 0, false, true, false)
                while me:IsPerformingTask() do
                    if not quest:NewScriptFrame(me) then
                        quest:PauseAllNonScriptedEntities(false)
                        me:ReleaseControl()
                        return
                    end
                end
            end

            if quest:GetStateBool("HeroDiscoveredInfidelity") then
                local ans = quest:GiveHeroYesNoQuestion(
                    "TEXT_QST_048_AFFAIR_WIFE_QUESTION",
                    "TEXT_OBJECT_HERO_ANSWER_YES",
                    "TEXT_OBJECT_HERO_ANSWER_NO",
                    ""
                )

                if ans == 1 then
                    if quest:GetHealth(me) > 0.0 and hero then
                        me:Speak(hero, "TEXT_QST_048_AFFAIR_WIFE_THANKYOU", 0, false, true, false)
                        while me:IsPerformingTask() do
                            if not quest:NewScriptFrame(me) then
                                quest:PauseAllNonScriptedEntities(false)
                                me:ReleaseControl()
                                return
                            end
                        end
                    end
                    AddGoodDeed(quest)
                    goingForHusband = true
                    quest:SetStateBool("GoingForHusband", true)
                else
                    if quest:GetHealth(me) > 0.0 and hero then
                        me:Speak(hero, "TEXT_QST_048_AFFAIR_WIFE_PLEA", 0, false, true, false)
                        while me:IsPerformingTask() do
                            if not quest:NewScriptFrame(me) then
                                quest:PauseAllNonScriptedEntities(false)
                                me:ReleaseControl()
                                return
                            end
                        end
                    end
                end
            end

            me:ReleaseControl()
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end

        local talkTimer = quest:GetStateInt("TalkIntermittentTimer")
        local timerActive = (talkTimer and quest:GetTimer(talkTimer) > 0)
        if not timerActive and (forceFirstTimeSpeak or math.random(1, 500) == 1) then
            if hero and quest:GetDistanceBetweenThings(me, hero) < 5.0 then
                if talkTimer then
                    quest:SetTimer(talkTimer, 3)
                end
                forceFirstTimeSpeak = false

                local conv = quest:AddNewConversation(me, 0, 0)
                quest:AddPersonToConversation(conv, hero)
                quest:AddLineToConversation(conv, "TEXT_QST_048_AFFAIR_WIFE_WHERES_HUSBAND", false, me, hero)
            end
        end

        if not quest:NewScriptFrame(me) then break end
    end
end

