-- NOVI_TeddyGirl.lua
-- Entity script for NOVI_TeddyGirl (Girl whose teddy bear was taken)
-- Functional parity port of NScript::CQ_NewOakValeIntroScript::CNOVI_TeddyGirl (Q_NewOakValeIntro.c)

local BD_VIOLENCE = 2

local function SpeakLine(quest, me, hero, speechKey)
    if not speechKey or speechKey == "" then return end
    if quest:GetHealth(me) > 0.0 and hero then
        me:Speak(hero, speechKey, 0, false, true, false)
        while me:IsPerformingTask() do
            if not quest:NewScriptFrame(me) then break end
        end
    end
end

local function DoSpeak(quest, me, hero, speechKey)
    if not speechKey or speechKey == "" then return end
    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    SpeakLine(quest, me, hero, speechKey)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
end

local function GivenTeddy(quest, me)
    quest:TakeObjectFromHero("OBJECT_TEDDY_BEAR_UNGIVEABLE")
    quest:SetStateBool("FoundTeddy", true)

    local goodDeeds = (quest:GetStateInt("GoodDeedsPerformed") or 0) + 1
    quest:SetStateInt("GoodDeedsPerformed", goodDeeds)
    local badDeeds = quest:GetStateInt("BadDeedsPerformed") or 0
    quest:GiveHeroMorality(0.001)

    if goodDeeds == 1 and badDeeds == 0 then
        quest:DisplayGameInfo("TEXT_QST_048_SCRMSG_DID_FIRST_GOOD_DEED")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame(me) then break end
        end
        quest:AddLogbookTutorialEntry("TEXT_QST_LOG_BASICS_MAP")
    else
        quest:DisplayGameInfo("TEXT_QST_048_SCRMSG_DID_GOOD_DEED")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame(me) then break end
        end
    end

    if quest:GetHeroGold() < 3 and not quest:GetStateBool("GivenSweets") then
        local activeQuestName = quest:GetActiveQuestName()
        quest:SetQuestCardObjective(activeQuestName, "TEXT_QUEST_OAKVALE_INTRO_OBJECTIVE_02", "", "")
    end

    local guiGoodDeedCounter = quest:GetStateInt("GUIGoodDeedCounter") or -1
    if guiGoodDeedCounter >= 0 then
        quest:UpdateQuestInfoCounter(guiGoodDeedCounter, goodDeeds, -1)
    end

    quest:ClearThingHasInformation(me)
    quest:SetMasterGameState("TeddySolution", "B")
end

local function AddBadDeed(quest, me, whichDeed)
    local badDeeds = (quest:GetStateInt("BadDeedsPerformed") or 0) + 1
    quest:SetStateInt("BadDeedsPerformed", badDeeds)
    local goodDeeds = quest:GetStateInt("GoodDeedsPerformed") or 0

    quest:GiveHeroMorality(-0.001)

    local alreadyDone = quest:GetStateBool("WhichBadDeedsPerformed_" .. whichDeed) or false

    if badDeeds == 1 and goodDeeds == 0 then
        quest:DisplayGameInfo("TEXT_QST_048_SCRMSG_DID_FIRST_BAD_DEED")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame(me) then return end
        end
        quest:AddLogbookTutorialEntry("TEXT_QST_LOG_BASICS_MAP")
        quest:SetStateBool("WhichBadDeedsPerformed_" .. whichDeed, true)
        return
    end

    if not alreadyDone then
        quest:DisplayGameInfo("TEXT_QST_048_SCRMSG_DID_BAD_DEED")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame(me) then return end
        end
        quest:SetStateBool("WhichBadDeedsPerformed_" .. whichDeed, true)
    end
end

function Init(quest, me)
    quest:Log("NOVI_TeddyGirl: Init() started.")
    quest:EntitySetAsDamageable(me, false)
    quest:EntitySetAsKillable(me, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:SetThingHasInformation(me, false, true, false)
end

function Main(quest, me)
    quest:Log("NOVI_TeddyGirl: Main() started.")

    if not quest:NewScriptFrame(me) then return end

    local hero = quest:GetHero()
    local bully = quest:GetThingWithScriptName("NOVI_Bully")
    local doneIntro = false
    local foundTeddy = false
    local heroHitMe = false

    while true do
        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end

        -- Check if attacked by hero
        local wasHit = me:MsgIsHitByHero() or me:MsgIsHitByAnySpecialAbilityFromHero()
        if wasHit and not me:MsgIsHitByHealLifeFromHero() then
            heroHitMe = true
            if hero then
                quest:EntitySetThingAsAllyOfThing(me, hero)
                quest:EntitySetThingAsAllyOfThing(hero, me)
            end
            AddBadDeed(quest, me, BD_VIOLENCE)

            me:AcquireControl()
            DoSpeak(quest, me, hero, "TEXT_QST_048_TEDDYGIRL_DONT_HIT")
            me:ReleaseControl()
        end

        -- Check if Bully destroyed teddy and girl sees him nearby
        if quest:GetStateBool("SpokeAboutFindingTeddy") and bully then
            if quest:IsDistanceBetweenThingsUnder(me, bully, 10.0) then
                local conv = quest:AddNewConversation(me, 0, 0)
                quest:AddPersonToConversation(conv, hero)
                quest:AddLineToConversation(conv, "TEXT_QST_048_TEDDYGIRL_TEDDY_RUINED", 0, me, hero)
                quest:SetMasterGameState("TeddySolution", "C")
                me:AcquireControl()
                local runawaypoint = quest:GetThingWithScriptName("NOVI_AffairWife")
                if runawaypoint then
                    me:MoveToThing(runawaypoint, 3.0, true)
                end
                while true do
                    local pos = me:GetPos()
                    if not quest:IsCameraPosOnScreen(pos) or quest:IsDistanceBetweenThingsOver(me, hero, 20.0) then
                        break
                    end
                    if not quest:NewScriptFrame(me) then break end
                end
                quest:RemoveThing(me, false, true)
                me:ReleaseControl()
                return
            end
        end

        -- Check if presented with item
        if me:MsgIsPresentedWithItem() then
            local presented = g_PresentedItemName or ""
            if presented == "OBJECT_TEDDY_BEAR_UNGIVEABLE" then
                doneIntro = true
                me:AcquireControl()
                if hero then
                    quest:EntitySetFacingAngleTowardsThing(me, hero)
                end
                DoSpeak(quest, me, hero, "TEXT_QST_048_TEDDYGIRL_FOUND_TEDDY")
                GivenTeddy(quest, me)
                foundTeddy = true
                me:ReleaseControl()
            else
                if not foundTeddy and not quest:GetStateBool("FoundTeddy") then
                    me:AcquireControl()
                    if hero then
                        quest:EntitySetFacingAngleTowardsThing(me, hero)
                    end
                    DoSpeak(quest, me, hero, "TEXT_QST_048_TEDDYGIRL_DONT_WANT")
                    me:ReleaseControl()
                end
            end
        end

        -- Check if talked to by hero
        if me:IsTalkedToByHero() then
            me:AcquireControl()
            if hero then
                quest:EntitySetFacingAngleTowardsThing(me, hero)
            end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            local heroHasTeddy = quest:IsObjectInHeroPossession("OBJECT_TEDDY_BEAR_UNGIVEABLE")

            if heroHasTeddy then
                if not doneIntro then
                    if heroHitMe then
                        SpeakLine(quest, me, hero, "TEXT_QST_048_TEDDYGIRL_PLEA_POST_BEATEN")
                    else
                        SpeakLine(quest, me, hero, "TEXT_QST_048_TEDDYGIRL_LOST_TEDDY")
                    end
                    doneIntro = true
                end

                local ans = quest:GiveHeroYesNoQuestion("TEXT_QST_048_GIVE_TEDDY_TO_GIRL", "TEXT_OBJECT_HERO_ANSWER_YES", "TEXT_OBJECT_HERO_ANSWER_NO", "")
                if ans == 1 then
                    SpeakLine(quest, me, hero, "TEXT_QST_048_TEDDYGIRL_FOUND_TEDDY")
                    GivenTeddy(quest, me)
                    foundTeddy = true
                else
                    SpeakLine(quest, me, hero, "TEXT_QST_048_TEDDYGIRL_REPEAT_PLEA")
                end

            else
                if not foundTeddy and not quest:GetStateBool("FoundTeddy") and heroHitMe then
                    SpeakLine(quest, me, hero, "TEXT_QST_048_TEDDYGIRL_PLEA_POST_BEATEN")
                    doneIntro = true
                elseif not doneIntro then
                    doneIntro = true
                    SpeakLine(quest, me, hero, "TEXT_QST_048_TEDDYGIRL_LOST_TEDDY")
                elseif foundTeddy or quest:GetStateBool("FoundTeddy") then
                    SpeakLine(quest, me, hero, "TEXT_QST_048_TEDDYGIRL_REPEAT_FOUND")
                elseif quest:GetStateBool("TeddyRuined") then
                    SpeakLine(quest, me, hero, "TEXT_QST_048_TEDDYGIRL_BAD_FEELING")
                    quest:ClearThingHasInformation(me)
                else
                    SpeakLine(quest, me, hero, "TEXT_QST_048_TEDDYGIRL_REPEAT_PLEA")
                end
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

            me:ReleaseControl()
        end
    end
end
