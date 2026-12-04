-- =============================================================================
-- Entity: ApprenticeSpeedTest (CApprenticeSpeedTest - Q_GuildTraining.c)
-- =============================================================================

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local GUI_RaceTime = 50
local GUI_RaceGold = 25

function Init(quest, me)
    quest:Log("ApprenticeSpeedTest: Init() started.")
    quest:SetStateBool("ReachedPlatform", false)
    quest:SetStateInt("RaceHUDTimerID", 0)
    quest:SetStateInt("SpeedTest_RaceMode", 0)
    quest:Log("ApprenticeSpeedTest: Init() finished.")
end

function OnPersist(quest, me, context)
    local raceMode = quest:GetStateInt("SpeedTest_RaceMode") or 0
    raceMode = quest:PersistTransferInt(context, "RaceMode", raceMode)
    quest:SetStateInt("SpeedTest_RaceMode", raceMode)
end

local function SpeakPreArgueLine(quest, me, speedFriend, lineNum)
    if not speedFriend or not speedFriend:IsAlive() then return end
    local conv = quest:AddNewConversation(me, false, false)
    quest:AddPersonToConversation(conv, speedFriend)

    if lineNum > 5 then
        if (lineNum % 2) ~= 0 then
            quest:AddLineToConversation(conv, "TEXT_QST_028_FAST_APPRENTICE_PRE_ARGUE_SEVENTH_LINE", me, speedFriend, false)
        else
            quest:AddLineToConversation(conv, "TEXT_QST_028_FAST_FRIEND_PRE_ARGUE_SIXTH_LINE", speedFriend, me, false)
        end
    elseif lineNum == 1 then
        quest:AddLineToConversation(conv, "TEXT_QST_028_FAST_APPRENTICE_PRE_ARGUE_FIRST_LINE", me, speedFriend, false)
    elseif lineNum == 2 then
        quest:AddLineToConversation(conv, "TEXT_QST_028_FAST_FRIEND_PRE_ARGUE_SECOND_LINE", speedFriend, me, false)
    elseif lineNum == 3 then
        quest:AddLineToConversation(conv, "TEXT_QST_028_FAST_APPRENTICE_PRE_ARGUE_THIRD_LINE", me, speedFriend, false)
    elseif lineNum == 4 then
        quest:AddLineToConversation(conv, "TEXT_QST_028_FAST_FRIEND_PRE_ARGUE_FOURTH_LINE", speedFriend, me, false)
    elseif lineNum == 5 then
        quest:AddLineToConversation(conv, "TEXT_QST_028_FAST_APPRENTICE_PRE_ARGUE_FIFTH_LINE", me, speedFriend, false)
    end
end

local function SpeakPostArgueLine(quest, me, speedFriend, lineNum)
    if not speedFriend or not speedFriend:IsAlive() then return end
    local conv = quest:AddNewConversation(me, false, false)
    quest:AddPersonToConversation(conv, speedFriend)

    if lineNum > 5 then
        if (lineNum % 2) ~= 0 then
            quest:AddLineToConversation(conv, "TEXT_QST_028_FAST_FRIEND_POST_ARGUE_SEVENTH_LINE", speedFriend, me, false)
        else
            quest:AddLineToConversation(conv, "TEXT_QST_028_FAST_APPRENTICE_POST_ARGUE_SIXTH_LINE", me, speedFriend, false)
        end
    elseif lineNum == 1 then
        quest:AddLineToConversation(conv, "TEXT_QST_028_FAST_FRIEND_POST_ARGUE_FIRST_LINE", speedFriend, me, false)
    elseif lineNum == 2 then
        quest:AddLineToConversation(conv, "TEXT_QST_028_FAST_APPRENTICE_POST_ARGUE_SECOND_LINE", me, speedFriend, false)
    elseif lineNum == 3 then
        quest:AddLineToConversation(conv, "TEXT_QST_028_FAST_FRIEND_POST_ARGUE_THIRD_LINE", speedFriend, me, false)
    elseif lineNum == 4 then
        quest:AddLineToConversation(conv, "TEXT_QST_028_FAST_APPRENTICE_POST_ARGUE_FOURTH_LINE", me, speedFriend, false)
    elseif lineNum == 5 then
        quest:AddLineToConversation(conv, "TEXT_QST_028_FAST_FRIEND_POST_ARGUE_FIFTH_LINE", speedFriend, me, false)
    end
end

function Main(quest, me)
    if not me or not me:IsAlive() then return end
    quest:Log("ApprenticeSpeedTest: Main() started.")

    local hero = quest:GetHero()

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame(me) then return end
    end

    quest:SetIsPushableByHero(me, false)
    local initialAngle = me:GetAngleXY()
    local speedFriend = quest:GetThingWithScriptName("SpeedFriend")
    local raceMarker = quest:GetThingWithScriptName("RaceMarker")

    local function restoreFacing()
        if speedFriend and speedFriend:IsAlive() then
            quest:EntitySetFacingAngleTowardsThing(me, speedFriend, false)
        elseif initialAngle then
            quest:EntitySetFacingAngle(me, initialAngle, false)
        end
    end

    local village = quest:GetNearestWithDefName(me, "VILLAGE_GUILD_COMPLEX_INSIDE")
    if village then
        quest:EntityAttachToVillage(me, village)
        if speedFriend and speedFriend:IsAlive() then
            quest:EntityAttachToVillage(speedFriend, village)
        end
    end

    quest:EntitySetAsKillable(me, false, true)
    me:SetFriendsWithEverythingFlag(true)
    if speedFriend and speedFriend:IsAlive() then
        quest:EntitySetAsKillable(speedFriend, false, true)
        speedFriend:SetFriendsWithEverythingFlag(true)
    end
    local raceMode = quest:GetStateInt("SpeedTest_RaceMode") or 0
    quest:SetStateInt("SpeedTest_RaceMode", raceMode)
    if raceMode < 3 then
        quest:SetThingHasInformation(me, false, true, false)
    else
        quest:ClearThingHasInformation(me)
    end

    local raceTimer = quest:RegisterTimer()
    local speedTimer = quest:RegisterTimer()
    local killRaceTimer = quest:RegisterTimer()
    quest:SetTimer(speedTimer, 1)

    local runningGameTimerID = -1
    local lineOfSpeech = 1
    local green = false

    local function cleanup()
        quest:DeregisterTimer(killRaceTimer)
        quest:DeregisterTimer(speedTimer)
        quest:DeregisterTimer(raceTimer)
    end

    local function startRace()
        raceMode = 1
        quest:SetStateInt("SpeedTest_RaceMode", raceMode)
        quest:SetStateBool("ReachedPlatform", false)

        if raceMarker then
            quest:MiniMapAddMarker(raceMarker, "HUD_ORB_QUEST_VIGNETTE")
        end

        quest:SetTimer(raceTimer, GUI_RaceTime)
        quest:SetTimer(killRaceTimer, GUI_RaceTime + 20)
        runningGameTimerID = quest:AddQuestInfoTimer(raceTimer, "HUD_CLOCK_ICON", 1.0)
        quest:SetStateInt("RaceHUDTimerID", runningGameTimerID or 0)
        quest:DisplayQuestInfo(true)

        if not green then
            quest:SetThingHasInformation(me, false, true, false)
            green = true
        end
    end

    while not quest:IsActiveThreadTerminating() do
        if raceMode == 0 then
            while raceMode == 0 do
                if not quest:NewScriptFrame(me) then
                    cleanup()
                    return
                end

                if (quest:GetStateInt("GameState") or 0) == 3 and not green then
                    quest:SetThingHasInformation(me, false, true, false)
                    green = true
                end

                if quest:IsDistanceBetweenThingsUnder(hero, me, 10.0) and quest:GetTimer(speedTimer) <= 0 then
                    SpeakPreArgueLine(quest, me, speedFriend, lineOfSpeech)
                    quest:SetTimer(speedTimer, 3)
                    lineOfSpeech = lineOfSpeech + 1
                end

                if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                    quest:StartMovieSequence()
                    quest:PauseAllNonScriptedEntities(true)
                    if (quest:GetHealth(me) or 0) > 0 then
                        me:Speak(hero, "TEXT_QST_028_FAST_APPRENTICE_BOAST", 0)
                    end

                    local ans = quest:GiveHeroYesNoQuestion(
                        "TEXT_QST_028_FAST_APPRENTICE_BOAST_QUESTION",
                        "TEXT_OBJECT_HERO_ANSWER_YES",
                        "TEXT_OBJECT_HERO_ANSWER_NO",
                        ""
                    )

                    if ans == 1 then
                        if (quest:GetHealth(me) or 0) > 0 then
                            me:Speak(hero, "TEXT_QST_028_FAST_APPRENTICE_RUN", 0)
                        end
                        startRace()
                    else
                        if (quest:GetHealth(me) or 0) > 0 then
                            me:Speak(hero, "TEXT_QST_028_FAST_APPRENTICE_REFUSE", 0)
                        end
                    end

                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    restoreFacing()
                end
            end
        elseif raceMode == 1 then
            while raceMode == 1 do
                if not quest:NewScriptFrame(me) then
                    cleanup()
                    return
                end

                if quest:IsDistanceBetweenThingsUnder(hero, me, 10.0) and quest:GetTimer(speedTimer) <= 0 then
                    SpeakPreArgueLine(quest, me, speedFriend, lineOfSpeech)
                    quest:SetTimer(speedTimer, 3)
                    lineOfSpeech = lineOfSpeech + 1
                end

                if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                    if runningGameTimerID and runningGameTimerID > 0 then
                        quest:RemoveQuestInfoElement(runningGameTimerID)
                        runningGameTimerID = -1
                    end
                    quest:DisplayQuestInfo(false)

                    if quest:GetStateBool("ReachedPlatform") then
                        if quest:GetTimer(raceTimer) > 0 then
                            quest:StartMovieSequence()
                            quest:PauseAllNonScriptedEntities(true)
                            if (quest:GetHealth(me) or 0) > 0 then
                                me:Speak(hero, "TEXT_QST_028_FAST_APPRENTICE_SUCCEED", 0)
                            end
                            raceMode = 3
                            quest:SetStateInt("SpeedTest_RaceMode", raceMode)
                            quest:GiveHeroGold(GUI_RaceGold)
                            quest:ClearThingHasInformation(me)
                            quest:PauseAllNonScriptedEntities(false)
                            quest:EndMovieSequence()
                            restoreFacing()
                        else
                            quest:StartMovieSequence()
                            quest:PauseAllNonScriptedEntities(true)
                            if (quest:GetHealth(me) or 0) > 0 then
                                me:Speak(hero, "TEXT_QST_028_FAST_APPRENTICE_TOO_SLOW", 0)
                            end
                            raceMode = 2
                            quest:SetStateInt("SpeedTest_RaceMode", raceMode)
                            if not quest:GetStateBool("ReachedPlatform") and raceMarker then
                                quest:MiniMapRemoveMarker(raceMarker)
                            end
                            quest:PauseAllNonScriptedEntities(false)
                            quest:EndMovieSequence()
                            restoreFacing()
                        end
                    else
                        quest:StartMovieSequence()
                        quest:PauseAllNonScriptedEntities(true)
                        if (quest:GetHealth(me) or 0) > 0 then
                            me:Speak(hero, "TEXT_QST_028_FAST_APPRENTICE_NO_PLATFORM", 0)
                        end
                        raceMode = 2
                        quest:SetStateInt("SpeedTest_RaceMode", raceMode)
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        restoreFacing()
                    end
                elseif quest:GetTimer(killRaceTimer) <= 0 then
                    if runningGameTimerID and runningGameTimerID > 0 then
                        quest:RemoveQuestInfoElement(runningGameTimerID)
                        runningGameTimerID = -1
                    end
                    quest:DisplayQuestInfo(false)
                    if not quest:GetStateBool("ReachedPlatform") and raceMarker then
                        quest:MiniMapRemoveMarker(raceMarker)
                    end
                    raceMode = 2
                    quest:SetStateInt("SpeedTest_RaceMode", raceMode)
                end
            end
        elseif raceMode == 2 then
            while raceMode == 2 do
                if not quest:NewScriptFrame(me) then
                    cleanup()
                    return
                end

                if quest:IsDistanceBetweenThingsUnder(hero, me, 10.0) and quest:GetTimer(speedTimer) <= 0 then
                    SpeakPreArgueLine(quest, me, speedFriend, lineOfSpeech)
                    quest:SetTimer(speedTimer, 3)
                    lineOfSpeech = lineOfSpeech + 1
                end

                if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                    quest:StartMovieSequence()
                    quest:PauseAllNonScriptedEntities(true)
                    if (quest:GetHealth(me) or 0) > 0 then
                        me:Speak(hero, "TEXT_QST_028_FAST_APPRENTICE_RETURN_FAIL", 0)
                    end

                    local ans = quest:GiveHeroYesNoQuestion(
                        "TEXT_QST_028_FAST_APPRENTICE_RETURN_FAIL_QUESTION",
                        "TEXT_OBJECT_HERO_ANSWER_YES",
                        "TEXT_OBJECT_HERO_ANSWER_NO",
                        ""
                    )

                    if ans == 1 then
                        if (quest:GetHealth(me) or 0) > 0 then
                            me:Speak(hero, "TEXT_QST_028_FAST_APPRENTICE_RUN", 0)
                        end
                        startRace()
                    else
                        if (quest:GetHealth(me) or 0) > 0 then
                            me:Speak(hero, "TEXT_QST_028_FAST_APPRENTICE_REFUSE", 0)
                        end
                    end

                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    restoreFacing()
                end
            end
        elseif raceMode == 3 then
            if raceMarker then
                quest:MiniMapRemoveMarker(raceMarker)
            end
            while raceMode == 3 do
                if not quest:NewScriptFrame(me) then
                    cleanup()
                    return
                end

                if quest:IsDistanceBetweenThingsUnder(hero, me, 10.0) and quest:GetTimer(speedTimer) <= 0 then
                    SpeakPostArgueLine(quest, me, speedFriend, lineOfSpeech)
                    quest:SetTimer(speedTimer, 7)
                    lineOfSpeech = lineOfSpeech + 1
                end

                if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                    quest:StartMovieSequence()
                    quest:PauseAllNonScriptedEntities(true)

                    local ans = quest:GiveHeroYesNoQuestion(
                        "TEXT_QST_028_FAST_APPRENTICE_SUCCEED_QUESTION",
                        "TEXT_OBJECT_HERO_ANSWER_YES",
                        "TEXT_OBJECT_HERO_ANSWER_NO",
                        ""
                    )

                    if ans == 1 then
                        if (quest:GetHealth(me) or 0) > 0 then
                            me:Speak(hero, "TEXT_QST_028_FAST_APPRENTICE_SUCCEED_QUESTION_YES", 0)
                        end
                    else
                        if (quest:GetHealth(me) or 0) > 0 then
                            me:Speak(hero, "TEXT_QST_028_FAST_APPRENTICE_SUCCEED_QUESTION_NO", 0)
                        end
                    end

                    if raceMarker then
                        quest:MiniMapRemoveMarker(raceMarker)
                    end
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    restoreFacing()
                end
            end
        else
            if not quest:NewScriptFrame(me) then
                cleanup()
                return
            end
        end
    end

    cleanup()
end
