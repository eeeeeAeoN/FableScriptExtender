-- NOVI_BookTrader.lua
-- Entity script for NOVI_BookTrader (Trader selling chocolates/sweets in Oakvale)
-- Functional parity port of NScript::CQ_NewOakValeIntroScript::CNOVI_BookTrader (Q_NewOakValeIntro.c)

local BD_VIOLENCE = 2
local MORALITY_CHANGE_PER_DEED = 0.001
local SCRIPT_AI_PRIORITY_HIGH = 3
local SCRIPT_AI_PRIORITY_HIGHEST = 5

local function SpeakLine(quest, me, hero, speechKey)
    if not speechKey or speechKey == "" then return end
    if quest:GetHealth(me) > 0.0 then
        me:Speak(hero, speechKey, 0, false, true, false)
        while me:IsPerformingTask() do
            if not quest:NewScriptFrame(me) then break end
        end
    end
end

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

local doneIntro = false

function Init(quest, me)
    quest:Log("NOVI_BookTrader: Init() started.")
    doneIntro = false
    quest:EntitySetAsDamageable(me, false)
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:SetThingHasInformation(me, false, true, false)
    quest:SetIsPushableByHero(me, false)
    quest:EntitySetAsUseMovementInActions(me, false)
    quest:EntitySetDeedReactionsEnabled(me, false)
end

function Main(quest, me)
    quest:Log("NOVI_BookTrader: Main() started.")

    if not quest:NewScriptFrame(me) then return end

    local hero = quest:GetHero()
    local homePos = me:GetHomePos()
    local theresa = quest:GetThingWithScriptName("NOVI_Theresa")

    local function acquirePriority(priority)
        while not me:AcquireControl(priority) do
            if not quest:NewScriptFrame(me) then
                return false
            end
        end
        return true
    end

    local function upgradeToHighest()
        me:ReleaseControl()
        return acquirePriority(SCRIPT_AI_PRIORITY_HIGHEST)
    end

    local function downgradeToHigh()
        me:ReleaseControl()
        return acquirePriority(SCRIPT_AI_PRIORITY_HIGH)
    end

    -- Keep control acquired at HIGH across idle frames so normal villager AI does not turn/move him
    if not acquirePriority(SCRIPT_AI_PRIORITY_HIGH) then return end

    while true do
        -- Return to home position if displaced
        if homePos and quest:GetDistanceBetweenThingAndPos(me, homePos) > 0.1 then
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
            if theresa then
                quest:EntitySetFacingAngleTowardsThing(me, theresa, false)
            end
        end

        local wasHit = me:MsgIsHitByHero() or me:MsgIsHitByAnySpecialAbilityFromHero()
        if wasHit and not me:MsgIsHitByHealLifeFromHero() then
            if hero then
                quest:EntitySetThingAsAllyOfThing(me, hero)
                quest:EntitySetThingAsAllyOfThing(hero, me)
            end
            AddBadDeed(quest, BD_VIOLENCE)

            if not upgradeToHighest() then return end
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            SpeakLine(quest, me, hero, "TEXT_QST_048_TRADER_ON_HIT")

            if theresa then
                quest:EntitySetFacingAngleTowardsThing(me, theresa, false)
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if not downgradeToHigh() then return end

        elseif me:IsTalkedToByHero() then
            if not upgradeToHighest() then return end
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if quest:GetStateBool("GivenSweets") then
                SpeakLine(quest, me, hero, "TEXT_QST_048_TRADER_INTRO_10")
            else
                if doneIntro then
                    SpeakLine(quest, me, hero, "TEXT_QST_048_TRADER_STILL_GOT")
                else
                    SpeakLine(quest, me, hero, "TEXT_QST_048_TRADER_INTRO")
                    doneIntro = true
                end

                local ans = quest:GiveHeroYesNoQuestion("TEXT_QST_048_TRADER_BUY_SWEETS", "TEXT_OBJECT_HERO_ANSWER_YES", "TEXT_OBJECT_HERO_ANSWER_NO", "")
                if ans < 0 or quest:IsActiveThreadTerminating() then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    me:ReleaseControl()
                    return
                end

                if ans == 1 then
                    if quest:GetHeroGold() >= 3 then
                        SpeakLine(quest, me, hero, "TEXT_QST_048_TRADER_GIVES_SWEETS")
                        quest:GiveHeroObject("OBJECT_CHOCOLATE_BOX_UNGIVEABLE", -1, false)
                        quest:GiveHeroGold(-3)
                        local activeQuest = quest:GetActiveQuestName()
                        quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_OAKVALE_INTRO_OBJECTIVE_04", "", "")
                        quest:SetStateBool("GivenSweets", true)
                        quest:ClearThingHasInformation(me)
                    else
                        SpeakLine(quest, me, hero, "TEXT_QST_048_TRADER_NOT_ENOUGH_CASH")
                    end
                else
                    SpeakLine(quest, me, hero, "TEXT_QST_048_TRADER_BUY_LATER")
                end
            end

            if theresa then
                quest:EntitySetFacingAngleTowardsThing(me, theresa, false)
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if not downgradeToHigh() then return end
        end

        local talkTimer = quest:GetStateInt("TalkIntermittentTimer")
        if talkTimer and quest:GetTimer(talkTimer) <= 0 and math.random(1, 200) == 1 then
            if hero and quest:GetDistanceBetweenThings(me, hero) < 20.0 then
                quest:SetTimer(talkTimer, 3)
                local convoID = quest:StartAmbientConversation(me, hero)
                if not upgradeToHighest() then return end
                me:PlayAnimation("ST_OPINION_NEUTRAL_SHOUTING_WITH_HANDS_CUPPED", false, false, true, false, false, true, false)
                quest:AddLineToConversation(convoID, "TEXT_QST_048_TRADER_ROLL_UP", me, hero)
                if not downgradeToHigh() then return end
            end
        end

        if not quest:NewScriptFrame(me) then break end
    end

    me:ReleaseControl()
end
