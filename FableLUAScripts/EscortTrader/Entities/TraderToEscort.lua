-- TraderToEscort entity script (ported from NScript::CQR_EscortTraderScript::CTraderToEscort)

local GROUP_SELECT_NONE         = 0
local SCRIPT_AI_PRIORITY_HIGH   = 4
local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_RUN           = 1
local ESSG_WANDER_NEAR          = 4

local lastFollow1 = 10
local lastFollow2 = 10
local lastWait1   = 5
local lastWait2   = 5

local function PlayConvLine(quest, me, tag)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return end
    local cid = quest:AddNewConversation(me, false, false)
    quest:AddPersonToConversation(cid, hero)
    quest:AddLineToConversation(cid, tag, me, hero, false)
end

local function SpeakWait(quest, me, key)
    local hero = quest:GetHero()
    if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
        me:Speak(hero, key, GROUP_SELECT_NONE, false, true, false)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame() then return false end
        end
    end
    return true
end

local function AcquirePrio(quest, me, prio)
    while not me:AcquireControl(prio) do
        if not me:IsAlive() or not quest:NewScriptFrame() then return false end
    end
    return true
end

local function GetRandomSpeech(quest)
    local S  = EscortTraderState
    local C  = EscortTraderConstants
    local QS = EscortTraderQuestStage
    while true do
        if S.QuestStage == QS.QUEST_STAGE_HIRED_FOLLOWING then
            local idx = math.random(0, 9)
            if idx ~= lastFollow1 and idx ~= lastFollow2 then
                lastFollow2 = lastFollow1
                lastFollow1 = idx
                return C.RandomSpeechFollow[idx + 1]
            end
        elseif S.QuestStage == QS.QUEST_STAGE_HIRED_WAITING then
            local idx = math.random(0, 4)
            if idx ~= lastWait1 and idx ~= lastWait2 then
                lastWait2 = lastWait1
                lastWait1 = idx
                return C.RandomSpeechWait[idx + 1]
            end
        else
            return C.RandomSpeechFollow[1]
        end
        if not quest:NewScriptFrame() then return C.RandomSpeechFollow[1] end
    end
end

function Init(quest, me)
    local S = EscortTraderState
    local C = EscortTraderConstants
    S.ActiveTrader = me
    S.EnsureTimers(quest)

    quest:SetThingHasInformation(me, true, false, false)
    quest:SetThingPersistent(me, true)

    lastFollow1 = 10
    lastFollow2 = 10
    lastWait1   = 5
    lastWait2   = 5

    quest:SetWanderCentrePoint(me, me:GetPos())
    quest:SetWanderMinDistance(me, 0.0)
    quest:SetWanderMaxDistance(me, C.EscortTraderWanderDistance)
    quest:SetScriptingStateGroup(me, ESSG_WANDER_NEAR)
    quest:EntitySetAsAllowedToFollowHero(me, false)

    quest:CreateThread("WatchForTraderDead")
    quest:CreateThread("WatchForTraderHit")
    quest:CreateThread("WatchForExpressions")
end

function Main(quest, me)
    local S  = EscortTraderState
    local C  = EscortTraderConstants
    local QS = EscortTraderQuestStage
    local ST = EscortTraderSuccessType

    S.ActiveTrader = me
    S.EnsureTimers(quest)

    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then return end

    local proximityTimer = quest:RegisterTimer()
    quest:SetTimer(proximityTimer, 0)
    local hasControl = false

    local function Cleanup()
        if hasControl and me and not me:IsNull() then me:ReleaseControl() end
        quest:DeregisterTimer(proximityTimer)
    end

    if not S.AddedBonusObject then
        S.AddedBonusObject = true
        local rewards = C.EscortTraderRewardObjectPerfect
        local counter = tonumber(quest:GetMasterGameState("OrchardFarmTraderEscortCounter")) or 0
        if counter >= 0 and counter < #rewards then
            S.BonusObject = rewards[counter + 1]
        else
            S.BonusObject = rewards[math.random(1, #rewards)]
        end
        quest:AddItemToContainer(me, S.BonusObject)
    end

    quest:EntityGiveGold(me, 4 * C.EscortTraderRewardDownpayment)
    if S.HiredByTrader then
        quest:EntityGiveGold(me, -C.EscortTraderRewardDownpayment)
        quest:EntitySetAsAllowedToFollowHero(me, true)
    end
    if S.QuestStage == QS.QUEST_STAGE_HIRED_FOLLOWING then
        hasControl = S.ExpressionEnableFollow(quest, me, hasControl)
    end

    while true do
        local hero = quest:GetHero()

        -- 1. TotallyLost departure
        if S.TotallyLost then
            S.ForceDisableFollow(quest, me)
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if hero and not hero:IsNull() then
                quest:EntitySetFacingAngleTowardsThing(hero, me, false)
                if not quest:NewScriptFrame() then quest:PauseAllNonScriptedEntities(false); quest:EndMovieSequence(); Cleanup(); return end
                if not quest:NewScriptFrame() then quest:PauseAllNonScriptedEntities(false); quest:EndMovieSequence(); Cleanup(); return end
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                if not quest:NewScriptFrame() then quest:PauseAllNonScriptedEntities(false); quest:EndMovieSequence(); Cleanup(); return end
                if not quest:NewScriptFrame() then quest:PauseAllNonScriptedEntities(false); quest:EndMovieSequence(); Cleanup(); return end
            end

            if hasControl then me:ReleaseControl(); hasControl = false end
            if not AcquirePrio(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then
                quest:PauseAllNonScriptedEntities(false); quest:EndMovieSequence(); Cleanup(); return
            end
            hasControl = true

            local ok = SpeakWait(quest, me, "TEXT_QST_053_TOTALLY_LOST")
            if ok then
                quest:GiveHeroRenownPoints(C.EscortTraderFailureRenown)
                local exitPt = quest:GetNearestWithDefName(me, "REGION_EXIT_POINT")
                if exitPt and not exitPt:IsNull() and exitPt:IsAlive() then
                    me:MoveToPosition(exitPt:GetPos(), 1.0, ENTITY_MOVE_RUN)
                    while not quest:IsDistanceBetweenThingsUnder(me, exitPt, 2.0) do
                        if not me:IsAlive() or not quest:NewScriptFrame() then
                            quest:PauseAllNonScriptedEntities(false); quest:EndMovieSequence(); Cleanup(); return
                        end
                    end
                    me:FadeOutAndKillEntity(true, 1.0, true)
                    S.TraderDepartedLost = true
                end
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if not ok then Cleanup(); return end
        end

        -- 2. Random ambient speech
        if quest:GetTimer(S.TraderRandomSpeechTimer) == 0 and S.GetTraderRandomSpeechEnabled() then
            PlayConvLine(quest, me, GetRandomSpeech(quest))
            S.ResetTraderRandomSpeechTime(quest)
        end

        -- 3. Hero-hit reaction
        if S.TraderHit and S.QuestStage ~= QS.QUEST_STAGE_NONE and quest:GetTimer(S.TraderHitDetectTimer) == 0 then
            PlayConvLine(quest, me, "TEXT_QST_053_HIT")
            S.TraderHit = false
            quest:SetTimer(S.TraderHitDetectTimer, C.EscortTraderHitDetectTimer)
            S.ResetTraderRandomSpeechTime(quest)
        end

        -- 4. Stage state machine
        if S.QuestStage == QS.QUEST_STAGE_NONE then
            local heroSpoken = false
            while true do
                if not me:IsAlive() or not quest:NewScriptFrame() then Cleanup(); return end
                hero = quest:GetHero()
                if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 3.0) then
                    if not S.GreetedHero then
                        PlayConvLine(quest, me, "TEXT_QST_053_GREETING")
                        S.GreetedHero = true
                    end
                    quest:EntityForceToLookAtThing(me, hero)
                    if not heroSpoken then
                        while true do
                            if not me:IsAlive() or not quest:NewScriptFrame() then
                                quest:EntityForceToLookAtNothing(me); Cleanup(); return
                            end
                            hero = quest:GetHero()
                            if S.ExpressionDetectedFollow then
                                if quest:GetTimer(S.TraderExpressionDetectTimer) == 0 then
                                    PlayConvLine(quest, me, "TEXT_QST_053_HASTY1")
                                end
                                S.ForceDisableFollow(quest, me)
                            end
                            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                                heroSpoken = true
                                break
                            end
                            if not hero or hero:IsNull() or quest:IsDistanceBetweenThingsOver(me, hero, 5.0) then
                                if hasControl then me:ReleaseControl(); hasControl = false end
                                break
                            end
                        end
                    end
                    quest:EntityForceToLookAtNothing(me)
                end
                if heroSpoken then
                    S.QuestStage = QS.QUEST_STAGE_SETUP
                    break
                end
            end

        elseif S.QuestStage == QS.QUEST_STAGE_SETUP then
            if not S.TraderIntroDone then
                if hasControl then me:ReleaseControl(); hasControl = false end
                if not AcquirePrio(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then Cleanup(); return end
                hasControl = true

                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                hero = quest:GetHero()
                if hero and not hero:IsNull() then
                    quest:EntitySetFacingAngleTowardsThing(hero, me, false)
                end

                local ok = SpeakWait(quest, me, "TEXT_QST_053_INTRO_01")
                    and SpeakWait(quest, me, "TEXT_QST_053_INTRO_02")
                    and SpeakWait(quest, me, "TEXT_QST_053_INTRO_03")
                    and SpeakWait(quest, me, "TEXT_QST_053_INTRO_04")

                if hasControl then me:ReleaseControl(); hasControl = false end
                if ok and AcquirePrio(quest, me, SCRIPT_AI_PRIORITY_HIGH) then
                    hasControl = true
                end
                S.TraderIntroDone = true
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                if not ok then Cleanup(); return end
            end

            if hasControl then me:ReleaseControl(); hasControl = false end
            if not AcquirePrio(quest, me, SCRIPT_AI_PRIORITY_HIGH) then Cleanup(); return end
            hasControl = true

            local acceptTimer = quest:RegisterTimer()
            quest:SetTimer(acceptTimer, 5)
            while true do
                if not me:IsAlive() or not quest:NewScriptFrame() then
                    quest:DeregisterTimer(acceptTimer); Cleanup(); return
                end
                if S.ExpressionDetectedFollow then
                    if quest:GetTimer(S.TraderExpressionDetectTimer) == 0 then
                        PlayConvLine(quest, me, "TEXT_QST_053_HASTY2")
                    end
                    S.ForceDisableFollow(quest, me)
                end
                if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                    local ans = quest:GiveHeroYesNoQuestion(
                        "TEXT_QST_053_QUEST_ON_QUESTION",
                        "TEXT_OBJECT_HERO_ANSWER_YES",
                        "TEXT_OBJECT_HERO_ANSWER_NO",
                        ""
                    )
                    if ans == 1 then
                        break
                    end
                end
                if quest:GetTimer(acceptTimer) == 0 and hasControl then
                    me:ReleaseControl()
                    hasControl = false
                end
            end
            quest:DeregisterTimer(acceptTimer)

            if not S.DoneExpressions then
                if hasControl then me:ReleaseControl(); hasControl = false end
                if not AcquirePrio(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then Cleanup(); return end
                hasControl = true

                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)

                local ok = SpeakWait(quest, me, "TEXT_QST_053_INTRO_05")
                    and SpeakWait(quest, me, "TEXT_QST_053_PLAN_01")
                    and SpeakWait(quest, me, "TEXT_QST_053_PLAN_02")
                    and SpeakWait(quest, me, "TEXT_QST_053_PLAN_03")
                    and SpeakWait(quest, me, "TEXT_QST_053_PLAN_04")
                    and SpeakWait(quest, me, "TEXT_QST_053_PLAN_05")

                if ok then
                    S.ResetTraderRandomSpeechTime(quest)
                    quest:GiveHeroGold(C.EscortTraderRewardDownpayment)
                    quest:EntityGiveGold(me, -C.EscortTraderRewardDownpayment)
                    local activeQuest = S.GetQuestName(quest)
                    quest:GiveHeroQuestCardDirectly("OBJECT_QUEST_ORCHARD_FARM_ESCORT", activeQuest, true)
                    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_ORCHARD_FARM_ESCORT_OBJECTIVE_02", "OrchardFarm", "Greatwood")
                    quest:EntitySetAsAllowedToFollowHero(me, true)
                    quest:EntityStopFollowing(me)
                    S.HiredByTrader        = true
                    S.RegionChangeDetected = false
                    S.DoneExpressions      = true
                end

                if hasControl then me:ReleaseControl(); hasControl = false end
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                if not ok then Cleanup(); return end
            end

            while not S.TraderFollowing do
                if not me:IsAlive() or not quest:NewScriptFrame() then Cleanup(); return end
                if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                    if hasControl then me:ReleaseControl(); hasControl = false end
                    if not AcquirePrio(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then Cleanup(); return end
                    hasControl = true
                    quest:StartMovieSequence()
                    quest:PauseAllNonScriptedEntities(true)
                    local ok = SpeakWait(quest, me, "TEXT_QST_053_WAITING_01")
                    if hasControl then me:ReleaseControl(); hasControl = false end
                    S.ResetTraderRandomSpeechTime(quest)
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    if not ok then Cleanup(); return end
                end

                if S.ExpressionDetectedFollow then
                    PlayConvLine(quest, me, "TEXT_QST_053_FOLLOW")
                    if not S.AddedQuestInfo then
                        S.TraderHealthBarID = quest:AddQuestInfoBarHealth(
                            me, { R = 0, G = 255, B = 0, A = 255 }, "HUD_QUEST_ICON_TRADER", 1.0
                        )
                        S.TraderInitialHealth = quest:GetHealth(me)
                        quest:DisplayQuestInfo(true)
                        S.AddedQuestInfo = true
                    end
                    hasControl = S.ExpressionEnableFollow(quest, me, hasControl)
                    S.ResetTraderRandomSpeechTime(quest)
                end
            end

        elseif S.QuestStage == QS.QUEST_STAGE_HIRED_FOLLOWING then
            -- A. Proximity & Wait-expression checks
            if S.TraderFollowing and hero and not hero:IsNull() then
                local regionExit     = quest:GetNearestWithDefName(hero, "REGION_EXIT_POINT")
                local distTraderHero = quest:GetDistanceBetweenThings(me, hero)
                local distHeroExit   = (regionExit and not regionExit:IsNull())
                    and quest:GetDistanceBetweenThings(hero, regionExit) or 99999.0
                local handled = false

                if distHeroExit < C.EscortTraderRegionExitWait and distTraderHero > C.EscortTraderRegionExitDist then
                    if quest:GetTimer(proximityTimer) == 0 then
                        PlayConvLine(quest, me, "TEXT_QST_053_EXIT_PROXIMITY_WARNING")
                        quest:SetTimer(proximityTimer, C.EscortTraderProximityTimer)
                        S.ResetTraderRandomSpeechTime(quest)
                        handled = true
                    end
                end
                if not handled and distHeroExit < C.EscortTraderRegionExitStop and distTraderHero > C.EscortTraderRegionExitDist then
                    PlayConvLine(quest, me, "TEXT_QST_053_EXIT_PROXIMITY_DETACH")
                    S.ForceEnableWait(quest, me)
                    S.ResetTraderRandomSpeechTime(quest)
                    handled = true
                end
                if not handled and distTraderHero > C.EscortTraderFollowProximity1 then
                    if quest:GetTimer(proximityTimer) == 0 then
                        PlayConvLine(quest, me, "TEXT_QST_053_PROXIMITY_WARNING")
                        quest:SetTimer(proximityTimer, C.EscortTraderProximityTimer)
                        S.ResetTraderRandomSpeechTime(quest)
                        handled = true
                    end
                end
                if not handled and distTraderHero > C.EscortTraderFollowProximity2 then
                    PlayConvLine(quest, me, "TEXT_QST_053_PROXIMITY_DETACH")
                    S.ForceEnableWait(quest, me)
                    S.ResetTraderRandomSpeechTime(quest)
                    handled = true
                end
                if not handled and S.ExpressionDetectedWait then
                    PlayConvLine(quest, me, "TEXT_QST_053_WAIT_01")
                    hasControl = S.ExpressionEnableWait(quest, me, hasControl)
                    S.ResetTraderRandomSpeechTime(quest)
                end
            end

            -- B. Region change handling
            if S.RegionChangeDetected then
                if S.TraderFollowing then
                    if S.TheBlackGateIsClosed then
                        PlayConvLine(quest, me, "TEXT_QST_053_FOUND")
                        S.TheBlackGateIsClosed = false
                        S.GoneWrongWay         = false
                        S.ResetTraderRandomSpeechTime(quest)
                    elseif S.TravellingWrongPath() then
                        if S.GoneWrongWay then
                            S.TotallyLost = true
                        else
                            local cid = quest:AddNewConversation(me, false, false)
                            if hero and not hero:IsNull() then
                                quest:AddPersonToConversation(cid, hero)
                                quest:AddLineToConversation(cid, "TEXT_QST_053_LOST", me, hero, false)
                                quest:AddLineToConversation(cid, "TEXT_QST_053_LOST_DETACH", me, hero, false)
                            end
                            S.ForceEnableWait(quest, me)
                            S.GoneWrongWay = true
                            S.ResetTraderRandomSpeechTime(quest)
                        end
                    elseif not S.InFinalRegion() then
                        PlayConvLine(quest, me, "TEXT_QST_053_FOUND")
                        S.GoneWrongWay = false
                        S.ResetTraderRandomSpeechTime(quest)
                    else
                        if not quest:NewScriptFrame() then Cleanup(); return end
                        S.GoneWrongWay = false
                        hero = quest:GetHero()

                        local farmDoors   = quest:GetThingWithScriptName("FarmRearEntrance")
                        local orGoodHSP   = quest:GetThingWithScriptName("OrchardFarmGoodHSP")
                        local orEvilHSP   = quest:GetThingWithScriptName("OrchardFarmEvilHSP")
                        local enteredRear = false
                        if hero and not hero:IsNull() and orGoodHSP and not orGoodHSP:IsNull() and orEvilHSP and not orEvilHSP:IsNull() then
                            enteredRear = quest:GetDistanceBetweenThings(orGoodHSP, hero)
                                > quest:GetDistanceBetweenThings(orEvilHSP, hero)
                        end

                        local teleportHero, teleportTrader
                        if enteredRear then
                            teleportHero   = quest:GetThingWithScriptName("M_ET_BlackGateHero")
                            teleportTrader = quest:GetThingWithScriptName("M_ET_BlackGateTrader")
                        else
                            teleportHero   = quest:GetThingWithScriptName("M_ET_FrontDoorHero")
                            teleportTrader = quest:GetThingWithScriptName("M_ET_FrontDoorTrader")
                        end

                        if teleportTrader and not teleportTrader:IsNull() then
                            quest:EntityTeleportToThing(me, teleportTrader, false)
                        end
                        if hero and not hero:IsNull() and teleportHero and not teleportHero:IsNull() then
                            quest:EntityTeleportToThing(hero, teleportHero, false)
                        end
                        if not quest:NewScriptFrame() or not quest:NewScriptFrame() then Cleanup(); return end

                        hero = quest:GetHero()
                        if hero and not hero:IsNull() then
                            quest:EntitySetFacingAngleTowardsThing(hero, me, false)
                            if not quest:NewScriptFrame() or not quest:NewScriptFrame() then Cleanup(); return end
                            quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                            if not quest:NewScriptFrame() or not quest:NewScriptFrame() then Cleanup(); return end
                        end

                        if enteredRear and farmDoors and not farmDoors:IsNull() and farmDoors:IsAlive() then
                            if hasControl then me:ReleaseControl(); hasControl = false end
                            if not AcquirePrio(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then Cleanup(); return end
                            hasControl = true
                            quest:StartMovieSequence()
                            quest:PauseAllNonScriptedEntities(true)
                            local ok = SpeakWait(quest, me, "TEXT_QST_053_THE_BLACK_GATE_IS_CLOSED")
                            if hasControl then me:ReleaseControl(); hasControl = false end
                            S.TheBlackGateIsClosed = true
                            quest:MiniMapAllowRouteBetweenRegions("GreatwoodEntrance", "OrchardFarm", false)
                            quest:PauseAllNonScriptedEntities(false)
                            quest:EndMovieSequence()
                            if not ok then Cleanup(); return end
                        elseif not S.TraderAtDestination then
                            local door = quest:GetThingWithScriptName("OFFarmhouseDoor")
                            local closeDoor = false
                            if door and not door:IsNull() and door:IsAlive() and not door:IsOpenDoor() then
                                quest:OpenDoor(door)
                                closeDoor = true
                            end
                            quest:MiniMapRemoveMarker(me)
                            S.TraderFollowing = false
                            if S.TraderHealthBarID >= 0 then
                                quest:RemoveQuestInfoElement(S.TraderHealthBarID)
                            end
                            S.ForceDisableFollow(quest, me)

                            if not S.TraderDeparted then
                                local successType = S.GetSuccessType(quest, me)
                                if hero and not hero:IsNull() then
                                    quest:EntitySetFacingAngleTowardsThing(hero, me, false)
                                end
                                if hasControl then me:ReleaseControl(); hasControl = false end
                                if not AcquirePrio(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then Cleanup(); return end
                                hasControl = true

                                quest:StartMovieSequence()
                                quest:PauseAllNonScriptedEntities(true)
                                local ok = true

                                if successType == ST.ET_SUCCESS_TYPE_PERFECT then
                                    ok = SpeakWait(quest, me, "TEXT_QST_053_SUCCESS_PERFECT_01")
                                        and SpeakWait(quest, me, "TEXT_QST_053_SUCCESS_PERFECT_02")
                                    if ok then
                                        local g = 3 * C.EscortTraderRewardDownpayment
                                        quest:GiveHeroGold(g)
                                        quest:EntityGiveGold(me, -g)
                                        quest:GiveHeroObject(S.BonusObject, -1, false)
                                        quest:RemoveItemFromContainer(me, S.BonusObject)
                                    end
                                elseif successType == ST.ET_SUCCESS_TYPE_HIGH then
                                    ok = SpeakWait(quest, me, "TEXT_QST_053_SUCCESS_HIGH_01")
                                        and SpeakWait(quest, me, "TEXT_QST_053_SUCCESS_HIGH_02")
                                    if ok then
                                        local g = 2 * C.EscortTraderRewardDownpayment
                                        quest:GiveHeroGold(g)
                                        quest:EntityGiveGold(me, -g)
                                    end
                                elseif successType == ST.ET_SUCCESS_TYPE_MEDIUM then
                                    ok = SpeakWait(quest, me, "TEXT_QST_053_SUCCESS_MEDIUM_01")
                                        and SpeakWait(quest, me, "TEXT_QST_053_SUCCESS_MEDIUM_02")
                                    if ok then
                                        local g = C.EscortTraderRewardDownpayment
                                        quest:GiveHeroGold(g)
                                        quest:EntityGiveGold(me, -g)
                                    end
                                else
                                    ok = SpeakWait(quest, me, "TEXT_QST_053_SUCCESS_LOW_01")
                                        and SpeakWait(quest, me, "TEXT_QST_053_SUCCESS_LOW_02")
                                end

                                quest:PauseAllNonScriptedEntities(false)
                                quest:EndMovieSequence()
                                if not ok then Cleanup(); return end

                                if hasControl then me:ReleaseControl(); hasControl = false end
                                if AcquirePrio(quest, me, SCRIPT_AI_PRIORITY_HIGH) then
                                    hasControl = true
                                end
                                S.TraderDeparted = true
                            end

                            S.MissionSucceeded = true
                            if hasControl then me:ReleaseControl(); hasControl = false end
                            if not AcquirePrio(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then Cleanup(); return end
                            hasControl = true

                            if door and not door:IsNull() then
                                while not door:IsOpenDoor() do
                                    if not me:IsAlive() or not quest:NewScriptFrame() then Cleanup(); return end
                                end
                            end

                            local exitMkr = quest:GetThingWithScriptName("M_TraderExit")
                            quest:SetThingPersistent(me, false)
                            if exitMkr and not exitMkr:IsNull() then
                                me:MoveToPosition(exitMkr:GetPos(), 1.0, ENTITY_MOVE_RUN)
                                while not quest:IsDistanceBetweenThingsUnder(me, exitMkr, 3.0) do
                                    if not me:IsAlive() or not quest:NewScriptFrame() then Cleanup(); return end
                                end
                            end

                            S.TraderAtDestination = true
                            me:FadeOutAndKillEntity(true, 1.0, true)
                            if closeDoor and door and not door:IsNull() then
                                quest:CloseDoor(door)
                            end
                            Cleanup()
                            return
                        end
                    end
                end
                S.RegionChangeDetected = false
            end

            -- C. Talked-to reminder
            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                PlayConvLine(quest, me, "TEXT_QST_053_REMINDER")
                S.ResetTraderRandomSpeechTime(quest)
            end

        elseif S.QuestStage == QS.QUEST_STAGE_HIRED_WAITING then
            if S.ExpressionDetectedFollow then
                PlayConvLine(quest, me, "TEXT_QST_053_FOLLOW")
                hasControl = S.ExpressionEnableFollow(quest, me, hasControl)
                S.ResetTraderRandomSpeechTime(quest)
            end
            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                PlayConvLine(quest, me, "TEXT_QST_053_WAIT_02")
                S.ResetTraderRandomSpeechTime(quest)
            end
        end

        if not me:IsAlive() or not quest:NewScriptFrame() then
            Cleanup()
            return
        end
    end
end
