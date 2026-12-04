-- WillApprentice.lua
-- Functional parity implementation of NScript::CQ_GuildTrainingScript::CWillApprentice
-- Guild Training Will Apprentice: offers graduation will test, monitors performance, evaluates grades.

local MY_NAME = "WillApprentice"
local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_WALK = 0

-- Constants from main.def
local GUI_WillTimer = 30
local GUI_WillGrades = { 11, 10, 8, 6, 3, 1, 0 }

function Init(quest, me)
    quest:Log(MY_NAME .. ": Init() called.")
end

function Main(quest, me)
    if not me or not me:IsAlive() then return end
    quest:Log(MY_NAME .. ": Main() started.")

    local hero = quest:GetHero()

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame(me) then return end
    end

    quest:SetIsPushableByHero(me, false)
    quest:SetThingHasInformation(me, false, true, false)
    quest:EntitySetAsKillable(me, false, true)

    local village = quest:GetNearestWithDefName(me, "VILLAGE_GUILD_COMPLEX_INSIDE")
    if village then
        quest:EntityAttachToVillage(me, village)
    end
    me:SetFriendsWithEverythingFlag(true)

    local marker = quest:GetThingWithScriptName("WillApprenticeTargetMarker")
    local chatTimer = quest:RegisterTimer()
    quest:SetTimer(chatTimer, 10)
    local hasInformation = false

    local function cleanup()
        quest:DeregisterTimer(chatTimer)
    end

    while not quest:IsActiveThreadTerminating() do
        local isDeparture = quest:IsQuestActive("Q_GuildTrainingDeparture")
        local meleeGrade = quest:GetMasterGameState("GlobalMeleeGrade") or 0
        local skillGrade = quest:GetMasterGameState("GlobalSkillGrade") or 0
        local willGrade = quest:GetMasterGameState("GlobalWillGrade") or 0

        if isDeparture then
            if meleeGrade < 4 and skillGrade < 4 and willGrade < 4 then
                if not hasInformation then
                    quest:SetThingHasInformation(me, false, true, false)
                    hasInformation = true
                end
            else
                if hasInformation then
                    quest:ClearThingHasInformation(me)
                    hasInformation = false
                end
            end
        end

        if marker and quest:IsDistanceBetweenThingsOver(me, marker, 4.0) then
            if not me:IsPerformingScriptTask() then
                me:MoveToPosition_NonBlocking(marker:GetPos(), 3.0, ENTITY_MOVE_WALK)
            end
        elseif quest:IsDistanceBetweenThingsUnder(me, hero, 10.0) and quest:GetTimer(chatTimer) <= 0 then
            quest:EntitySetFacingAngleTowardsThing(me, hero, false)
            quest:SetTimer(chatTimer, 20)
            local conv = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(conv, hero)
            if willGrade == 7 then
                quest:AddLineToConversation(conv, "TEXT_QST_028_APPRENTICE_WILL_APLUS_COMMENT", me, hero, false)
            elseif willGrade > 0 then
                quest:AddLineToConversation(conv, "TEXT_QST_028_APPRENTICE_WILL_NOT_APLUS_COMMENT", me, hero, false)
            else
                quest:AddLineToConversation(conv, "TEXT_QST_028_APPRENTICE_WILL_EARLY_COMMENT", me, hero, false)
            end
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if me:IsPerformingScriptTask() then
                me:ClearCommands()
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                if (quest:GetHealth(me) or 0) > 0 then
                    me:Speak(hero, "TEXT_QST_028_APPRENTICE_WILL_EARLY", 0)
                end
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            elseif quest:GetMasterGameState("HeroTakingGuildTest") then
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                if (quest:GetHealth(me) or 0) > 0 then
                    me:Speak(hero, "TEXT_QST_028_APPRENTICE_WILL_MULTI_GRADE", 0)
                end
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            else
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)

                local ans = quest:GiveHeroYesNoQuestion(
                    "TEXT_QST_028_APPRENTICE_WILL_HELLO",
                    "TEXT_OBJECT_HERO_ANSWER_YES",
                    "TEXT_OBJECT_HERO_ANSWER_NO",
                    ""
                )

                if ans == 1 then
                    if (quest:GetHealth(me) or 0) > 0 then
                        me:Speak(hero, "TEXT_QST_028_APPRENTICE_WILL_INTRO", 0)
                    end
                    local currentGrade = quest:GetMasterGameState("GlobalWillGrade") or 0
                    if currentGrade ~= 7 and (quest:GetHealth(me) or 0) > 0 then
                        me:Speak(hero, "TEXT_QST_028_APPRENTICE_WILL_INTRO_APLUS", 0)
                    end
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()

                    quest:SetPlayerUsingWillDummies(true)
                    quest:SetMasterGameState("HeroTakingGuildTest", true)

                    local willTimer = quest:RegisterTimer()
                    local viewTimer = quest:RegisterTimer()

                    local function endTestCleanup()
                        quest:SetMasterGameState("HeroTakingGuildTest", false)
                        quest:SetPlayerUsingWillDummies(false)
                        quest:DeregisterTimer(willTimer)
                        quest:DeregisterTimer(viewTimer)
                    end

                    while not quest:MsgOnHeroCastSpell() do
                        if not quest:NewScriptFrame(me) then
                            endTestCleanup()
                            cleanup()
                            return
                        end
                    end

                    quest:SetTimer(willTimer, GUI_WillTimer)
                    quest:SetMasterGameState("WillScore", 0)
                    local willHelpTimer = quest:GetStateInt("WillHelpTimer") or 0
                    if willHelpTimer > 0 then
                        quest:SetTimer(willHelpTimer, 0)
                    end

                    local scoreBar = quest:AddQuestInfoCounter("HUD_ICON_ARROW", 0, 1.0)
                    local timerBar = quest:AddQuestInfoTimer(willTimer, "HUD_CLOCK_ICON", 1.0)
                    quest:DisplayQuestInfo(true)
                    quest:SetTimer(viewTimer, 0)

                    local disqualified = false
                    while quest:GetTimer(willTimer) > 0 and not disqualified do
                        if not quest:NewScriptFrame(me) then
                            quest:DisplayQuestInfo(false)
                            if scoreBar and scoreBar > 0 then quest:RemoveQuestInfoElement(scoreBar) end
                            if timerBar and timerBar > 0 then quest:RemoveQuestInfoElement(timerBar) end
                            endTestCleanup()
                            cleanup()
                            return
                        end

                        if quest:GetTimer(viewTimer) <= 0 then
                            quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                            quest:SetTimer(viewTimer, 2)
                        end

                        if quest:GetMasterGameState("GuildWarningOccuring") then
                            disqualified = true
                        end

                        willHelpTimer = quest:GetStateInt("WillHelpTimer") or 0
                        if (quest:GetHeroWillEnergy() or 0) <= 0 and (willHelpTimer <= 0 or quest:GetTimer(willHelpTimer) <= 0) then
                            local conv = quest:AddNewConversation(me, false, false)
                            quest:AddPersonToConversation(conv, hero)
                            quest:AddLineToConversation(conv, "TEXT_QST_028_APPRENTICE_WILL_NO_WILL", me, hero, false)
                            if willHelpTimer > 0 then
                                quest:SetTimer(willHelpTimer, 8)
                            end
                        end

                        if quest:IsDistanceBetweenThingsOver(hero, me, 30.0) then
                            disqualified = true
                        end

                        local score = quest:GetMasterGameState("WillScore") or 0
                        if scoreBar and scoreBar > 0 then
                            quest:UpdateQuestInfoCounter(scoreBar, score, -1)
                        end
                    end

                    while not quest:IsHeroControlledByPlayer() do
                        if not quest:NewScriptFrame(me) then
                            quest:DisplayQuestInfo(false)
                            if scoreBar and scoreBar > 0 then quest:RemoveQuestInfoElement(scoreBar) end
                            if timerBar and timerBar > 0 then quest:RemoveQuestInfoElement(timerBar) end
                            endTestCleanup()
                            cleanup()
                            return
                        end
                    end

                    quest:DisplayQuestInfo(false)
                    if scoreBar and scoreBar > 0 then quest:RemoveQuestInfoElement(scoreBar) end
                    if timerBar and timerBar > 0 then quest:RemoveQuestInfoElement(timerBar) end

                    if not disqualified then
                        local score = quest:GetMasterGameState("WillScore") or 0
                        local gradeIdx = 6
                        for idx = 1, #GUI_WillGrades do
                            if score >= GUI_WillGrades[idx] then
                                gradeIdx = idx - 1
                                break
                            end
                        end
                        local gradeValue = 7 - gradeIdx

                        me:ReleaseControl()
                        if quest:StartCutscene({ HERO = hero, ME = me }, nil, true) then
                            quest:RunCutscene("CS_GUILD_DEPARTURE_WILL_TEST_END", true, false)

                            local curGrade = quest:GetMasterGameState("GlobalWillGrade") or 0
                            if gradeIdx == 0 then
                                if curGrade == 7 then
                                    quest:RunCutscene("CS_GUILD_DEPARTURE_WILL_TEST_APLUS", true, false)
                                else
                                    quest:RunCutscene("CS_GUILD_DEPARTURE_WILL_TEST_APLUS_PRIZE", true, false)
                                    quest:ClearThingHasInformation(me)
                                    hasInformation = false
                                end
                            elseif gradeIdx == 1 then
                                quest:RunCutscene("CS_GUILD_DEPARTURE_WILL_TEST_A", true, false)
                            elseif gradeIdx == 2 then
                                quest:RunCutscene("CS_GUILD_DEPARTURE_WILL_TEST_B", true, false)
                            elseif gradeIdx == 3 then
                                quest:RunCutscene("CS_GUILD_DEPARTURE_WILL_TEST_C", true, false)
                            elseif gradeIdx == 4 then
                                quest:RunCutscene("CS_GUILD_DEPARTURE_WILL_TEST_D", true, false)
                            elseif gradeIdx == 5 then
                                quest:RunCutscene("CS_GUILD_DEPARTURE_WILL_TEST_E", true, false)
                            else
                                quest:RunCutscene("CS_GUILD_DEPARTURE_WILL_TEST_F", true, false)
                            end

                            if curGrade < gradeValue then
                                quest:SetMasterGameState("GlobalWillGrade", gradeValue)
                            end
                            quest:EndCutscene()
                        end

                        while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                            if not quest:NewScriptFrame(me) then
                                endTestCleanup()
                                cleanup()
                                return
                            end
                        end
                    end

                    endTestCleanup()
                else
                    if (quest:GetHealth(me) or 0) > 0 then
                        me:Speak(hero, "TEXT_QST_028_APPRENTICE_WILL_RETURN", 0)
                    end
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                end
            end
        end

        if not quest:NewScriptFrame(me) then
            cleanup()
            return
        end
    end

    cleanup()
end
