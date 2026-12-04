-- SkillApprentice.lua
-- Functional parity implementation of NScript::CQ_GuildTrainingScript::CSkillApprentice
-- Guild Training Archery Apprentice: offers graduation archery test, monitors performance, awards grades.

local MY_NAME = "SkillApprentice"
local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_WALK = 0

-- Constants from main.def
local GUI_SkillTimer = 60
local GUI_SkillGrades = { 150, 120, 80, 50, 25, 10, 0 }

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

    local marker = quest:GetThingWithScriptName("SkillApprenticeTargetMarker")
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
            if skillGrade == 7 then
                quest:AddLineToConversation(conv, "TEXT_QST_028_APPRENTICE_SKILL_APLUS_COMMENT", me, hero, false)
            elseif skillGrade > 0 then
                quest:AddLineToConversation(conv, "TEXT_QST_028_APPRENTICE_SKILL_NOT_APLUS_COMMENT", me, hero, false)
            else
                quest:AddLineToConversation(conv, "TEXT_QST_028_APPRENTICE_SKILL_EARLY_COMMENT", me, hero, false)
            end
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if me:IsPerformingScriptTask() then
                me:ClearCommands()
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                if (quest:GetHealth(me) or 0) > 0 then
                    me:Speak(hero, "TEXT_QST_028_APPRENTICE_SKILL_EARLY", 0)
                end
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            elseif quest:GetMasterGameState("HeroTakingGuildTest") then
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                if (quest:GetHealth(me) or 0) > 0 then
                    me:Speak(hero, "TEXT_QST_028_APPRENTICE_SKILL_TEST_ALREADY", 0)
                end
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            else
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                if (quest:GetHealth(me) or 0) > 0 then
                    me:Speak(hero, "TEXT_QST_028_APPRENTICE_SKILL_HELLO", 0)
                end

                local ans = quest:GiveHeroYesNoQuestion(
                    "TEXT_QST_028_APPRENTICE_SKILL_QUESTION",
                    "TEXT_OBJECT_HERO_ANSWER_YES",
                    "TEXT_OBJECT_HERO_ANSWER_NO",
                    ""
                )

                if ans == 1 then
                    local currentGrade = quest:GetMasterGameState("GlobalSkillGrade") or 0
                    if currentGrade ~= 7 and (quest:GetHealth(me) or 0) > 0 then
                        me:Speak(hero, "TEXT_QST_028_APPRENTICE_SKILL_TIME_LIMIT_APLUS", 0)
                    end
                    if (quest:GetHealth(me) or 0) > 0 then
                        me:Speak(hero, "TEXT_QST_028_APPRENTICE_SKILL_TIME_LIMIT", 0)
                    end
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()

                    quest:SetPlayerUsingRangedDummies(true)
                    quest:SetMasterGameState("HeroTakingGuildTest", true)

                    local skillTimer = quest:RegisterTimer()

                    local function endTestCleanup()
                        quest:SetMasterGameState("HeroTakingGuildTest", false)
                        quest:SetPlayerUsingRangedDummies(false)
                        quest:DeregisterTimer(skillTimer)
                    end

                    while not quest:MsgOnHeroFiredRangedWeapon() do
                        if not quest:NewScriptFrame(me) then
                            endTestCleanup()
                            cleanup()
                            return
                        end
                    end

                    quest:SetTimer(skillTimer, GUI_SkillTimer)
                    quest:SetMasterGameState("SkillScore", 0)
                    local disqualified = false
                    local newHighScore = false
                    local playerNotWarned = true

                    local highScoreBar = quest:AddQuestInfoCounter("HUD_ICON_MULTI_ARROW", 0, 1.0)
                    local scoreBar = quest:AddQuestInfoCounter("HUD_ICON_ARROW", 0, 1.0)
                    local timerBar = quest:AddQuestInfoTimer(skillTimer, "HUD_CLOCK_ICON", 1.0)
                    quest:DisplayQuestInfo(true)

                    local highestScore = quest:GetMasterGameState("HighestSkillScore") or 0
                    if highScoreBar and highScoreBar > 0 then
                        quest:UpdateQuestInfoCounter(highScoreBar, highestScore, -1)
                    end

                    local archeryRing = quest:GetThingWithScriptName("ArcheryRing")

                    while quest:GetTimer(skillTimer) > 0 and not disqualified do
                        if not quest:NewScriptFrame(me) then
                            quest:DisplayQuestInfo(false)
                            if highScoreBar and highScoreBar > 0 then quest:RemoveQuestInfoElement(highScoreBar) end
                            if scoreBar and scoreBar > 0 then quest:RemoveQuestInfoElement(scoreBar) end
                            if timerBar and timerBar > 0 then quest:RemoveQuestInfoElement(timerBar) end
                            endTestCleanup()
                            cleanup()
                            return
                        end

                        if quest:GetMasterGameState("GuildWarningOccuring") then
                            disqualified = true
                        end

                        local score = quest:GetMasterGameState("SkillScore") or 0
                        highestScore = quest:GetMasterGameState("HighestSkillScore") or 0
                        if score > highestScore then
                            highestScore = score
                            quest:SetMasterGameState("HighestSkillScore", highestScore)
                            newHighScore = true
                            if highScoreBar and highScoreBar > 0 then
                                quest:UpdateQuestInfoCounter(highScoreBar, highestScore, -1)
                            end
                        end

                        if scoreBar and scoreBar > 0 then
                            quest:UpdateQuestInfoCounter(scoreBar, score, -1)
                        end

                        if archeryRing and quest:IsDistanceBetweenThingsOver(hero, archeryRing, 6.0) then
                            if playerNotWarned then
                                playerNotWarned = false
                                local conv = quest:AddNewConversation(me, false, false)
                                quest:AddPersonToConversation(conv, hero)
                                quest:AddLineToConversation(conv, "TEXT_QST_028_APPRENTICE_SKILL_RING_OUT", me, hero, false)
                            end
                            disqualified = true
                        end
                    end

                    while not quest:IsHeroControlledByPlayer() do
                        if not quest:NewScriptFrame(me) then
                            quest:DisplayQuestInfo(false)
                            if highScoreBar and highScoreBar > 0 then quest:RemoveQuestInfoElement(highScoreBar) end
                            if scoreBar and scoreBar > 0 then quest:RemoveQuestInfoElement(scoreBar) end
                            if timerBar and timerBar > 0 then quest:RemoveQuestInfoElement(timerBar) end
                            endTestCleanup()
                            cleanup()
                            return
                        end
                    end

                    quest:DisplayQuestInfo(false)
                    if highScoreBar and highScoreBar > 0 then quest:RemoveQuestInfoElement(highScoreBar) end
                    if scoreBar and scoreBar > 0 then quest:RemoveQuestInfoElement(scoreBar) end
                    if timerBar and timerBar > 0 then quest:RemoveQuestInfoElement(timerBar) end

                    if not disqualified then
                        local score = quest:GetMasterGameState("SkillScore") or 0
                        local gradeIdx = 6
                        for idx = 1, #GUI_SkillGrades do
                            if score >= GUI_SkillGrades[idx] then
                                gradeIdx = idx - 1
                                break
                            end
                        end
                        local gradeValue = 7 - gradeIdx

                        me:ReleaseControl()
                        if quest:StartCutscene({ HERO = hero, ME = me }, nil, true) then
                            quest:RunCutscene("CS_GUILD_DEPARTURE_SKILL_TEST_END", true, false)
                            if newHighScore then
                                quest:RunCutscene("CS_GUILD_DEPARTURE_SKILL_TEST_HIGH", true, false)
                            end

                            local curGrade = quest:GetMasterGameState("GlobalSkillGrade") or 0
                            if gradeIdx == 0 then
                                if curGrade == 7 then
                                    quest:RunCutscene("CS_GUILD_DEPARTURE_SKILL_TEST_APLUS", true, false)
                                else
                                    quest:RunCutscene("CS_GUILD_DEPARTURE_SKILL_TEST_APLUS_PRIZE", true, false)
                                    quest:ClearThingHasInformation(me)
                                    hasInformation = false
                                end
                            elseif gradeIdx == 1 then
                                quest:RunCutscene("CS_GUILD_DEPARTURE_SKILL_TEST_A", true, false)
                            elseif gradeIdx == 2 then
                                quest:RunCutscene("CS_GUILD_DEPARTURE_SKILL_TEST_B", true, false)
                            elseif gradeIdx == 3 then
                                quest:RunCutscene("CS_GUILD_DEPARTURE_SKILL_TEST_C", true, false)
                            elseif gradeIdx == 4 then
                                quest:RunCutscene("CS_GUILD_DEPARTURE_SKILL_TEST_D", true, false)
                            elseif gradeIdx == 5 then
                                quest:RunCutscene("CS_GUILD_DEPARTURE_SKILL_TEST_E", true, false)
                            else
                                quest:RunCutscene("CS_GUILD_DEPARTURE_SKILL_TEST_F", true, false)
                            end

                            if curGrade < gradeValue then
                                quest:SetMasterGameState("GlobalSkillGrade", gradeValue)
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
                        me:Speak(hero, "TEXT_QST_028_APPRENTICE_SKILL_RETURN", 0)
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
