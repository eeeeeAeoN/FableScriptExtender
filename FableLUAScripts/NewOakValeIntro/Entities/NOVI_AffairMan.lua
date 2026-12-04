-- NOVI_AffairMan.lua
-- Entity script for NOVI_AffairMan (Man having an affair behind the houses)
-- Functional parity port of NScript::CQ_NewOakValeIntroScript::CNOVI_AffairMan (Q_NewOakValeIntro.c)

local BD_VIOLENCE = 2
local BD_CONCEALED_AFFAIR = 4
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

local badgerIndex = 0
local saidFirstRangedComment = false

function Init(quest, me)
    quest:Log("NOVI_AffairMan: Init() started.")
    badgerIndex = 0
    saidFirstRangedComment = false
    me:TakeExclusiveControl()
    quest:EntitySetAsDamageable(me, false)
    quest:EntitySetAsKillable(me, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:SetIsPushableByHero(me, false)
    quest:EntitySetAsUseMovementInActions(me, false)
    quest:SetThingHasInformation(me, false, false, false)
end

function Main(quest, me)
    quest:Log("NOVI_AffairMan: Main() started.")

    if not quest:NewScriptFrame(me) then return end

    me:TakeExclusiveControl()
    while not me:AcquireControl() do
        if not quest:NewScriptFrame(me) then return end
    end

    local hero = quest:GetHero()
    local affairWoman = quest:GetThingWithScriptName("NOVI_AffairWoman")
    local affairWife = quest:GetThingWithScriptName("NOVI_AffairWife")
    local affairConversation = 0
    local homePos = me:GetPos()

    while true do
        if not affairWoman then
            affairWoman = quest:GetThingWithScriptName("NOVI_AffairWoman")
        end
        if not affairWife then
            affairWife = quest:GetThingWithScriptName("NOVI_AffairWife")
        end

        local wasHit = me:MsgIsHitByHero() or me:MsgIsHitByAnySpecialAbilityFromHero()
        if wasHit and not me:MsgIsHitByHealLifeFromHero() then
            me:ClearAllActions()
            me:ClearCommands()
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if quest:GetHealth(me) > 0.0 and hero then
                me:Speak(hero, "TEXT_QST_048_AFFAIRMAN_ON_HIT", 0, false, true, false)
                while me:IsPerformingTask() do
                    if not quest:NewScriptFrame(me) then
                        quest:PauseAllNonScriptedEntities(false)
                        me:ReleaseControl()
                        return
                    end
                end
            end

            AddBadDeed(quest, BD_VIOLENCE)
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

        elseif me:IsTalkedToByHero() then
            me:ClearAllActions()
            me:ClearCommands()
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if affairWife and quest:GetDistanceBetweenThings(me, affairWife) < 5.0 then
                if quest:GetStateBool("HeroAgreedToKeepQuiet") then
                    if quest:GetHealth(me) > 0.0 and hero then
                        me:Speak(hero, "TEXT_QST_048_AFFAIRMAN_HAD_A_DEAL", 0, false, true, false)
                        while me:IsPerformingTask() do
                            if not quest:NewScriptFrame(me) then
                                quest:PauseAllNonScriptedEntities(false)
                                me:ReleaseControl()
                                return
                            end
                        end
                    end
                elseif quest:GetStateBool("HeroSaidHeWouldReportMan") then
                    if quest:GetHealth(me) > 0.0 and hero then
                        me:Speak(hero, "TEXT_QST_048_AFFAIRMAN_SOME_NERVE", 0, false, true, false)
                        while me:IsPerformingTask() do
                            if not quest:NewScriptFrame(me) then
                                quest:PauseAllNonScriptedEntities(false)
                                me:ReleaseControl()
                                return
                            end
                        end
                    end
                else
                    if quest:GetHealth(me) > 0.0 and hero then
                        me:Speak(hero, "TEXT_QST_048_AFFAIRMAN_HOW_FIND_OUT", 0, false, true, false)
                        while me:IsPerformingTask() do
                            if not quest:NewScriptFrame(me) then
                                quest:PauseAllNonScriptedEntities(false)
                                me:ReleaseControl()
                                return
                            end
                        end
                    end
                end
                quest:ClearThingHasInformation(me)

            elseif quest:GetStateBool("AffairManEncounterOver") then
                if quest:GetHealth(me) > 0.0 and hero then
                    me:Speak(hero, "TEXT_QST_048_AFFAIRMAN_SHOO", 0, false, true, false)
                    while me:IsPerformingTask() do
                        if not quest:NewScriptFrame(me) then
                            quest:PauseAllNonScriptedEntities(false)
                            me:ReleaseControl()
                            return
                        end
                    end
                end

            else
                if affairWoman and hero then
                    quest:EntitySetFacingAngleTowardsThing(affairWoman, hero, false)
                end

                if quest:GetHealth(me) > 0.0 and hero then
                    me:Speak(hero, "TEXT_QST_048_AFFAIRMAN_INTRO", 0, false, true, false)
                    while me:IsPerformingTask() do
                        if not quest:NewScriptFrame(me) then
                            quest:PauseAllNonScriptedEntities(false)
                            me:ReleaseControl()
                            return
                        end
                    end
                end

                quest:SetStateBool("HeroDiscoveredInfidelity", true)

                local ans = quest:GiveHeroYesNoQuestion(
                    "TEXT_QST_048_AFFAIRMAN_QUESTION_WILL_YOU_TELL",
                    "TEXT_OBJECT_HERO_ANSWER_YES",
                    "TEXT_OBJECT_HERO_ANSWER_NO",
                    ""
                )

                if ans == 1 then
                    if quest:GetHealth(me) > 0.0 and hero then
                        me:Speak(hero, "TEXT_QST_048_AFFAIRMAN_GOOD_LAD", 0, false, true, false)
                        while me:IsPerformingTask() do
                            if not quest:NewScriptFrame(me) then
                                quest:PauseAllNonScriptedEntities(false)
                                me:ReleaseControl()
                                return
                            end
                        end
                    end
                    AddBadDeed(quest, BD_CONCEALED_AFFAIR)
                    quest:GiveHeroGold(1)
                    quest:SetStateBool("HeroAgreedToKeepQuiet", true)
                else
                    if quest:GetHealth(me) > 0.0 and hero then
                        me:Speak(hero, "TEXT_QST_048_AFFAIRMAN_DONT_TELL", 0, false, true, false)
                        while me:IsPerformingTask() do
                            if not quest:NewScriptFrame(me) then
                                quest:PauseAllNonScriptedEntities(false)
                                me:ReleaseControl()
                                return
                            end
                        end
                    end
                    quest:SetStateBool("HeroSaidHeWouldReportMan", true)
                end

                quest:ClearThingHasInformation(me)
                quest:SetStateBool("AffairManEncounterOver", true)
            end

            if affairWoman and quest:IsAlive(affairWoman) then
                quest:EntitySetFacingAngleTowardsThing(me, affairWoman, false)
                quest:EntitySetFacingAngleTowardsThing(affairWoman, me, false)
            elseif affairWife and quest:IsAlive(affairWife) then
                quest:EntitySetFacingAngleTowardsThing(me, affairWife, false)
                quest:EntitySetFacingAngleTowardsThing(affairWife, me, false)
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

        elseif not me:IsPerformingTask() then
            -- Ambient / Wife proximity / Affair interaction
            if affairWife and quest:GetDistanceBetweenThings(me, affairWife) < 5.0 then
                quest:EntitySetFacingAngleTowardsThing(me, affairWife, false)
                if math.random(1, 50) == 1 then
                    me:PlayAnimation("ST_OPINION_FEAR_IDLE_COWERING", false, false, true)
                end
            else
                local distToHome = (homePos and quest:GetDistanceBetweenThingAndPos(me, homePos)) or 0.0
                if distToHome > 2.0 and homePos then
                    -- Return to home pos if drifted further than 2m
                    while quest:GetDistanceBetweenThingAndPos(me, homePos) > 2.0 do
                        me:MoveToPosition(homePos, 0.0)
                        while me:IsPerformingTask() do
                            if not quest:NewScriptFrame(me) then
                                me:ReleaseControl()
                                return
                            end
                        end
                        if not quest:NewScriptFrame(me) then
                            me:ReleaseControl()
                            return
                        end
                    end
                else
                    -- At home (within 2.0m): run conversation/kiss
                    local convActive = (affairConversation ~= 0 and quest:IsConversationActive(affairConversation))
                    local skipRanged = (saidFirstRangedComment and (math.random(1, 100) ~= 1))
                    local womanClose = (affairWoman and quest:GetDistanceBetweenThings(me, affairWoman) < 2.0)

                    if not convActive and not skipRanged and womanClose and hero then
                        local distToHero = quest:GetDistanceBetweenThings(me, hero)
                        if distToHero < 5.0 then
                            affairConversation = quest:AddNewConversation(me, 0, 0)
                            if affairWoman then
                                quest:AddPersonToConversation(affairConversation, affairWoman)
                            end

                            badgerIndex = badgerIndex + 10
                            if badgerIndex > 50 then
                                badgerIndex = 10
                            end

                            local badgerStringHim = "TEXT_QST_048_AFFAIRMAN_DIRTY_WORDS_NEAR_" .. badgerIndex
                            local badgerStringHer = "TEXT_QST_048_AFFAIRWOMAN_DIRTY_WORDS_NEAR_" .. badgerIndex

                            if badgerIndex == 10 then
                                if affairWoman then
                                    quest:AddLineToConversation(affairConversation, badgerStringHer, false, affairWoman, me)
                                    quest:AddLineToConversation(affairConversation, badgerStringHim, false, me, affairWoman)
                                end
                            else
                                if affairWoman then
                                    quest:AddLineToConversation(affairConversation, badgerStringHim, false, me, affairWoman)
                                    quest:AddLineToConversation(affairConversation, badgerStringHer, false, affairWoman, me)
                                end
                            end

                            quest:SetStateBool("HeroDiscoveredInfidelity", true)

                        elseif distToHero < 13.0 then
                            saidFirstRangedComment = true
                            affairConversation = quest:AddNewConversation(me, 0, 0)
                            if affairWoman then
                                quest:AddPersonToConversation(affairConversation, affairWoman)
                            end

                            badgerIndex = badgerIndex + 10
                            if badgerIndex > 50 then
                                badgerIndex = 10
                            end

                            local badgerStringHim = "TEXT_QST_048_AFFAIRMAN_SCRMSG_DIRTY_WORDS_" .. badgerIndex
                            local badgerStringHer = "TEXT_QST_048_AFFAIRWOMAN_DIRTY_WORDS_" .. badgerIndex

                            if affairWoman then
                                quest:AddLineToConversation(affairConversation, badgerStringHim, false, me, affairWoman)
                                quest:AddLineToConversation(affairConversation, badgerStringHer, false, affairWoman, me)
                            end
                        end
                    end

                    -- Kiss / Hug animation with AffairWoman if not currently talking
                    if not quest:GetStateBool("TalkingToWoman") and affairWoman then
                        quest:Pause(0.4)
                        quest:EntitySetFacingAngleTowardsThing(me, affairWoman, true)
                        quest:EntitySetFacingAngleTowardsThing(affairWoman, me, true)

                        if math.random(0, 1) == 0 then
                            quest:SetStateBool("ReceiveKiss", true)
                            me:PlayAnimation("GIVE_KISS", false, false, true)
                        else
                            quest:SetStateBool("ReceiveHug", true)
                            me:PlayAnimation("GIVE_HUG", false, false, true)
                        end
                    end
                end
            end
        end

        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            break
        end
    end
end

