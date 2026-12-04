-- TheRealGuildmaster.lua
-- Entity script for Guildmaster (Maze / Teacher) in GuildTrainingSkill
-- Functional parity port of NScript::CQ_GuildTrainingSkillScript::CTheRealGuildmaster

local GUI_SKILL_TIMER = 60.0 -- From main.def: GUI_SkillTimer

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
    quest:Log("TheRealGuildmaster: Init() started.")
    quest:SetStateBool("PlayerNotWarned", true)
    quest:Log("TheRealGuildmaster: Init() completed.")
end

function Main(quest, me)
    quest:Log("TheRealGuildmaster: Main() started.")

    while not me:AcquireControl(5) do
        if not quest:NewScriptFrame(me) then
            return
        end
    end
    quest:EntitySetAsKillable(me, false, true)

    -- Cache hero outside of loops (Rule 3)
    local hero = quest:GetHero()

    quest:EntitySetAlwaysBlockAttacksFromThing(me, hero, true)
    me:SetIsPushableByHero(false)
    quest:SetThingHasInformation(me, false)

    -- Move Guildmaster to teacher standing marker
    local standMarker = quest:GetThingWithScriptName("M_SkillTeacherStand")
    if standMarker then
        me:MoveToPosition_NonBlocking(standMarker:GetPos(), 3.0, 0)
    end

    quest:SetPlayerUsingRangedDummies(true)

    local chatTimer = quest:RegisterTimer()
    quest:SetTimer(chatTimer, 0)
    local chatSentence = 0

    -- =========================================================================
    -- State 1: Standby, waiting for Hero to talk
    -- =========================================================================
    while quest:GetStateInt("TutorialState") == 1 do
        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(chatTimer)
            return
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if quest:GetMasterGameState("HeroTakingGuildTest") then
                -- Hero is already in another test: cannot start archery now
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                me:ClearCommands()
                if quest:GetHealth(me) > 0 then
                    me:Speak(hero, "TEXT_QST_028_GUILDMASTER_SKILL_NOT_START", 0, false, true, false)
                end
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                if quest:IsActiveThreadTerminating() then
                    quest:DeregisterTimer(chatTimer)
                    return
                end
            else
                me:ClearCommands()
                quest:SetStateInt("TutorialState", 3)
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
            if chatSentence == 0 then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                quest:AddLineToConversation(convo, "TEXT_QST_028_GUILDMASTER_SKILL_COMMENT_FIRST", me, hero, false)
            elseif chatSentence == 1 then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                quest:AddLineToConversation(convo, "TEXT_QST_028_GUILDMASTER_SKILL_COMMENT_SECOND", me, hero, false)
            end
            chatSentence = 1 - chatSentence
        end
    end

    -- =========================================================================
    -- Start Skill Training
    -- =========================================================================
    quest:SetMasterGameState("SkillTrainingStarted", true)
    quest:SetMasterGameState("SkillRepeating", true)
    quest:SetMasterGameState("HeroTakingGuildTest", true)

    local isXbox = quest:IsXbox()
    local archeryRing = quest:GetThingWithScriptName("ArcheryRing")

    -- =========================================================================
    -- Main Repeatable Training Loop
    -- =========================================================================
    while quest:GetMasterGameState("SkillRepeating") do
        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(chatTimer)
            return
        end

        quest:SetStateInt("TutorialState", 3)
        quest:SetMasterGameState("SkillRepeatKnown", false)

        local actorsCommon = {
            HERO = hero,
            TEACHER = me
        }

        -- ---------------------------------------------------------------------
        -- State 2 Cutscene: CS_GUILD_SKILL_START + Instructions + Logbook
        -- (In C++, entities remain paused until instruction box is dismissed)
        -- ---------------------------------------------------------------------
        quest:SetStateInt("TutorialState", 2)
        me:ReleaseControl()
        quest:StartCutscene(actorsCommon, nil, true)
        quest:RunCutscene("CS_GUILD_SKILL_START", true, false)
        quest:FixMovieSequenceCamera(false)
        quest:SetMasterGameState("SkillTrainingStarted", true)

        if isXbox then
            quest:DisplayGameInfo("TEXT_QST_028_SKILL_INSTRUCTIONS_BOW")
            while not quest:MsgIsGameInfoClickedPast() do
                if not quest:NewScriptFrame(me) then
                    quest:EndCutscene()
                    quest:DeregisterTimer(chatTimer)
                    return
                end
            end
            quest:AddLogbookTutorialEntry("TEXT_QST_LOG_COMBAT_RANGED")
        else
            quest:DisplayGameInfo("TEXT_QST_028_SKILL_INSTRUCTIONS_BOW_PC")
            while not quest:MsgIsGameInfoClickedPast() do
                if not quest:NewScriptFrame(me) then
                    quest:EndCutscene()
                    quest:DeregisterTimer(chatTimer)
                    return
                end
            end
            quest:AddLogbookTutorialEntryPC("TEXT_QST_LOG_COMBAT_RANGED")
        end

        quest:EndCutscene()
        while not me:AcquireControl(5) do
            if not quest:NewScriptFrame(me) then
                quest:DeregisterTimer(chatTimer)
                return
            end
        end

        -- ---------------------------------------------------------------------
        -- Target Dummy Practice: 3 Hits
        -- ---------------------------------------------------------------------
        local guiCounter = quest:AddQuestInfoCounter("HUD_QUEST_ICON_TARGET_DUMMY", 3, 1.0)
        local skillHelpTimer = quest:RegisterTimer()
        quest:SetTimer(skillHelpTimer, 15)
        quest:SetMasterGameState("SkillScore", 0)

        quest:EntitySetTargetable(me, false)

        local tickUnsheathe = 0
        local tickLock = 0
        local tickFire = 0

        if isXbox then
            tickUnsheathe = quest:AddQuestInfoTick("HUD_BLACK_BUTTON", false, 1.0)
            tickLock = quest:AddQuestInfoTick("HUD_CONTROLLER_TRIGGER_LEFT", false, 1.0)
            tickFire = quest:AddQuestInfoTick("HUD_CONTROLLER_X", false, 1.0)
        else
            tickUnsheathe = quest:AddQuestInfoTick("GAME_ACTION_UNSHEATHE_RANGED_WEAPON", false, 1.0)
            tickLock = quest:AddQuestInfoTick("GAME_ACTION_LOCK_TARGET", false, 1.0)
            tickFire = quest:AddQuestInfoTick("GAME_ACTION_FIRE_RANGED_WEAPON", false, 1.0)
        end

        quest:DisplayQuestInfo(true)
        quest:SetTimer(skillHelpTimer, 5)

        local activeConvo = 0
        local turnOffInterface = false
        local previousScore = 0

        while quest:GetMasterGameState("SkillScore") < 3 do
            if not quest:NewScriptFrame(me) then
                quest:DeregisterTimer(skillHelpTimer)
                quest:DeregisterTimer(chatTimer)
                return
            end

            local carryingBow = quest:IsPlayerCarryingItemOfType("OBJECT_YEW_LONGBOW")
            local holdingLock = quest:IsPlayerHoldingLockTargetButton()
            local holdingFire = quest:IsPlayerHoldingFireRangedWeaponButton()

            if carryingBow and holdingLock and holdingFire then
                if not turnOffInterface then
                    turnOffInterface = true
                    quest:RemoveQuestInfoElement(tickUnsheathe)
                    quest:RemoveQuestInfoElement(tickLock)
                    quest:RemoveQuestInfoElement(tickFire)
                end
            elseif not turnOffInterface then
                quest:UpdateQuestInfoTick(tickUnsheathe, carryingBow)
                quest:UpdateQuestInfoTick(tickLock, holdingLock)
                quest:UpdateQuestInfoTick(tickFire, holdingFire)
            end

            -- Help instructions when timer expires
            if quest:GetTimer(skillHelpTimer) <= 0 then
                local inRing = archeryRing and quest:IsDistanceBetweenThingsUnder(hero, archeryRing, 6.0)
                if inRing and not quest:IsConversationActive(activeConvo) then
                    if not carryingBow then
                        activeConvo = quest:AddNewConversation(me, false, false)
                        quest:AddPersonToConversation(activeConvo, hero)
                        if isXbox then
                            quest:AddLineToConversation(activeConvo, "TEXT_QST_028_GUILDMASTER_BOW1_INSTRUCTIONS_10", me, hero, false)
                        else
                            quest:AddLineToConversation(activeConvo, "TEXT_QST_028_GUILDMASTER_BOW1_INSTRUCTIONS_PC_10", me, hero, false)
                        end
                        quest:SetTimer(skillHelpTimer, 10)
                    elseif not holdingLock then
                        activeConvo = quest:AddNewConversation(me, false, false)
                        quest:AddPersonToConversation(activeConvo, hero)
                        if isXbox then
                            quest:AddLineToConversation(activeConvo, "TEXT_QST_028_GUILDMASTER_BOW1_INSTRUCTIONS_20", me, hero, false)
                        else
                            quest:AddLineToConversation(activeConvo, "TEXT_QST_028_GUILDMASTER_BOW1_INSTRUCTIONS_PC_20", me, hero, false)
                        end
                        quest:SetTimer(skillHelpTimer, 10)
                    elseif not holdingFire then
                        activeConvo = quest:AddNewConversation(me, false, false)
                        quest:AddPersonToConversation(activeConvo, hero)
                        if isXbox then
                            quest:AddLineToConversation(activeConvo, "TEXT_QST_028_GUILDMASTER_BOW1_INSTRUCTIONS_30", me, hero, false)
                        else
                            quest:AddLineToConversation(activeConvo, "TEXT_QST_028_GUILDMASTER_BOW1_INSTRUCTIONS_PC_30", me, hero, false)
                        end
                        quest:SetTimer(skillHelpTimer, 10)
                    end
                end
            end

            -- Track dummy hit score & soft hit detection
            local currentScore = quest:GetMasterGameState("SkillScore")
            if previousScore >= currentScore then
                if previousScore > currentScore then
                    -- Dummy deducted score due to weak shot (PowerMultiplier <= 0.5)
                    currentScore = currentScore + 1
                    quest:SetMasterGameState("SkillScore", currentScore)
                    if not quest:IsConversationActive(activeConvo) then
                        activeConvo = quest:AddNewConversation(me, false, false)
                        quest:AddPersonToConversation(activeConvo, hero)
                        quest:AddLineToConversation(activeConvo, "TEXT_QST_028_GUILDMASTER_SKILL_SOFT_HIT", me, hero, false)
                    end
                end
            else
                previousScore = currentScore
            end

            quest:UpdateQuestInfoCounter(guiCounter, currentScore, -1)

            -- Warn if hero leaves archery ring
            if quest:GetStateBool("PlayerNotWarned") and archeryRing then
                if quest:IsDistanceBetweenThingsOver(hero, archeryRing, 6.0) and not quest:IsConversationActive(activeConvo) then
                    quest:SetStateBool("PlayerNotWarned", false)
                    activeConvo = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(activeConvo, hero)
                    quest:AddLineToConversation(activeConvo, "TEXT_QST_028_MAZE_RING_OUT", me, hero, false)
                end
            end
        end

        if not turnOffInterface then
            quest:RemoveQuestInfoElement(tickUnsheathe)
            quest:RemoveQuestInfoElement(tickLock)
            quest:RemoveQuestInfoElement(tickFire)
        end

        -- ---------------------------------------------------------------------
        -- Cutscene: Moving Dummies & CS_GUILD_SKILL_MOVE + Snipe Instructions
        -- ---------------------------------------------------------------------
        me:ReleaseControl()
        quest:StartCutscene(actorsCommon, nil, true)
        quest:RunCutscene("CS_GUILD_SKILL_MOVE", true, false)
        quest:FixMovieSequenceCamera(false)
        quest:SetStateInt("TutorialState", 4)
        quest:SetMasterGameState("MovingDummiesNeeded", true)
        quest:CameraDefault()
        quest:RemoveQuestInfoElement(guiCounter)

        if isXbox then
            quest:DisplayGameInfo("TEXT_QST_028_SKILL_INSTRUCTIONS_BOW_SNIPE")
            while not quest:MsgIsGameInfoClickedPast() do
                if not quest:NewScriptFrame(me) then
                    quest:EndCutscene()
                    quest:DeregisterTimer(skillHelpTimer)
                    quest:DeregisterTimer(chatTimer)
                    return
                end
            end
            quest:AddLogbookTutorialEntry("TEXT_QST_LOG_COMBAT_RANGED_FIRSTPERSON")
        else
            quest:DisplayGameInfo("TEXT_QST_028_SKILL_INSTRUCTIONS_BOW_SNIPE_PC")
            while not quest:MsgIsGameInfoClickedPast() do
                if not quest:NewScriptFrame(me) then
                    quest:EndCutscene()
                    quest:DeregisterTimer(skillHelpTimer)
                    quest:DeregisterTimer(chatTimer)
                    return
                end
            end
            quest:AddLogbookTutorialEntryPC("TEXT_QST_LOG_COMBAT_RANGED_FIRSTPERSON")
        end

        quest:EndCutscene()
        while not me:AcquireControl(5) do
            if not quest:NewScriptFrame(me) then
                quest:DeregisterTimer(skillHelpTimer)
                quest:DeregisterTimer(chatTimer)
                return
            end
        end

        -- Snipe ticks
        if isXbox then
            tickUnsheathe = quest:AddQuestInfoTick("HUD_BLACK_BUTTON", false, 1.0)
            tickLock = quest:AddQuestInfoTick("HUD_CONTROLLER_THUMBSTICK_LEFT_CLICK", false, 1.0)
            tickFire = quest:AddQuestInfoTick("HUD_CONTROLLER_X", false, 1.0)
        else
            tickUnsheathe = quest:AddQuestInfoTick("GAME_ACTION_UNSHEATHE_RANGED_WEAPON", false, 1.0)
            tickLock = quest:AddQuestInfoTick("GAME_ACTION_TOGGLE_FIRST_PERSON_VIEW", false, 1.0)
            tickFire = quest:AddQuestInfoTick("GAME_ACTION_FIRE_RANGED_WEAPON", false, 1.0)
        end

        turnOffInterface = false
        quest:DisplayQuestInfo(true)

        -- ---------------------------------------------------------------------
        -- Wait for Hero to Fire Snipe Shot
        -- ---------------------------------------------------------------------
        local weaponFired = false
        repeat
            if not quest:NewScriptFrame(me) then
                quest:DeregisterTimer(skillHelpTimer)
                quest:DeregisterTimer(chatTimer)
                return
            end

            if quest:GetTimer(skillHelpTimer) <= 0 then
                local carryingBow = quest:IsPlayerCarryingItemOfType("OBJECT_YEW_LONGBOW")
                local inRing = archeryRing and quest:IsDistanceBetweenThingsUnder(hero, archeryRing, 6.0)

                if not carryingBow and inRing then
                    activeConvo = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(activeConvo, hero)
                    quest:AddLineToConversation(activeConvo, "TEXT_QST_028_MAZE_BOW_UNSHEATH", me, hero, false)

                    if isXbox then
                        quest:DisplayGameInfo("TEXT_QST_028_ONSCREENHELP_BOWWIELD_HELP")
                    else
                        quest:DisplayGameInfo("TEXT_QST_028_ONSCREENHELP_BOWWIELD_HELP_PC")
                    end

                    while not quest:MsgIsGameInfoClickedPast() do
                        if not quest:NewScriptFrame(me) then
                            quest:DeregisterTimer(skillHelpTimer)
                            quest:DeregisterTimer(chatTimer)
                            return
                        end
                    end

                    quest:SetTimer(skillHelpTimer, 15)
                end
            end

            if quest:MsgOnHeroFiredRangedWeapon() then
                weaponFired = true
            end

            local carryingBow = quest:IsPlayerCarryingItemOfType("OBJECT_YEW_LONGBOW")
            local inProjectileMode = quest:IsHeroInProjectileWeaponMode()
            local holdingFire = quest:IsPlayerHoldingFireRangedWeaponButton()

            if carryingBow and inProjectileMode and holdingFire then
                if not turnOffInterface then
                    turnOffInterface = true
                    quest:RemoveQuestInfoElement(tickUnsheathe)
                    quest:RemoveQuestInfoElement(tickLock)
                    quest:RemoveQuestInfoElement(tickFire)
                end
            elseif not turnOffInterface then
                quest:UpdateQuestInfoTick(tickUnsheathe, carryingBow)
                quest:UpdateQuestInfoTick(tickLock, inProjectileMode)
                quest:UpdateQuestInfoTick(tickFire, holdingFire)
            end
        until weaponFired

        if not turnOffInterface then
            quest:RemoveQuestInfoElement(tickUnsheathe)
            quest:RemoveQuestInfoElement(tickLock)
            quest:RemoveQuestInfoElement(tickFire)
        end

        -- ---------------------------------------------------------------------
        -- Timed Archery Test
        -- ---------------------------------------------------------------------
        local skillTimer = quest:RegisterTimer()
        quest:SetTimer(skillTimer, GUI_SKILL_TIMER)
        quest:SetMasterGameState("SkillScore", 0)
        local disqualified = false

        local counterHighScore = quest:AddQuestInfoCounter("HUD_ICON_MULTI_ARROW", 0, 1.0)
        local counterScore = quest:AddQuestInfoCounter("HUD_ICON_ARROW", 0, 1.0)
        local timerElement = quest:AddQuestInfoTimer(skillTimer, "HUD_CLOCK_ICON", 1.0)

        quest:DisplayQuestInfo(true)
        quest:UpdateQuestInfoCounter(counterHighScore, quest:GetMasterGameState("HighestSkillScore"), -1)
        quest:SetMasterGameState("SkillTestOccuring", true)
        quest:SetTimer(skillHelpTimer, 15)

        while quest:GetTimer(skillTimer) > 0 and not disqualified do
            if not quest:NewScriptFrame(me) then
                quest:DeregisterTimer(skillTimer)
                quest:DeregisterTimer(skillHelpTimer)
                quest:DeregisterTimer(chatTimer)
                return
            end

            if quest:GetMasterGameState("GuildWarningOccuring") then
                disqualified = true
            end

            local currentScore = quest:GetMasterGameState("SkillScore")
            quest:UpdateQuestInfoCounter(counterScore, currentScore, -1)

            if currentScore > quest:GetMasterGameState("HighestSkillScore") then
                quest:SetMasterGameState("HighestSkillScore", currentScore)
                quest:UpdateQuestInfoCounter(counterHighScore, currentScore, -1)
            end

            -- Remind Hero to unsheathe bow if disarmed during timed test
            if quest:GetTimer(skillHelpTimer) <= 0 then
                if not quest:IsPlayerCarryingItemOfType("OBJECT_YEW_LONGBOW") then
                    activeConvo = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(activeConvo, hero)
                    quest:AddLineToConversation(activeConvo, "TEXT_QST_028_MAZE_BOW_UNSHEATH", me, hero, false)

                    if isXbox then
                        quest:DisplayGameInfo("TEXT_QST_028_ONSCREENHELP_BOWWIELD_HELP")
                    else
                        quest:DisplayGameInfo("TEXT_QST_028_ONSCREENHELP_BOWWIELD_HELP_PC")
                    end

                    while not quest:MsgIsGameInfoClickedPast() do
                        if not quest:NewScriptFrame(me) then
                            quest:DeregisterTimer(skillTimer)
                            quest:DeregisterTimer(skillHelpTimer)
                            quest:DeregisterTimer(chatTimer)
                            return
                        end
                    end

                    quest:SetTimer(skillHelpTimer, 15)
                end
            end

            -- Warn Hero if stepping out of archery ring
            if quest:GetStateBool("PlayerNotWarned") and archeryRing then
                if quest:IsDistanceBetweenThingsOver(hero, archeryRing, 6.0) then
                    quest:SetStateBool("PlayerNotWarned", false)
                    activeConvo = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(activeConvo, hero)
                    quest:AddLineToConversation(activeConvo, "TEXT_QST_028_MAZE_RING_OUT", me, hero, false)
                end
            end
        end

        quest:SetMasterGameState("HeroTakingGuildTest", false)
        quest:SetMasterGameState("SkillTestOccuring", false)

        while not quest:IsHeroControlledByPlayer() do
            if not quest:NewScriptFrame(me) then
                quest:DeregisterTimer(skillTimer)
                quest:DeregisterTimer(skillHelpTimer)
                quest:DeregisterTimer(chatTimer)
                return
            end
        end

        quest:DisplayQuestInfo(false)
        quest:RemoveQuestInfoElement(counterHighScore)
        quest:RemoveQuestInfoElement(counterScore)
        quest:RemoveQuestInfoElement(timerElement)
        quest:EntitySetTargetable(me, true)

        -- ---------------------------------------------------------------------
        -- Cutscene Result & Repeat/Continue Question (single outer movie seq)
        -- ---------------------------------------------------------------------
        me:ReleaseControl()
        quest:StartCutscene(actorsCommon, nil, true)

        if disqualified then
            quest:RunCutscene("CS_GUILD_SKILL_DISQUALIFIED", true, false)
        else
            -- GUI_SkillGrades from main.def: 150, 120, 80, 50, 25, 10, 0
            local finalScore = quest:GetMasterGameState("SkillScore")
            local gradeTextKey = "TEXT_QST_028_GUILDMASTER_SKILL_GRADE_F"

            if finalScore >= 150 then
                gradeTextKey = "TEXT_QST_028_GUILDMASTER_SKILL_GRADE_APLUS"
            elseif finalScore >= 120 then
                gradeTextKey = "TEXT_QST_028_GUILDMASTER_SKILL_GRADE_A"
            elseif finalScore >= 80 then
                gradeTextKey = "TEXT_QST_028_GUILDMASTER_SKILL_GRADE_B"
            elseif finalScore >= 50 then
                gradeTextKey = "TEXT_QST_028_GUILDMASTER_SKILL_GRADE_C"
            elseif finalScore >= 25 then
                gradeTextKey = "TEXT_QST_028_GUILDMASTER_SKILL_GRADE_D"
            elseif finalScore >= 10 then
                gradeTextKey = "TEXT_QST_028_GUILDMASTER_SKILL_GRADE_E"
            end

            quest:RunCutscene("CS_GUILD_SKILL_WON_START", false, false, { ["$GRADE"] = gradeTextKey })
        end

        quest:SetStateInt("TutorialState", 0)
        quest:Pause(2.0)

        local answer = quest:GiveHeroYesNoQuestion(
            "TEXT_QST_028_GUILDMASTER_SKILL_REPEAT_QUESTION",
            "TEXT_OBJECT_HERO_ANSWER_CONTINUE",
            "TEXT_OBJECT_HERO_ANSWER_RETAKE",
            ""
        )

        if answer < 0 then
            quest:EndCutscene()
            quest:DeregisterTimer(skillTimer)
            quest:DeregisterTimer(skillHelpTimer)
            quest:DeregisterTimer(chatTimer)
            return
        elseif answer == 1 then
            quest:RunCutscene("CS_GUILD_SKILL_CONTINUE", true, false)
            quest:SetMasterGameState("SkillRepeating", false)
            quest:EndCutscene()
        else
            quest:RunCutscene("CS_GUILD_MELEE_REPEAT", false, false)
            quest:SetMasterGameState("MovingDummiesNeeded", false)
            quest:SetMasterGameState("SkillRepeating", true)
            quest:SetMasterGameState("SkillRepeatKnown", true)

            if quest:IsObjectInThingsPossession("OBJECT_YEW_LONGBOW", hero) then
                quest:TakeObjectFromHero("OBJECT_YEW_LONGBOW")
            end

            while not quest:GetMasterGameState("SkillDummyReset") do
                if not quest:NewScriptFrame(me) then
                    quest:EndCutscene()
                    quest:DeregisterTimer(skillTimer)
                    quest:DeregisterTimer(skillHelpTimer)
                    quest:DeregisterTimer(chatTimer)
                    return
                end
            end
            quest:EndCutscene()
        end

        quest:DeregisterTimer(skillTimer)
        quest:DeregisterTimer(skillHelpTimer)

        while not me:AcquireControl(5) do
            if not quest:NewScriptFrame(me) then
                quest:DeregisterTimer(chatTimer)
                return
            end
        end
    end

    -- =========================================================================
    -- Quest Completion & Exit Cleanup
    -- =========================================================================
    local exitMarker = quest:GetThingWithScriptName("M_GuildmasterMarker")
    if exitMarker then
        me:MoveToPosition_NonBlocking(exitMarker:GetPos(), 3.0, 0)
    end

    local apprenticeMarker = quest:GetThingWithScriptName("SkillApprenticeMarker")
    if apprenticeMarker then
        local skillApprentice = quest:CreateCreature("CREATURE_GUILD_EVIL_APPRENTICE_MALE", apprenticeMarker:GetPos(), "SkillApprentice")
        if skillApprentice then
            skillApprentice:SetToKillOnLevelUnload(false)
        end
    end

    local birdMarker = quest:GetThingWithScriptName("BirdKillerMarker")
    if birdMarker then
        quest:CreateCreature("CREATURE_GUILD_EVIL_APPRENTICE_MALE", birdMarker:GetPos(), "BirdKiller")
    end

    quest:SetQuestCardObjective("Q_GuildTraining", "TEXT_QUEST_GUILD_TRAINING_OBJECTIVE_05", "", "")

    local activeQuestName = quest:GetActiveQuestName()
    quest:DeactivateQuestLater(activeQuestName, 0)

    quest:SetPlayerUsingRangedDummies(false)
    quest:DeregisterTimer(chatTimer)

    quest:Log("TheRealGuildmaster: Main() finished.")
end
