-- PreMeleeWhisper.lua
-- Entity script for PreMeleeWhisper (childhood tour guide)
-- Functional parity port of NScript::CQ_GuildTrainingPreMeleeScript::CPreMeleeWhisper (DECOMPILED-CODE/Q_GuildTrainingPreMelee.c)

function Init(quest, me)
    quest:Log("PreMeleeWhisper: Init() started.")
    quest:Log("PreMeleeWhisper: Init() completed.")
end

function Main(quest, me)
    quest:Log("PreMeleeWhisper: Main() started.")

    -- Lines 3508-3517: Immortal and friendly to all
    quest:EntitySetAsKillable(me, false, true)
    me:SetFriendsWithEverythingFlag(true)

    -- Wait until intro cutscenes have finished (lines 4035-4043)
    while not quest:GetStateBool("WhisperCutsceneFinished") do
        if not quest:NewScriptFrame(me) then
            return
        end
    end

    -- Acquire script control (StartScriptingEntity with SCRIPT_AI_PRIORITY_HIGHEST)
    -- Do not call me:TakeExclusiveControl() as that disables creature locomotion stategroups.
    while not me:AcquireControl(4) do
        if not quest:NewScriptFrame(me) then
            return
        end
    end

    -- Dynamically register timer for tour guide chatter (lines 3550-3553)
    local chatTimer = quest:RegisterTimer()
    quest:SetTimer(chatTimer, 0)

    -- Retrieve hero fresh after cutscene and start following (lines 3554-3561)
    local hero = quest:GetHero()
    if hero then
        me:FollowThing(hero, 1.0, true)
    end

    -- Follow loop until Guildmaster commands Whisper to stop following (lines 3572-4024)
    while not quest:GetStateBool("WhisperStopFollowing") do
        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(chatTimer)
            me:ReleaseControl()
            return
        end

        local currentHero = quest:GetHero()

        -- Check direct interaction from hero (lines 3577-3672)
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            me:ClearCommands()

            if quest:GetHealth(me) > 0.0 and currentHero then
                me:Speak(currentHero, "TEXT_QST_028_TEEN_WHISPER_PRE_MELEE_GUIDE_CHAT", 0, false, true, false)
            end

            if currentHero then
                me:FollowThing(currentHero, 1.0, true)
            end
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end

        -- Check nearest tour guide marker (lines 3673-4015)
        local marker = quest:GetNearestWithScriptName(me, "PreMeleeChatMarker")
        if marker and not marker:IsNull() and currentHero then
            local markerPos = marker:GetPos()
            local heroPos = currentHero:GetPos()

            if markerPos and heroPos and markerPos.z and heroPos.z then
                local heightDiff = math.abs(markerPos.z - heroPos.z)

                if quest:IsDistanceBetweenThingsUnder(me, marker, 7.0)
                    and quest:IsDistanceBetweenThingsUnder(me, currentHero, 7.0)
                    and quest:GetTimer(chatTimer) <= 5
                    and heightDiff <= 1.0 then

                    local markerIdStr = marker:GetDataString()
                    local markerId = tonumber(markerIdStr)

                    -- Remove all markers with the matching data ID string (lines 3709-3756)
                    local allMarkers = quest:GetAllThingsWithScriptName("PreMeleeChatMarker")
                    if allMarkers then
                        for _, m in ipairs(allMarkers) do
                            if m and not m:IsNull() then
                                if tonumber(m:GetDataString()) == markerId then
                                    quest:RemoveThing(m, false, true)
                                end
                            end
                        end
                    end

                    local conv = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(conv, currentHero)
                    quest:SetTimer(chatTimer, 10)

                    local lineKey = nil
                    if markerId == 2 then
                        lineKey = "TEXT_QST_028_TEEN_WHISPER_PRE_MELEE_GUIDE_LIBRARY"
                    elseif markerId == 4 then
                        lineKey = "TEXT_QST_028_TEEN_WHISPER_PRE_MELEE_GUIDE_SHOP"
                    elseif markerId == 5 then
                        lineKey = "TEXT_QST_028_TEEN_WHISPER_PRE_MELEE_GUIDE_CLOISTERS"
                    elseif markerId == 6 then
                        lineKey = "TEXT_QST_028_TEEN_WHISPER_PRE_MELEE_GUIDE_GRAVE1"
                    elseif markerId == 7 then
                        lineKey = "TEXT_QST_028_TEEN_WHISPER_PRE_MELEE_GUIDE_GRAVE2"
                    elseif markerId == 8 then
                        lineKey = "TEXT_QST_028_TEEN_WHISPER_PRE_MELEE_GUIDE_GRAVE3"
                    elseif markerId == 9 then
                        lineKey = "TEXT_QST_028_TEEN_WHISPER_PRE_MELEE_GUIDE_GRAVE4"
                    elseif markerId == 10 then
                        lineKey = "TEXT_QST_028_TEEN_WHISPER_PRE_MELEE_GUIDE_MAZE"
                    elseif markerId == 11 then
                        lineKey = "TEXT_QST_028_TEEN_WHISPER_PRE_MELEE_GUIDE_WILL"
                    elseif markerId == 13 then
                        lineKey = "TEXT_QST_028_TEEN_WHISPER_PRE_MELEE_GUIDE_WOODS"
                    elseif markerId == 14 then
                        lineKey = "TEXT_QST_028_TEEN_WHISPER_PRE_MELEE_GUIDE_SKILL"
                    elseif markerId == 15 then
                        lineKey = "TEXT_QST_028_TEEN_WHISPER_PRE_MELEE_GUIDE_SERVANTS"
                    elseif markerId == 16 then
                        lineKey = "TEXT_QST_028_TEEN_WHISPER_PRE_MELEE_GUIDE_MAIN_DORM"
                    elseif markerId == 19 then
                        lineKey = "TEXT_QST_028_TEEN_WHISPER_PRE_MELEE_GUIDE_DOOR"
                    elseif markerId == 20 then
                        lineKey = "TEXT_QST_028_TEEN_WHISPER_PRE_MELEE_GUIDE_DINING_ROOM"
                    end

                    if lineKey then
                        quest:AddLineToConversation(conv, lineKey, me, currentHero)
                    end
                end
            end
        end
    end

    quest:DeregisterTimer(chatTimer)
    me:ReleaseControl()
    quest:Log("PreMeleeWhisper: Main() completed.")
end