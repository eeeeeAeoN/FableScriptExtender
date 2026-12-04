-- NOVI_Bully.lua
-- Entity script for NOVI_Bully (Oakvale bully harassing the victim kid)
-- Functional parity port of NScript::CQ_NewOakValeIntroScript::CNOVI_Bully (Q_NewOakValeIntro.c)

local INITIAL_HEALTH = 4
local BD_TEDDY_TO_BULLY = 3
local MORALITY_CHANGE_PER_DEED = 0.001

local function AddGoodDeed(quest, me)
    local goodDeeds = (quest:GetStateInt("GoodDeedsPerformed") or 0) + 1
    quest:SetStateInt("GoodDeedsPerformed", goodDeeds)
    local badDeeds = quest:GetStateInt("BadDeedsPerformed") or 0

    quest:GiveHeroMorality(MORALITY_CHANGE_PER_DEED)

    if goodDeeds == 1 and badDeeds == 0 then
        quest:DisplayGameInfo("TEXT_QST_048_SCRMSG_DID_FIRST_GOOD_DEED")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame(me) then return end
        end
        quest:AddLogbookTutorialEntry("TEXT_QST_LOG_BASICS_MAP")
    else
        quest:DisplayGameInfo("TEXT_QST_048_SCRMSG_DID_GOOD_DEED")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame(me) then return end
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
end

local function AddBadDeed(quest, me, whichDeed)
    local badDeeds = (quest:GetStateInt("BadDeedsPerformed") or 0) + 1
    quest:SetStateInt("BadDeedsPerformed", badDeeds)
    local goodDeeds = quest:GetStateInt("GoodDeedsPerformed") or 0

    quest:GiveHeroMorality(-MORALITY_CHANGE_PER_DEED)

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

local function GivenTeddy(quest, me)
    quest:GiveHeroGold(1)
    quest:TakeObjectFromHero("OBJECT_TEDDY_BEAR_UNGIVEABLE")
    quest:SetStateBool("SpokeAboutFindingTeddy", true)
    quest:SetStateBool("TeddyRuined", true)
    AddBadDeed(quest, me, BD_TEDDY_TO_BULLY)
end

local function DoSpeak(quest, me, hero, speechKey)
    if not speechKey or speechKey == "" then return end
    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    if quest:GetHealth(me) > 0.0 then
        me:Speak(hero, speechKey, 0, false, true, false)
        while me:IsPerformingScriptTask() do
            if not quest:NewScriptFrame(me) then break end
        end
    end
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
end

function Init(quest, me)
    quest:Log("NOVI_Bully: Init() started.")
    quest:EntitySetAsDamageable(me, false)
    quest:EntitySetAsKillable(me, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:SetThingHasInformation(me, false, false, false)
    quest:SetIsPushableByHero(me, false)
end

function Main(quest, me)
    quest:Log("NOVI_Bully: Main() started.")

    if not quest:NewScriptFrame(me) then return end

    me:AcquireControl()

    local hero = quest:GetHero()
    if hero then
        quest:EntitySetThingAsAllyOfThing(me, hero)
    end

    local homePos = me:GetHomePos()
    if homePos and quest:GetDistanceBetweenThingAndPos(me, homePos) > 2.0 then
        me:MoveToPosition(homePos, 0.0, 1)
        while me:IsPerformingTask() do
            if not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end
    end

    local victim = quest:GetThingWithScriptName("NOVI_Victim")
    while not victim do
        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
        victim = quest:GetThingWithScriptName("NOVI_Victim")
    end

    local doneIntro = false
    local hitsTaken = 0
    local guiBullyHealthCounter = -1
    local spokenOnFirstProximity = false
    local saidPieceAboutAttackingVictim = false
    local intimidateSpeechLoop = 10
    local talkTimer = quest:GetStateInt("TalkIntermittentTimer")

    while true do
        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end

        -- 1. Check if presented with item
        if me:MsgIsPresentedWithItem() then
            local presented = g_PresentedItemName or ""
            if presented == "OBJECT_TEDDY_BEAR_UNGIVEABLE" and not quest:GetStateBool("TeddyRuined") then
                if hero then
                    quest:EntitySetFacingAngleTowardsThing(me, hero)
                end
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)

                quest:SetStateBool("VictimComplainsAboutLosingTeddy", true)
                while quest:GetStateBool("VictimComplainsAboutLosingTeddy") do
                    if not quest:NewScriptFrame(me) then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        me:ReleaseControl()
                        return
                    end
                end

                if quest:GetHealth(me) > 0.0 then
                    me:Speak(hero, "TEXT_QST_048_BULLY_FOUND_TEDDY_TWO", 0, false, true, false)
                end

                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()

                GivenTeddy(quest, me)
                quest:ClearThingHasInformation(me)
            else
                if hero then
                    quest:EntitySetFacingAngleTowardsThing(me, hero)
                end
                DoSpeak(quest, me, hero, "TEXT_QST_048_BULLY_DONT_WANT")
            end
        end

        -- 2. Check if hero talks to bully
        if me:IsTalkedToByHero() then
            if hero then
                quest:EntitySetFacingAngleTowardsThing(me, hero)
            end

            local heroHasTeddy = quest:IsObjectInHeroPossession("OBJECT_TEDDY_BEAR_UNGIVEABLE") and not quest:GetStateBool("TeddyRuined")

            if heroHasTeddy then
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                if quest:GetHealth(me) > 0.0 then
                    me:Speak(hero, "TEXT_QST_048_BULLY_FOUND_TEDDY_ONE", 0, false, true, false)
                    while me:IsPerformingScriptTask() do
                        if not quest:NewScriptFrame(me) then
                            quest:PauseAllNonScriptedEntities(false)
                            quest:EndMovieSequence()
                            me:ReleaseControl()
                            return
                        end
                    end
                end
                local ans = quest:GiveHeroYesNoQuestion("TEXT_QST_048_GIVE_TEDDY_TO_BULLY", "TEXT_OBJECT_HERO_ANSWER_YES", "TEXT_OBJECT_HERO_ANSWER_NO", "")
                if ans == 1 then
                    quest:SetStateBool("VictimComplainsAboutLosingTeddy", true)
                    while quest:GetStateBool("VictimComplainsAboutLosingTeddy") do
                        if not quest:NewScriptFrame(me) then
                            quest:PauseAllNonScriptedEntities(false)
                            quest:EndMovieSequence()
                            me:ReleaseControl()
                            return
                        end
                    end
                    if quest:GetHealth(me) > 0.0 then
                        me:Speak(hero, "TEXT_QST_048_BULLY_FOUND_TEDDY_TWO", 0, false, true, false)
                        while me:IsPerformingScriptTask() do
                            if not quest:NewScriptFrame(me) then
                                quest:PauseAllNonScriptedEntities(false)
                                quest:EndMovieSequence()
                                me:ReleaseControl()
                                return
                            end
                        end
                    end
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    GivenTeddy(quest, me)
                    quest:ClearThingHasInformation(me)
                else
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                end
            elseif not doneIntro then
                DoSpeak(quest, me, hero, "TEXT_QST_048_BULLY_GET_LOST")
                doneIntro = true
            elseif quest:GetStateBool("HeroAttackedVictim") then
                if not saidPieceAboutAttackingVictim then
                    DoSpeak(quest, me, hero, "TEXT_QST_048_BULLY_IN_COMMON")
                    saidPieceAboutAttackingVictim = true
                elseif hitsTaken >= 3 then
                    DoSpeak(quest, me, hero, "TEXT_QST_048_BULLY_DONT_HIT_ME")
                else
                    DoSpeak(quest, me, hero, "TEXT_QST_048_BULLY_NASTY_STREAK")
                end
            else
                DoSpeak(quest, me, hero, "TEXT_QST_048_BULLY_BADGERING")
            end
        end

        -- 2. Check if hero hits bully
        local wasHit = me:MsgIsHitByHero() or me:MsgIsHitByAnySpecialAbilityFromHero()
        if wasHit and not me:MsgIsHitByHealLifeFromHero() then
            if guiBullyHealthCounter < 0 then
                local greenColor = { R = 0, G = 255, B = 0, A = 255 }
                local redColor   = { R = 255, G = 0, B = 0, A = 255 }
                guiBullyHealthCounter = quest:AddQuestInfoBar(INITIAL_HEALTH, 0.0, greenColor, redColor, "HUD_QUEST_ICON_GRANDSON", "", 1.0)
                quest:SetStateInt("GUIBullyHealthCounter", guiBullyHealthCounter)
            end

            if hero then
                quest:EntitySetThingAsAllyOfThing(me, hero)
                quest:EntitySetThingAsAllyOfThing(hero, me)
            end

            hitsTaken = hitsTaken + 1

            if hitsTaken >= INITIAL_HEALTH then
                quest:SetStateBool("BullySubdued", true)

                if guiBullyHealthCounter >= 0 then
                    quest:RemoveQuestInfoElement(guiBullyHealthCounter)
                end

                -- Release control and wait for victim to release control
                me:ReleaseControl()
                while not quest:GetStateBool("VictimReleasedControl") do
                    if not quest:NewScriptFrame(me) then return end
                end

                -- Run cutscenes with exact actors: HERO, BRAT, BULLY
                local bratLine = quest:GetStateBool("HeroAttackedVictim") and "TEXT_QST_048_VICTIM_THANKS_AFTER_HIT" or "TEXT_QST_048_VICTIM_THANKS"
                quest:StartCutscene({ HERO = hero, BRAT = victim, BULLY = me })
                quest:RunCutscene("CS_OAKVALEINTRO_BULLYRUN1", true, false, { ["$BRATLINE"] = bratLine })
                if quest:GetStateBool("GivenHeroTeddy") then
                    quest:RunCutscene("CS_OAKVALEINTRO_BULLYRUNDUMMY")
                else
                    quest:RunCutscene("CS_OAKVALEINTRO_BULLYRUN2")
                    quest:ClearThingHasInformation(victim)
                    quest:SetStateBool("GivenHeroTeddy", true)
                end
                quest:EndCutscene()

                quest:SetStateBool("BullyRanOff", true)
                AddGoodDeed(quest, me)
                quest:RemoveThing(me, false, true)
                return
            else
                local hitConv = quest:AddNewConversation(me, 0, 0)
                quest:AddPersonToConversation(hitConv, victim)
                quest:AddLineToConversation(hitConv, "TEXT_QST_048_BULLY_SCRMSG_GET_OFF", false, me, victim)
                quest:AddLineToConversation(hitConv, "TEXT_QST_048_VICTIM_REVENGE", false, victim, me)
                quest:UpdateQuestInfoBar(guiBullyHealthCounter, INITIAL_HEALTH - hitsTaken, -1.0, -1.0)
            end
        else
            -- 3. Ambient intimidation when not hit
            quest:EntitySetFacingAngleTowardsThing(me, victim, true)

            local timerVal = talkTimer and quest:GetTimer(talkTimer) or 0
            local canSpeak = (timerVal == 0) and (not spokenOnFirstProximity or math.random(1, 75) == 1)
            if canSpeak and hero and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0) and hitsTaken == 0 then
                spokenOnFirstProximity = true
                if talkTimer then
                    quest:SetTimer(talkTimer, 3)
                end
                quest:SetStateBool("VictimShake", true)
                local convID = quest:AddNewConversation(me, 0, 0)
                quest:AddPersonToConversation(convID, victim)
                quest:AddLineToConversation(convID, "TEXT_QST_048_BULLY_SCRMSG_INTIMIDATING_" .. intimidateSpeechLoop, false, me, victim)
                intimidateSpeechLoop = intimidateSpeechLoop + 10
                if intimidateSpeechLoop > 40 then intimidateSpeechLoop = 10 end

                if math.random(0, 1) == 0 then
                    me:PlayAnimation("ST_OPINION_DISAPPROVAL_SHAKE_FIST", false, false)
                else
                    me:PlayAnimation("ST_OPINION_DISAPPROVAL_POINT_AT", false, false)
                end
            end
        end
    end
end

