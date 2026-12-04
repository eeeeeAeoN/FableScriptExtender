-- TheRealGuildmaster.lua
-- Entity script for Guildmaster (Will Teacher) in GuildTrainingWill
-- Functional parity port of NScript::CQ_GuildTrainingWillScript::CTheRealGuildmaster

local HERO_ABILITY_LIGHTNING_SPELL = 11   -- EHeroAbility: HERO_ABILITY_LIGHTNING_SPELL
local GUI_WILL_TIMER               = 30.0 -- From main.def: GUI_WillTimer
local TARGETING_PRE_TEST           = 26   -- TALKABLE (2) | SHOOTABLE (8) | MELEE (16)
local TARGETING_POST_TEST          = 58   -- ZTARGETING (32) | TALKABLE (2) | SHOOTABLE (8) | MELEE (16)

local function PlayCutsceneSafe(quest, me, cutsceneName, actors, flags, args, skippable)
    me:ReleaseControl()
    quest:PlayCutscene(cutsceneName, actors, flags, args, skippable)
    while not me:AcquireControl(5) do
        if not quest:NewScriptFrame(me) then
            return false
        end
    end
    return true
end

function Init(quest, me)
    quest:Log("TheRealGuildmaster (Will): Init() started.")
    quest:Log("TheRealGuildmaster (Will): Init() completed.")
end

function Main(quest, me)
    quest:Log("TheRealGuildmaster (Will): Main() started.")

    while not me:AcquireControl(5) do
        if not quest:NewScriptFrame(me) then
            return
        end
    end
    quest:EntitySetAsKillable(me, false, true)

    -- Cache hero once outside of loops (Rule 3)
    local hero = quest:GetHero()

    quest:EntitySetAlwaysBlockAttacksFromThing(me, hero, true)
    quest:SetThingHasInformation(me, false)
    quest:SetPlayerUsingWillDummies(true)
    me:SetIsPushableByHero(false)

    local chatTimer = quest:RegisterTimer()
    quest:SetTimer(chatTimer, 0)
    local chatSentence = 0

    quest:EntitySetTargetingType(me, TARGETING_PRE_TEST)

    local isXbox = quest:IsXbox()

    -- If the test was already finished (e.g. loaded from a savegame), skip straight to post-test
    if not quest:GetStateBool("TestFinished") then

        local standMarker = quest:GetThingWithScriptName("M_WillTeacherStand")
        if standMarker then
            me:MoveToPosition_NonBlocking(standMarker:GetPos(), 3.0, 0)
        end

        -- =====================================================================
        -- Phase 1: Standby, waiting for Hero to talk
        -- =====================================================================
        while quest:GetStateInt("TutorialState") == 1 do
            if not quest:NewScriptFrame(me) then
                quest:DeregisterTimer(chatTimer)
                return
            end

            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                if quest:GetMasterGameState("HeroTakingGuildTest") then
                    quest:StartMovieSequence()
                    quest:PauseAllNonScriptedEntities(true)
                    me:ClearCommands()
                    if quest:GetHealth(me) > 0 then
                        me:Speak(hero, "TEXT_QST_028_GUILDMASTER_WILL_NOT_START", 0, false, true, false)
                    end
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    if quest:IsActiveThreadTerminating() then
                        quest:DeregisterTimer(chatTimer)
                        return
                    end
                else
                    quest:SetStateInt("TutorialState", 2)
                end
            end

            -- Ambient proximity comments when Hero is within 5.5 units
            if quest:GetStateInt("TutorialState") == 1
                and quest:IsDistanceBetweenThingsUnder(hero, me, 5.5)
                and quest:GetTimer(chatTimer) <= 0
                and not me:IsPerformingScriptTask() then
                local convo = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(convo, hero)
                quest:SetTimer(chatTimer, 10)
                if chatSentence == 1 then
                    quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                    quest:AddLineToConversation(convo, "TEXT_QST_028_GUILDMASTER_WILL_COMMENT_SECOND", me, hero, false)
                    chatSentence = 0
                else
                    quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                    quest:AddLineToConversation(convo, "TEXT_QST_028_GUILDMASTER_WILL_COMMENT_FIRST", me, hero, false)
                    chatSentence = 1
                end
            end
        end

        -- =====================================================================
        -- Phase 2: Start Test & Repeatable Training Loop
        -- =====================================================================
        quest:SetMasterGameState("HeroTakingGuildTest", true)

        local viewTimer = quest:RegisterTimer()
        local repeatTest = false

        repeat
            if not quest:NewScriptFrame(me) then
                quest:DeregisterTimer(viewTimer)
                quest:DeregisterTimer(chatTimer)
                return
            end

            quest:SetStateInt("TutorialState", 2)

            local actorsCommon = {
                HERO = hero,
                TEACHER = me
            }

            -- Give Lightning Spell and mark will training started
            quest:GiveHeroAbility(HERO_ABILITY_LIGHTNING_SPELL, true)
            quest:SetMasterGameState("WillTrainingStarted", true)

            -- Cutscene: CS_GUILD_WILL_LIGHTNING
            if not PlayCutsceneSafe(quest, me, "CS_GUILD_WILL_LIGHTNING", actorsCommon, nil, nil, true) then
                quest:DeregisterTimer(viewTimer)
                quest:DeregisterTimer(chatTimer)
                return
            end

            -- Instructions and Logbook Tutorial Entry
            if isXbox then
                quest:DisplayGameInfo("TEXT_QST_028_WILL_INSTRUCTIONS_ZAP")
                while not quest:MsgIsGameInfoClickedPast() do
                    if not quest:NewScriptFrame(me) then
                        quest:DeregisterTimer(viewTimer)
                        quest:DeregisterTimer(chatTimer)
                        return
                    end
                end
                quest:AddLogbookTutorialEntry("TEXT_QST_LOG_COMBAT_USINGSPELLS")
            else
                quest:DisplayGameInfo("TEXT_QST_028_WILL_INSTRUCTIONS_ZAP_PC")
                while not quest:MsgIsGameInfoClickedPast() do
                    if not quest:NewScriptFrame(me) then
                        quest:DeregisterTimer(viewTimer)
                        quest:DeregisterTimer(chatTimer)
                        return
                    end
                end
                quest:AddLogbookTutorialEntryPC("TEXT_QST_LOG_COMBAT_USINGSPELLS")
            end

            quest:SetMasterGameState("WillScore", 0)
            quest:SetTimer(viewTimer, 0)
            local spokenToMe = false

            -- -----------------------------------------------------------------
            -- Practice Lightning on Dummies
            -- -----------------------------------------------------------------
            while quest:GetStateInt("TutorialState") == 2 do
                if not quest:NewScriptFrame(me) then
                    quest:DeregisterTimer(viewTimer)
                    quest:DeregisterTimer(chatTimer)
                    return
                end

                while not spokenToMe and quest:GetMasterGameState("WillScore") == 0 do
                    if not quest:NewScriptFrame(me) then
                        quest:DeregisterTimer(viewTimer)
                        quest:DeregisterTimer(chatTimer)
                        return
                    end

                    if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                        spokenToMe = true
                    end

                    if quest:GetTimer(viewTimer) <= 0 then
                        quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                        quest:SetTimer(viewTimer, 2)
                    end
                end

                if quest:GetMasterGameState("WillScore") > 0 then
                    quest:SetStateInt("TutorialState", 3)
                    if not PlayCutsceneSafe(quest, me, "CS_GUILD_WILL_TEST", actorsCommon, nil, nil, true) then
                        quest:DeregisterTimer(viewTimer)
                        quest:DeregisterTimer(chatTimer)
                        return
                    end
                end

                if spokenToMe then
                    spokenToMe = false
                    if isXbox then
                        quest:DisplayGameInfo("TEXT_QST_028_WILL_INSTRUCTIONS_ZAP")
                        while not quest:MsgIsGameInfoClickedPast() do
                            if not quest:NewScriptFrame(me) then
                                quest:DeregisterTimer(viewTimer)
                                quest:DeregisterTimer(chatTimer)
                                return
                            end
                        end
                    else
                        quest:DisplayGameInfo("TEXT_QST_028_WILL_INSTRUCTIONS_ZAP_PC")
                        while not quest:MsgIsGameInfoClickedPast() do
                            if not quest:NewScriptFrame(me) then
                                quest:DeregisterTimer(viewTimer)
                                quest:DeregisterTimer(chatTimer)
                                return
                            end
                        end
                    end
                end
            end

            -- -----------------------------------------------------------------
            -- Instructions for Timed Test
            -- -----------------------------------------------------------------
            if isXbox then
                quest:DisplayGameInfo("TEXT_QST_028_WILL_INSTRUCTIONS_ZAPTEST")
                while not quest:MsgIsGameInfoClickedPast() do
                    if not quest:NewScriptFrame(me) then
                        quest:DeregisterTimer(viewTimer)
                        quest:DeregisterTimer(chatTimer)
                        return
                    end
                end
            else
                quest:DisplayGameInfo("TEXT_QST_028_WILL_INSTRUCTIONS_ZAPTEST_PC")
                while not quest:MsgIsGameInfoClickedPast() do
                    if not quest:NewScriptFrame(me) then
                        quest:DeregisterTimer(viewTimer)
                        quest:DeregisterTimer(chatTimer)
                        return
                    end
                end
            end

            -- -----------------------------------------------------------------
            -- Wait for Hero to Cast Spell to Start Timed Test
            -- -----------------------------------------------------------------
            while not quest:MsgOnHeroCastSpell() do
                if not quest:NewScriptFrame(me) then
                    quest:DeregisterTimer(viewTimer)
                    quest:DeregisterTimer(chatTimer)
                    return
                end

                if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                    if isXbox then
                        quest:DisplayGameInfo("TEXT_QST_028_WILL_INSTRUCTIONS_ZAP")
                        quest:DisplayGameInfo("TEXT_QST_028_WILL_INSTRUCTIONS_ZAPTEST")
                        while not quest:MsgIsGameInfoClickedPast() do
                            if not quest:NewScriptFrame(me) then
                                quest:DeregisterTimer(viewTimer)
                                quest:DeregisterTimer(chatTimer)
                                return
                            end
                        end
                    else
                        quest:DisplayGameInfo("TEXT_QST_028_WILL_INSTRUCTIONS_ZAP_PC")
                        quest:DisplayGameInfo("TEXT_QST_028_WILL_INSTRUCTIONS_ZAPTEST_PC")
                        while not quest:MsgIsGameInfoClickedPast() do
                            if not quest:NewScriptFrame(me) then
                                quest:DeregisterTimer(viewTimer)
                                quest:DeregisterTimer(chatTimer)
                                return
                            end
                        end
                    end
                end
            end

            -- -----------------------------------------------------------------
            -- 30-Second Timed Will Challenge
            -- -----------------------------------------------------------------
            local willTimer = quest:RegisterTimer()
            local willHelpTimer = quest:RegisterTimer()
            quest:SetTimer(willTimer, GUI_WILL_TIMER)
            quest:SetStateInt("TutorialState", 3)
            quest:SetMasterGameState("WillScore", 0)
            quest:SetTimer(willHelpTimer, 0)

            local scoreCounter = quest:AddQuestInfoCounter("HUD_ICON_ARROW", 0, 1.0)
            local timerElement = quest:AddQuestInfoTimer(willTimer, "HUD_CLOCK_ICON", 1.0)

            quest:DisplayQuestInfo(true)
            spokenToMe = false
            quest:SetTimer(viewTimer, 0)

            while quest:GetTimer(willTimer) > 0 and not spokenToMe do
                if not quest:NewScriptFrame(me) then
                    quest:DeregisterTimer(willHelpTimer)
                    quest:DeregisterTimer(willTimer)
                    quest:DeregisterTimer(viewTimer)
                    quest:DeregisterTimer(chatTimer)
                    return
                end

                if quest:GetTimer(viewTimer) <= 0 then
                    quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                    quest:SetTimer(viewTimer, 2)
                end

                quest:SetMasterGameState("WillTestOccuring", true)

                if quest:GetMasterGameState("GuildWarningOccuring") then
                    spokenToMe = true
                end

                if quest:GetHeroWillEnergy() <= 0 and quest:GetTimer(willHelpTimer) <= 0 then
                    local convo = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(convo, hero)
                    quest:AddLineToConversation(convo, "TEXT_QST_028_GUILDMASTER_WILL_NO_WILL", me, hero, false)
                    quest:SetTimer(willHelpTimer, 8)
                end

                if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                    if isXbox then
                        quest:DisplayGameInfo("TEXT_QST_028_WILL_INSTRUCTIONS_ZAP")
                        quest:DisplayGameInfo("TEXT_QST_028_WILL_INSTRUCTIONS_ZAPTEST")
                        while not quest:MsgIsGameInfoClickedPast() do
                            if not quest:NewScriptFrame(me) then
                                quest:DeregisterTimer(willHelpTimer)
                                quest:DeregisterTimer(willTimer)
                                quest:DeregisterTimer(viewTimer)
                                quest:DeregisterTimer(chatTimer)
                                return
                            end
                        end
                    else
                        quest:DisplayGameInfo("TEXT_QST_028_WILL_INSTRUCTIONS_ZAP_PC")
                        quest:DisplayGameInfo("TEXT_QST_028_WILL_INSTRUCTIONS_ZAPTEST_PC")
                        while not quest:MsgIsGameInfoClickedPast() do
                            if not quest:NewScriptFrame(me) then
                                quest:DeregisterTimer(willHelpTimer)
                                quest:DeregisterTimer(willTimer)
                                quest:DeregisterTimer(viewTimer)
                                quest:DeregisterTimer(chatTimer)
                                return
                            end
                        end
                    end
                end

                quest:UpdateQuestInfoCounter(scoreCounter, quest:GetMasterGameState("WillScore"), -1)
            end

            quest:SetMasterGameState("WillTestOccuring", false)

            while not quest:IsHeroControlledByPlayer() do
                if not quest:NewScriptFrame(me) then
                    quest:DeregisterTimer(willHelpTimer)
                    quest:DeregisterTimer(willTimer)
                    quest:DeregisterTimer(viewTimer)
                    quest:DeregisterTimer(chatTimer)
                    return
                end
            end

            quest:DisplayQuestInfo(false)
            quest:RemoveQuestInfoElement(scoreCounter)
            quest:RemoveQuestInfoElement(timerElement)
            quest:SetStateInt("TutorialState", 0)

            -- -----------------------------------------------------------------
            -- Cutscene Result + Continue / Retake Question
            -- -----------------------------------------------------------------
            me:ReleaseControl()
            quest:StartCutscene(actorsCommon, nil, true)

            if spokenToMe then
                quest:RunCutscene("CS_GUILD_WILL_DISQUALIFIED", true, false)
            else
                -- GUI_WillGrades from main.def: 11, 10, 8, 6, 3, 1, 0
                local finalScore = quest:GetMasterGameState("WillScore")
                local gradeTextKey = "TEXT_QST_028_GUILDMASTER_WILL_GRADE_F"

                if finalScore >= 11 then
                    gradeTextKey = "TEXT_QST_028_GUILDMASTER_WILL_GRADE_APLUS"
                elseif finalScore >= 10 then
                    gradeTextKey = "TEXT_QST_028_GUILDMASTER_WILL_GRADE_A"
                elseif finalScore >= 8 then
                    gradeTextKey = "TEXT_QST_028_GUILDMASTER_WILL_GRADE_B"
                elseif finalScore >= 6 then
                    gradeTextKey = "TEXT_QST_028_GUILDMASTER_WILL_GRADE_C"
                elseif finalScore >= 3 then
                    gradeTextKey = "TEXT_QST_028_GUILDMASTER_WILL_GRADE_D"
                elseif finalScore >= 1 then
                    gradeTextKey = "TEXT_QST_028_GUILDMASTER_WILL_GRADE_E"
                end

                quest:RunCutscene("CS_GUILD_WILL_WON_START", false, false)
                quest:RunCutscene("CS_GUILD_WILL_WON", false, false, { ["$GRADE"] = gradeTextKey })
            end

            quest:Pause(2.0)

            local answer = quest:GiveHeroYesNoQuestion(
                "TEXT_QST_028_GUILDMASTER_WILL_REPEAT_QUESTION",
                "TEXT_OBJECT_HERO_ANSWER_CONTINUE",
                "TEXT_OBJECT_HERO_ANSWER_RETAKE",
                ""
            )

            if answer < 0 then
                quest:EndCutscene()
                quest:DeregisterTimer(willHelpTimer)
                quest:DeregisterTimer(willTimer)
                quest:DeregisterTimer(viewTimer)
                quest:DeregisterTimer(chatTimer)
                return
            elseif answer == 1 then
                repeatTest = false
                quest:EndCutscene()
                quest:SetMasterGameState("MeleeApprenticeNeededForCutscene", true)

                local whisper = quest:GetThingWithScriptName("MeleeApprentice")
                if whisper then
                    while not whisper:AcquireControl(5) do
                        if not quest:NewScriptFrame(me) then
                            quest:SetMasterGameState("MeleeApprenticeNeededForCutscene", false)
                            quest:DeregisterTimer(willHelpTimer)
                            quest:DeregisterTimer(willTimer)
                            quest:DeregisterTimer(viewTimer)
                            quest:DeregisterTimer(chatTimer)
                            return
                        end
                    end
                    whisper:ReleaseControl()
                end

                quest:StartCutscene({ HERO = hero, TEACHER = me, WHISPER = whisper }, nil, true)
                quest:RunCutscene("CS_GUILD_WILL_CONTINUE", true, false)

                -- Question 2: Play with Whisper or Skip to Graduation
                local whisperAnswer = quest:GiveHeroYesNoQuestion(
                    "TEXT_QST_028_GUILDMASTER_PLAY_WHISPER_QUESTION",
                    "TEXT_OBJECT_HERO_ANSWER_CONTINUE",
                    "TEXT_OBJECT_HERO_ANSWER_PLAY",
                    ""
                )

                if whisperAnswer < 0 or quest:IsActiveThreadTerminating() then
                    quest:EndCutscene()
                    quest:SetMasterGameState("MeleeApprenticeNeededForCutscene", false)
                    quest:DeregisterTimer(willHelpTimer)
                    quest:DeregisterTimer(willTimer)
                    quest:DeregisterTimer(viewTimer)
                    quest:DeregisterTimer(chatTimer)
                    return
                elseif whisperAnswer == 1 then
                    -- Hero chose Continue (Skip playing with Whisper, graduate immediately)
                    if quest:GetHealth(me) > 0 then
                        quest:CutsceneActorSpeak("TEACHER", hero, "TEXT_QST_028_GUILDMASTER_PLAY_WHISPER_QUESTION_NO", 0, false, true, false)
                    end

                    quest:FadeScreenOut(0.5, 0.5)
                    quest:Pause(1.0)
                    quest:EndCutscene()
                    quest:PlayAVIMovie("Data\\Video\\2_guild_split_2_comp.xmv")
                    quest:ConfiscateAllHeroWeapons()

                    if quest:IsQuestActive("Q_GuildTrainingWoodsWill") then
                        quest:DeactivateQuestLater("Q_GuildTrainingWoodsWill", 0)
                    end

                    quest:SetTimeOfDay(11.0)
                    quest:ResetPlayerCreatureCombatMultiplier()
                    quest:SetHeroAsTeenager(false)
                    quest:ChangeHeroHealthBy(1000.0, true, false)

                    local meleeApprentice = quest:GetThingWithScriptName("MeleeApprentice")
                    if meleeApprentice then
                        quest:RemoveThing(meleeApprentice, false, true)
                    end
                    local meleeMarker = quest:GetThingWithScriptName("MeleeApprenticeMarker")
                    if meleeMarker then
                        quest:CreateCreature("CREATURE_RIVAL_HERO_WHISPER_APPRENTICE", meleeMarker:GetPos(), "MeleeApprentice")
                    end

                    local willApprentice = quest:GetThingWithScriptName("WillApprentice")
                    if not willApprentice or not willApprentice:IsAlive() then
                        local willMarker = quest:GetThingWithScriptName("WillApprenticeMarker")
                        if willMarker then
                            local created = quest:CreateCreature("CREATURE_GUILD_EVIL_APPRENTICE_MALE", willMarker:GetPos(), "WillApprentice")
                            if created then
                                created:SetToKillOnLevelUnload(false)
                            end
                        end
                    end

                    quest:SetQuestCardObjective("Q_GuildTraining", "TEXT_QUEST_GUILD_TRAINING_OBJECTIVE_06", "", "")
                    quest:AddLogbookTutorialEntry("TEXT_QST_LOG_HERO_ATTRIBUTES")

                    quest:SetPlayerUsingWillDummies(false)
                    quest:SetMasterGameState("HeroTakingGuildTest", false)
                    quest:SetStateInt("TutorialState", 4)
                    quest:SetStateBool("TestFinished", true)

                    local activeQuestName = quest:GetActiveQuestName()
                    quest:DeactivateQuestLater(activeQuestName, 0)

                    while quest:NewScriptFrame(me) do
                        -- Wait until thread terminates on quest deactivation
                    end

                    quest:EndCutscene()
                    quest:SetMasterGameState("MeleeApprenticeNeededForCutscene", false)
                    quest:DeregisterTimer(willHelpTimer)
                    quest:DeregisterTimer(willTimer)
                    quest:DeregisterTimer(viewTimer)
                    quest:DeregisterTimer(chatTimer)
                    return
                else
                    -- Hero chose Play (Play with Whisper in the Woods)
                    if quest:GetHealth(me) > 0 then
                        quest:CutsceneActorSpeak("TEACHER", hero, "TEXT_QST_028_GUILDMASTER_PLAY_WHISPER_QUESTION_YES", 0, false, true, false)
                    end
                    quest:EndCutscene()
                    quest:SetMasterGameState("MeleeApprenticeNeededForCutscene", false)
                    while not me:AcquireControl(5) do
                        if not quest:NewScriptFrame(me) then
                            quest:DeregisterTimer(willHelpTimer)
                            quest:DeregisterTimer(willTimer)
                            quest:DeregisterTimer(viewTimer)
                            quest:DeregisterTimer(chatTimer)
                            return
                        end
                    end
                end
            else
                -- Hero chose Retake
                quest:SetHeroWillEnergyLevel(1.0)
                quest:RunCutscene("CS_GUILD_MELEE_REPEAT", false, false)
                quest:EndCutscene()
                repeatTest = true
                while not me:AcquireControl(5) do
                    if not quest:NewScriptFrame(me) then
                        quest:DeregisterTimer(willHelpTimer)
                        quest:DeregisterTimer(willTimer)
                        quest:DeregisterTimer(viewTimer)
                        quest:DeregisterTimer(chatTimer)
                        return
                    end
                end
            end

            quest:DeregisterTimer(willHelpTimer)
            quest:DeregisterTimer(willTimer)
        until not repeatTest

        quest:DeregisterTimer(viewTimer)
    end

    -- =========================================================================
    -- Phase 3: Post-Test / Woods Activation & Final Graduation
    -- =========================================================================
    quest:EntitySetTargetingType(me, TARGETING_POST_TEST)
    quest:SetMasterGameState("HeroTakingGuildTest", false)
    quest:SetStateInt("TutorialState", 4)
    quest:SetStateBool("TestFinished", true)

    local gmMarker = quest:GetThingWithScriptName("M_GuildmasterMarker")
    if gmMarker then
        me:MoveToPosition_NonBlocking(gmMarker:GetPos(), 1.0, 0)
    end

    local willApprentice = quest:GetThingWithScriptName("WillApprentice")
    if not willApprentice or not willApprentice:IsAlive() then
        local willMarker = quest:GetThingWithScriptName("WillApprenticeMarker")
        if willMarker then
            local created = quest:CreateCreature("CREATURE_GUILD_EVIL_APPRENTICE_MALE", willMarker:GetPos(), "WillApprentice")
            if created then
                created:SetToKillOnLevelUnload(false)
            end
        end
    end

    if not quest:GetStateBool("BanditsDefeated") then
        quest:ActivateQuest("Q_GuildTrainingWoodsWill")
        quest:GiveQuestCardDirectly("OBJECT_QUEST_CARD_TRAINING_KILL_BANDITS", "Q_GuildTrainingWoodsWill", false)
        quest:SetQuestAsPersistent("Q_GuildTrainingWoodsWill", false)
        quest:SetQuestCardObjective("Q_GuildTrainingWoodsWill", "TEXT_QUEST_GUILD_TRAINING_OBJECTIVE_06_OPTION_01", "GuildWoods", "")
    end

    quest:SetQuestCardObjective("Q_GuildTraining", "TEXT_QUEST_GUILD_TRAINING_OBJECTIVE_06", "", "")
    quest:AddLogbookTutorialEntry("TEXT_QST_LOG_HERO_ATTRIBUTES")
    quest:SetPlayerUsingWillDummies(false)

    while true do
        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(chatTimer)
            return
        end

        if not quest:GetStateBool("BanditsDefeated") and not quest:IsQuestActive("Q_GuildTrainingWoodsWill") then
            quest:SetStateBool("BanditsDefeated", true)
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            me:ClearCommands()
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            local finalAnswer = quest:GiveHeroYesNoQuestion(
                "TEXT_QST_028_GUILDMASTER_WILL_END_QUESTION",
                "TEXT_OBJECT_HERO_ANSWER_YES",
                "TEXT_OBJECT_HERO_ANSWER_NO",
                ""
            )

            if finalAnswer < 0 then
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                quest:DeregisterTimer(chatTimer)
                return
            elseif finalAnswer == 1 then
                quest:FadeScreenOut(0.5, 0.5)
                quest:Pause(1.0)
                quest:PlayAVIMovie("Data\\Video\\2_guild_split_2_comp.xmv")
                quest:ConfiscateAllHeroWeapons()

                if quest:IsQuestActive("Q_GuildTrainingWoodsWill") then
                    quest:DeactivateQuestLater("Q_GuildTrainingWoodsWill", 0)
                end

                local activeQuestName = quest:GetActiveQuestName()
                quest:DeactivateQuestLater(activeQuestName, 0)

                quest:SetTimeOfDay(11.0)
                quest:ResetPlayerCreatureCombatMultiplier()
                quest:SetHeroAsTeenager(false)
                quest:ChangeHeroHealthBy(1000.0, true, false)

                local meleeApprentice = quest:GetThingWithScriptName("MeleeApprentice")
                if meleeApprentice then
                    quest:RemoveThing(meleeApprentice, false, true)
                end
                local meleeMarker = quest:GetThingWithScriptName("MeleeApprenticeMarker")
                if meleeMarker then
                    quest:CreateCreature("CREATURE_RIVAL_HERO_WHISPER_APPRENTICE", meleeMarker:GetPos(), "MeleeApprentice")
                end

                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                break
            else
                if quest:GetHealth(me) > 0 then
                    me:Speak(hero, "TEXT_QST_028_GUILDMASTER_WILL_END_QUESTION_NO", 0, false, true, false)
                end

                local marker = quest:GetThingWithScriptName("M_GuildmasterMarker")
                if marker then
                    me:MoveToPosition_NonBlocking(marker:GetPos(), 1.0, 0)
                end

                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            end
        end
    end

    me:ReleaseControl()
    quest:DeregisterTimer(chatTimer)
    quest:Log("TheRealGuildmaster (Will): Main() finished.")
end
