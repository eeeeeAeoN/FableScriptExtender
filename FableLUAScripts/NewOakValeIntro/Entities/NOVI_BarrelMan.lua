-- NOVI_BarrelMan.lua
-- Entity script for NOVI_BarrelMan (Warehouse man asking Hero to guard barrels)
-- Functional parity port of NScript::CQ_NewOakValeIntroScript::CNOVI_BarrelMan (Q_NewOakValeIntro.c)

local PHASE_WAITING       = 0
local PHASE_WALKING_AWAY  = 1
local PHASE_AWAY          = 2
local PHASE_RETURNING     = 3
local PHASE_RETURNED      = 4
local PHASE_OVER          = 5

local BD_DERELICTION_OF_DUTY = 1
local BD_VIOLENCE            = 2
local MORALITY_CHANGE_PER_DEED = 0.001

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

local function AddBadDeed(quest, whichDeed)
    local badDeeds = (quest:GetStateInt("BadDeedsPerformed") or 0) + 1
    quest:SetStateInt("BadDeedsPerformed", badDeeds)
    local goodDeeds = quest:GetStateInt("GoodDeedsPerformed") or 0

    quest:GiveHeroMorality(-MORALITY_CHANGE_PER_DEED)

    local alreadyDone = quest:GetStateBool("WhichBadDeedsPerformed_" .. whichDeed) or false

    quest:Log(string.format("[CRASH_TRACE] AddBadDeed: badDeeds=%d, goodDeeds=%d, whichDeed=%d", badDeeds, goodDeeds, whichDeed))

    if badDeeds == 1 and goodDeeds == 0 then
        quest:Log("[CRASH_TRACE] AddBadDeed: displaying TEXT_QST_048_SCRMSG_DID_FIRST_BAD_DEED")
        quest:DisplayGameInfo("TEXT_QST_048_SCRMSG_DID_FIRST_BAD_DEED")
        quest:Log("[CRASH_TRACE] AddBadDeed: waiting for click past...")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame() then return end
        end
        quest:Log("[CRASH_TRACE] AddBadDeed: clicked past! Calling quest:AddLogbookTutorialEntry...")
        quest:AddLogbookTutorialEntry("TEXT_QST_LOG_BASICS_MAP")
        quest:Log("[CRASH_TRACE] AddBadDeed: AddLogbookTutorialEntry RETURNED cleanly!")
        quest:SetStateBool("WhichBadDeedsPerformed_" .. whichDeed, true)
        quest:Log("[CRASH_TRACE] AddBadDeed: first bad deed finished!")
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

function Init(quest, me)
    quest:Log("NOVI_BarrelMan: Init() started.")
    me:TakeExclusiveControl()
    quest:EntitySetAsDamageable(me, false)
    quest:EntitySetAsKillable(me, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:SetThingHasInformation(me, false, true, false)
    quest:EntitySetSightRadius(me, 10.0)
end

function Main(quest, me)
    quest:Log("NOVI_BarrelMan: Main() started.")

    if not quest:NewScriptFrame(me) then return end

    local hero = quest:GetHero()
    local homePos = me:GetHomePos()
    local watchTimer = quest:GetStateInt("WatchTimer")
    local phase = PHASE_WAITING
    local heroLetMeDown = false
    local overheardYet = false

    quest:SetCreatureBrain(me, "BRAIN_PASSIVE_OVERRIDE")
    quest:SetWanderCentrePoint(me, homePos)
    quest:SetWanderMinDistance(me, 0.0)
    quest:SetWanderMaxDistance(me, 1.0)
    quest:SetScriptingStateGroup(me, 4)

    while true do
        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end

        -- Check if attacked by hero
        if me:MsgIsHitByHero() or me:MsgIsHitByAnySpecialAbilityFromHero() then
            if not me:MsgIsHitByHealLifeFromHero() then
                if hero then
                    quest:EntitySetThingAsAllyOfThing(me, hero)
                    quest:EntitySetThingAsAllyOfThing(hero, me)
                end
                AddBadDeed(quest, BD_VIOLENCE)
                DoSpeak(quest, me, hero, "TEXT_QST_048_BARRELMAN_CAREFUL")
            end
        end

        if phase == PHASE_WAITING then
            local distToHero = (hero and quest:GetDistanceBetweenThings(me, hero)) or 999.0
            local shouldApproach = (distToHero <= 10.0) or me:IsTalkedToByHero()

            if shouldApproach and hero then
                me:ReleaseControl()
                while not me:AcquireControl(5) do
                    if not quest:NewScriptFrame(me) then return end
                end
                me:ClearCommands()

                -- 1. Start Movie Sequence FIRST
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)

                -- 2. Run up to Hero until within 3m
                while quest:GetDistanceBetweenThings(me, hero) > 3.0 do
                    me:MoveToThing(hero, 1.0, false)
                    if not quest:NewScriptFrame(me) then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        me:ReleaseControl()
                        return
                    end
                end

                me:ClearCommands()
                quest:EntitySetFacingAngleTowardsThing(me, hero)

                -- 3. Say line and wait for it to finish
                if quest:GetHealth(me) > 0.0 then
                    me:Speak(hero, "TEXT_QST_048_BARRELMAN_FAVOUR", 0, false, true, false)
                    while me:IsPerformingScriptTask() do
                        if not quest:NewScriptFrame(me) then
                            quest:PauseAllNonScriptedEntities(false)
                            quest:EndMovieSequence()
                            me:ReleaseControl()
                            return
                        end
                    end
                end

                -- 4. Fade out, pause, teleport, clear info, fade in
                quest:FadeScreenOut(1.0, 1.0)
                quest:Pause(2.0)

                local guardPt = quest:GetThingWithScriptName("M_WHouse_GuardPoint")
                if guardPt and hero then
                    quest:EntityTeleportToThing(hero, guardPt)
                end

                local hiddenPos = quest:GetThingWithScriptName("M_BarrelManHiddenPos")
                if hiddenPos then
                    quest:EntityTeleportToThing(me, hiddenPos)
                end

                quest:ClearThingHasInformation(me)
                quest:FadeScreenIn()

                if not watchTimer or watchTimer < 0 then
                    watchTimer = quest:GetStateInt("WatchTimer")
                end
                if watchTimer and watchTimer >= 0 then
                    quest:SetTimer(watchTimer, 45)
                end

                quest:SetStateBool("BarrelManLeftHeroInCharge", true)
                phase = PHASE_AWAY

                -- 5. Exit Movie Mode
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                me:ReleaseControl()
            elseif (not overheardYet or math.random(1, 100) == 1) and distToHero <= 15.0 then
                overheardYet = true
                local conv = quest:AddNewConversation(me, 0, 0)
                if conv and hero then
                    quest:AddLineToConversation(conv, "TEXT_QST_048_BARRELMAN_OVERHEAR", false, me, hero)
                end
            end

        elseif phase == PHASE_AWAY then
            if me:IsTalkedToByHero() then
                if hero then
                    quest:EntitySetFacingAngleTowardsThing(me, hero)
                end
                DoSpeak(quest, me, hero, "TEXT_QST_048_BARRELMAN_NOT_LARKING")
            end

            if not watchTimer or watchTimer < 0 then
                watchTimer = quest:GetStateInt("WatchTimer")
            end
            if watchTimer and quest:GetTimer(watchTimer) <= 15 then
                local returnPos = quest:GetThingWithScriptName("M_BarrelManWalkOff")
                local altPos = quest:GetThingWithScriptName("M_BarrelManWalkOffAlt")
                local targetSpawn = returnPos

                if returnPos then
                    local rPos = returnPos:GetPos()
                    if quest:IsCameraPosOnScreen(rPos) and altPos then
                        targetSpawn = altPos
                    end
                end

                if targetSpawn then
                    quest:EntityTeleportToThing(me, targetSpawn)
                end

                phase = PHASE_RETURNING
            end

        elseif phase == PHASE_RETURNING then
            me:AcquireControl(5)
            quest:EntitySetCutsceneBehaviour(me, 1)
            quest:EntitySetTargetable(me, false)

            local manStart = quest:GetThingWithScriptName("M_WHouse_ManStart")
            local returnTarget = manStart or homePos
            if returnTarget then
                local tPos = returnTarget:GetPos()
                if tPos then
                    repeat
                        me:MoveToPosition_NonBlocking(tPos, 0.0, 1)
                        while me:IsPerformingScriptTask() do
                            if not quest:NewScriptFrame(me) then
                                me:ReleaseControl()
                                return
                            end
                        end
                    until not returnTarget or quest:GetDistanceBetweenThings(me, returnTarget) <= 2.0
                end
            end

            phase = PHASE_RETURNED

        elseif phase == PHASE_RETURNED then
            quest:SetStateBool("BarrelManSpokenToHeroOnReturn", true)
            if hero then
                quest:EntitySetFacingAngleTowardsThing(me, hero)
            end
            quest:EntitySetCutsceneBehaviour(me, 0)
            quest:EntitySetTargetable(me, true)

            local distToHero = (hero and quest:GetDistanceBetweenThings(me, hero)) or 999.0
            local heroPresent = (hero and quest:CanThingBe_Seen_ByOtherThing(hero, me)) or (distToHero <= 10.0)

            if heroPresent then
                DoSpeak(quest, me, hero, "TEXT_QST_048_BARRELMAN_THANKS")
                AddGoodDeed(quest)
            else
                heroLetMeDown = true
                quest:Log("[CRASH_TRACE] PHASE_RETURNED: Hero absent. Adding conversation...")
                local conv = quest:AddNewConversation(me, 0, 0)
                if conv then
                    quest:AddLineToConversation(conv, "TEXT_QST_048_SCRMSG_BARRELMAN_WHERE_GONE", false, me, nil)
                end
                quest:Log("[CRASH_TRACE] PHASE_RETURNED: Starting movie sequence...")
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                quest:Log("[CRASH_TRACE] PHASE_RETURNED: Displaying TEXT_QST_048_INSTRUCTION_LEFT_WAREHOUSE_UNATTENDED...")
                quest:DisplayGameInfo("TEXT_QST_048_INSTRUCTION_LEFT_WAREHOUSE_UNATTENDED")
                while not quest:MsgIsGameInfoClickedPast() do
                    if not quest:NewScriptFrame(me) then break end
                end
                quest:Log("[CRASH_TRACE] PHASE_RETURNED: Clicked past left warehouse unattended. Calling AddBadDeed...")
                AddBadDeed(quest, BD_DERELICTION_OF_DUTY)
                quest:Log("[CRASH_TRACE] PHASE_RETURNED: AddBadDeed finished! Unpausing entities...")
                quest:PauseAllNonScriptedEntities(false)
                quest:Log("[CRASH_TRACE] PHASE_RETURNED: Ending movie sequence...")
                quest:EndMovieSequence()
                quest:Log("[CRASH_TRACE] PHASE_RETURNED: Movie sequence ended.")
            end

            quest:Log("[CRASH_TRACE] PHASE_RETURNED: Setting creature brain...")
            quest:SetCreatureBrain(me, "BRAIN_GOOD_VILLAGER_BASE")
            phase = PHASE_OVER
            quest:Log("[CRASH_TRACE] PHASE_RETURNED: Releasing control...")
            me:ReleaseControl()
            quest:Log("[CRASH_TRACE] PHASE_RETURNED: Finished absent flow completely!")

        elseif phase == PHASE_OVER then
            if me:IsTalkedToByHero() then
                me:ReleaseControl()
                while not me:AcquireControl(5) do
                    if not quest:NewScriptFrame(me) then return end
                end
                me:ClearCommands()

                if hero then
                    quest:EntitySetFacingAngleTowardsThing(me, hero)
                end

                if heroLetMeDown then
                    if quest:GetStateBool("BarrelBrokenPersistent") then
                        DoSpeak(quest, me, hero, "TEXT_QST_048_BARRELMAN_LETDOWN_BROKEN")
                    else
                        DoSpeak(quest, me, hero, "TEXT_QST_048_BARRELMAN_LETDOWN_NOT_BROKE")
                    end
                else
                    DoSpeak(quest, me, hero, "TEXT_QST_048_BARRELMAN_NO_TIME")
                end

                me:ReleaseControl()
            end
        end
    end
end
