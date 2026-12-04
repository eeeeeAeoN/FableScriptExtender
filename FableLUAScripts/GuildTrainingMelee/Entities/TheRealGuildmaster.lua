-- TheRealGuildmaster.lua
-- Entity script for Guildmaster (Maze / Teacher) in GuildTrainingMelee
-- Functional parity port of NScript::CQ_GuildTrainingMeleeScript::CTheRealGuildmaster::Main (lines 1812-3767)

local GUI_MIN_HEALTH = 6.0 -- From main.def: GUI_MinHealth

local function PlayCutsceneSafe(quest, me, cutsceneName, actors, flags, args)
    me:ReleaseControl()
    quest:PlayCutscene(cutsceneName, actors, flags, args)
    while not me:AcquireControl(5) do
        if not quest:NewScriptFrame() then return false end
    end
    return true
end

function Main(quest, me)
    quest:Log("TheRealGuildmaster: Main() started.")

    while not me:AcquireControl(5) do
        if not quest:NewScriptFrame(me) then return end
    end
    quest:EntitySetAsKillable(me, false, true)

    -- Cache hero outside of loops (Rule 3)
    local hero = quest:GetHero()

    quest:EntitySetAlwaysBlockAttacksFromThing(me, hero, true)
    me:SetIsPushableByHero(false)

    local whisper = quest:GetThingWithScriptName("MeleeOpponent")
    quest:SetThingHasInformation(me, false)

    -- Wait until Main quest script has finished intro cutscene
    while not quest:GetStateBool("TalkedToWhisper") do
        if not quest:NewScriptFrame(me) then
            return
        end
    end

    -- Clear any stale talk or hit messages from prior phases
    me:MsgIsTalkedToBy("SCRIPT_NAME_HERO")
    me:IsTalkedToByHero()
    me:MsgIsHitByHero()

    -- Ambient chat timer
    local chatTimer = quest:RegisterTimer()
    quest:SetTimer(chatTimer, 0)
    local chatSentence = 0

    -- =========================================================================
    -- State 1: Standby, waiting for Hero approach, talk, or hit
    -- =========================================================================
    while quest:GetStateInt("TutorialState") == 1 do
        if quest:GetStateBool("TalkedToWhisper") then
            local heroNear = hero and quest:IsDistanceBetweenThingsUnder(hero, me, 8.0)
            if heroNear and (me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") or me:IsTalkedToByHero()) then
                quest:SetStateInt("TutorialState", 2)
            elseif (quest:GetStateBool("EarlyHitWhisper") and quest:GetStateBool("WhisperArrived")) or (heroNear and me:MsgIsHitByHero()) then
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                if quest:GetHealth(me) > 0 then
                    me:Speak(hero, "TEXT_QST_028_GUILDMASTER_MELEE_HIT_WHISPER", 0, false, true, false)
                end
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                quest:SetStateInt("TutorialState", 2)
            end

            -- Ambient greeting when Hero approaches within 5.5 units
            if heroNear and quest:IsDistanceBetweenThingsUnder(hero, me, 5.5) and quest:GetTimer(chatTimer) <= 0 and not me:IsPerformingScriptTask() then
                local convo = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(convo, hero)
                quest:SetTimer(chatTimer, 10)
                if chatSentence == 0 then
                    quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                    quest:AddLineToConversation(convo, "TEXT_QST_028_GUILDMASTER_MELEE_COMMENT_FIRST", me, hero, false)
                    chatSentence = 1
                elseif chatSentence == 1 then
                    quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                    quest:AddLineToConversation(convo, "TEXT_QST_028_GUILDMASTER_MELEE_COMMENT_SECOND", me, hero, false)
                end
            end
        else
            -- Cutscene still playing; flush stale messages
            me:MsgIsTalkedToBy("SCRIPT_NAME_HERO")
            me:MsgIsHitByHero()
        end

        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(chatTimer)
            return
        end
    end
    quest:DeregisterTimer(chatTimer)

    -- =========================================================================
    -- Start Melee Training
    -- =========================================================================
    quest:SetMasterGameState("HeroTakingGuildTest", true)
    quest:SetStateBool("WhisperStopWalking", true)
    quest:SetPlayerCreatureOnlyTarget(whisper)

    local meleeHelpTimer = quest:RegisterTimer()

    -- Main Repeatable Training Loop (lines 2595-3733)
    repeat
        quest:SetStateInt("TutorialState", 2)
        quest:SetStateBool("MeleeRepeatKnown", false)

        -- ---------------------------------------------------------------------
        -- State 2 Cutscene: CS_GUILD_MELEE_ATTACK (lines 2665-2720)
        -- ---------------------------------------------------------------------
        local actorsAttack = {
            HERO = hero,
            TEACHER = me,
            WHISPER = whisper
        }
        PlayCutsceneSafe(quest, me, "CS_GUILD_MELEE_ATTACK", actorsAttack)

        -- ---------------------------------------------------------------------
        -- State 3: Attack Practice (lines 2721-2804)
        -- ---------------------------------------------------------------------
        quest:SetStateInt("GenericTutorialCounter", 0)
        quest:DisplayQuestInfo(true)
        local guiCounter = quest:AddQuestInfoCounter("HUD_WHISPER_ICON", 7, 1.0)
        quest:SetStateInt("TutorialState", 3)
        quest:SetTimer(meleeHelpTimer, 15)

        while quest:GetStateInt("GenericTutorialCounter") < 7 do
            if quest:GetTimer(meleeHelpTimer) <= 0 then
                local convo = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(convo, hero)
                quest:AddLineToConversation(convo, "TEXT_QST_028_MAZE_HELP_ATTACK", me, hero, false)
                quest:SetTimer(meleeHelpTimer, 15)
            end

            quest:UpdateQuestInfoCounter(guiCounter, quest:GetStateInt("GenericTutorialCounter"), -1)

            if quest:GetHealth(hero) < GUI_MIN_HEALTH then
                local convo = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(convo, hero)
                quest:AddLineToConversation(convo, "TEXT_QST_028_MAZE_HEAL_HERO", me, hero, false)
                quest:ChangeHeroHealthBy(1000.0, true, false)
            end

            if not quest:NewScriptFrame() then
                return
            end
        end

        quest:ClearAllRumbles()
        quest:DisplayQuestInfo(false)
        quest:RemoveQuestInfoElement(guiCounter)

        -- ---------------------------------------------------------------------
        -- State 4 Cutscene: CS_GUILD_MELEE_BLOCK (lines 2866-2925)
        -- ---------------------------------------------------------------------
        local actorsBlock = {
            HERO = hero,
            TEACHER = me,
            WHISPER = whisper
        }
        PlayCutsceneSafe(quest, me, "CS_GUILD_MELEE_BLOCK", actorsBlock)

        -- Instructions and Logbook Entry (lines 2926-3001)
        quest:SetStateInt("GenericTutorialCounter", 0)
        if quest:IsXbox() then
            quest:DisplayGameInfo("TEXT_QST_028_MELEE_INSTRUCTIONS_BLOCK")
            while not quest:MsgIsGameInfoClickedPast() do
                if not quest:NewScriptFrame() then
                    return
                end
            end
            quest:AddLogbookTutorialEntry("TEXT_QST_LOG_COMBAT_BLOCKING")
        else
            quest:DisplayGameInfo("TEXT_QST_028_MELEE_INSTRUCTIONS_BLOCK_PC")
            while not quest:MsgIsGameInfoClickedPast() do
                if not quest:NewScriptFrame() then
                    return
                end
            end
            quest:AddLogbookTutorialEntryPC("TEXT_QST_LOG_COMBAT_BLOCKING")
        end

        -- ---------------------------------------------------------------------
        -- State 4: Block Practice (lines 3002-3056)
        -- ---------------------------------------------------------------------
        quest:SetStateInt("TutorialState", 4)
        guiCounter = quest:AddQuestInfoCounter("HUD_WHISPER_ICON", 5, 1.0)
        quest:DisplayQuestInfo(true)

        while quest:GetStateInt("GenericTutorialCounter") < 5 do
            quest:UpdateQuestInfoCounter(guiCounter, quest:GetStateInt("GenericTutorialCounter"), -1)

            if quest:GetHealth(hero) < GUI_MIN_HEALTH then
                local convo = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(convo, hero)
                quest:AddLineToConversation(convo, "TEXT_QST_028_MAZE_HEAL_HERO", me, hero, false)
                quest:ChangeHeroHealthBy(1000.0, true, false)
            end

            if not quest:NewScriptFrame() then
                return
            end
        end

        quest:ClearAllRumbles()

        -- ---------------------------------------------------------------------
        -- State 5: Spawn Thunder & Intro Cutscene (lines 3058-3220)
        -- ---------------------------------------------------------------------
        quest:SetStateInt("TutorialState", 5)
        local thunderMarker = quest:GetThingWithScriptName("SkillApprenticeMarker")
        local thunder = nil
        if thunderMarker then
            thunder = quest:CreateCreature("CREATURE_RIVAL_HERO_THUNDER", thunderMarker:GetPos(), "MeleeThunder")
            if thunder then
                quest:EntitySetAppearanceMorphSeed(thunder, 1)
            end
        end

        local actorsBattle = {
            HERO = hero,
            TEACHER = me,
            THUNDER = thunder,
            WHISPER = whisper
        }
        me:ReleaseControl()
        quest:StartCutscene(actorsBattle)
        quest:RunCutscene("CS_GUILD_MELEE_BATTLE", true, false)
        quest:FixMovieSequenceCamera(false)

        -- Fully heal Hero and Whisper before unpausing (matches retail C++ 0xd599a8-0xd599e3)
        quest:ChangeHeroHealthBy(1000.0, true, false)
        whisper = quest:GetThingWithScriptName("MeleeOpponent") or whisper
        if whisper then
            quest:ModifyThingHealth(whisper, 1000.0, false)
        end

        -- ---------------------------------------------------------------------
        -- State 6: Sparring Match (lines 3209-3343)
        -- ---------------------------------------------------------------------
        quest:SetStateInt("TutorialState", 6)
        quest:EndCutscene()
        while not me:AcquireControl(5) do
            if not quest:NewScriptFrame() then return end
        end

        quest:DisplayQuestInfo(false)
        quest:RemoveQuestInfoElement(guiCounter)
        quest:DisplayQuestInfo(true)
        whisper = quest:GetThingWithScriptName("MeleeOpponent") or whisper
        guiCounter = quest:AddQuestInfoBarHealth(whisper, { r = 255, g = 255, b = 255, a = 255 }, "HUD_WHISPER_ICON", 1.0)

        local heroInitialHealth = quest:GetHealth(hero)
        local whisperInitialHealth = quest:GetHealth(whisper)
        local heroStanding = true
        local whisperStanding = true

        while heroStanding and whisperStanding do
            if quest:GetHealth(hero) < GUI_MIN_HEALTH then
                heroStanding = false
                local convo = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(convo, hero)
                quest:AddLineToConversation(convo, "TEXT_QST_028_MAZE_FIGHT_OVER", me, hero, false)
            elseif quest:GetHealth(whisper) < GUI_MIN_HEALTH then
                whisperStanding = false
                local convo = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(convo, hero)
                quest:AddLineToConversation(convo, "TEXT_QST_028_MAZE_FIGHT_OVER", me, hero, false)
            end

            if not quest:NewScriptFrame() then
                return
            end
        end

        quest:ClearAllRumbles()

        if whisper then
            quest:EntitySetInFaction(whisper, "FACTION_HERO")
            whisper:SetFriendsWithEverythingFlag(true)
            quest:ClearThingBestEnemyTarget(whisper)
        end
        me:SetFriendsWithEverythingFlag(true)

        -- ---------------------------------------------------------------------
        -- State 7: Grading & Repeat Question (lines 3344-3733)
        -- ---------------------------------------------------------------------
        local whisperEndingHealth = quest:GetHealth(whisper)
        local heroEndingHealth = quest:GetHealth(hero)
        local score = (whisperInitialHealth - whisperEndingHealth) - (heroInitialHealth - heroEndingHealth)

        -- Evaluate score against GUI_MeleeGrades (18, 15, 10, 5, 0, -5, -11 from main.def)
        local gradeKey = "TEXT_QST_028_GUILDMASTER_MELEE_TEST_GRADE_F"
        if score >= 18 then
            gradeKey = "TEXT_QST_028_GUILDMASTER_MELEE_TEST_GRADE_APLUS"
        elseif score >= 15 then
            gradeKey = "TEXT_QST_028_GUILDMASTER_MELEE_TEST_GRADE_A"
        elseif score >= 10 then
            gradeKey = "TEXT_QST_028_GUILDMASTER_MELEE_TEST_GRADE_B"
        elseif score >= 5 then
            gradeKey = "TEXT_QST_028_GUILDMASTER_MELEE_TEST_GRADE_C"
        elseif score >= 0 then
            gradeKey = "TEXT_QST_028_GUILDMASTER_MELEE_TEST_GRADE_D"
        elseif score >= -5 then
            gradeKey = "TEXT_QST_028_GUILDMASTER_MELEE_TEST_GRADE_E"
        end

        quest:ResetPlayerCreatureOnlyTarget()
        quest:SetStateInt("TutorialState", 7)
        quest:DisplayQuestInfo(false)
        quest:RemoveQuestInfoElement(guiCounter)

        local actorsResult = {
            HERO = hero,
            TEACHER = me,
            THUNDER = thunder,
            WHISPER = whisper
        }
        local cutsceneArgs = {
            ["$GRADE"] = gradeKey
        }

        me:ReleaseControl()
        quest:StartCutscene(actorsResult, nil, true, cutsceneArgs)

        if whisperStanding then
            -- Hero was beaten / fell below health first (lost)
            quest:RunCutscene("CS_GUILD_MELEE_BATTLE_LOST", true, false, cutsceneArgs)
        else
            -- Whisper was beaten (won)
            quest:RunCutscene("CS_GUILD_MELEE_BATTLE_WON", true, false, cutsceneArgs)
        end

        quest:ChangeHeroHealthBy(1000.0, true, false)
        quest:ModifyThingHealth(whisper, 1000.0, false)
        quest:EntitySetInFaction(whisper, "FACTION_HERO")
        whisper:SetFriendsWithEverythingFlag(true)
        me:SetFriendsWithEverythingFlag(true)

        if thunder then
            quest:RemoveThing(thunder, false, true)
            thunder = nil
        end

        quest:Pause(2.0)

        -- Ask Hero if they want to Continue or Retake
        local answer = quest:GiveHeroYesNoQuestion(
            "TEXT_QST_028_GUILDMASTER_MELEE_REPEAT_QUESTION",
            "TEXT_OBJECT_HERO_ANSWER_CONTINUE",
            "TEXT_OBJECT_HERO_ANSWER_RETAKE",
            ""
        )

        if answer == 1 then
            -- Hero chose Continue (Yes)
            quest:RunCutscene("CS_GUILD_MELEE_CONTINUE", true, false, cutsceneArgs)
            quest:EndCutscene()
            while not me:AcquireControl(5) do
                if not quest:NewScriptFrame(me) then
                    quest:DeregisterTimer(meleeHelpTimer)
                    return
                end
            end
            quest:SetStateBool("MeleeRepeating", false)
            quest:SetStateBool("MeleeRepeatKnown", true)
        else
            -- Hero chose Retake (No)
            quest:RunCutscene("CS_GUILD_MELEE_REPEAT", false, false, cutsceneArgs)
            quest:EndCutscene()
            while not me:AcquireControl(5) do
                if not quest:NewScriptFrame(me) then
                    quest:DeregisterTimer(meleeHelpTimer)
                    return
                end
            end
            quest:SetStateBool("MeleeRepeating", true)
            quest:SetStateBool("MeleeRepeatKnown", true)

            -- Take Iron Longsword back if Hero has it
            if quest:IsObjectInThingsPossession("OBJECT_IRON_LONGSWORD", hero) then
                quest:TakeObjectFromHero("OBJECT_IRON_LONGSWORD")
            end
        end

        -- Wait for Whisper entity to reset
        while not quest:GetStateBool("MeleeOpponentReset") do
            if not quest:NewScriptFrame(me) then
                quest:DeregisterTimer(meleeHelpTimer)
                return
            end
        end

    until not quest:GetStateBool("MeleeRepeating")

    quest:DeregisterTimer(meleeHelpTimer)

    -- =========================================================================
    -- Quest Completion & Exit Cleanup
    -- =========================================================================
    quest:SetMasterGameState("HeroTakingGuildTest", false)

    -- Despawn Whisper cleanly without death callback/ragdoll
    if whisper and whisper:IsAlive() then
        quest:ModifyThingHealth(whisper, 1000.0, false)
        quest:EntitySetCombatType(whisper, "HERO_WHISPER_TUTORIAL_ATTACK_STYLE_DONT_ATTACK")
        quest:RemoveThing(whisper, false, true)
    end

    -- Move Guildmaster to M_GuildmasterMarker
    local exitMarker = quest:GetThingWithScriptName("M_GuildmasterMarker")
    if exitMarker then
        me:MoveToPosition_NonBlocking(exitMarker:GetPos(), 3.0, 0)
    end

    -- Spawn MeleeApprentice and CombatApprentice
    local meleeMarker = quest:GetThingWithScriptName("MeleeApprenticeMarker")
    if meleeMarker and meleeMarker:IsAlive() then
        quest:CreateCreature("CREATURE_RIVAL_HERO_WHISPER_TEEN_APPRENTICE", meleeMarker:GetPos(), "MeleeApprentice")
    end
    local combatMarker = quest:GetThingWithScriptName("CombatApprenticeMarker")
    if combatMarker and combatMarker:IsAlive() then
        quest:CreateCreature("CREATURE_GUILD_EVIL_APPRENTICE_MALE", combatMarker:GetPos(), "CombatApprentice")
    end

    -- Signal completion
    quest:SetStateBool("MeleeQuestFinished", true)

    -- Deactivate quest later
    quest:DeactivateQuestLater("Q_GuildTrainingMelee", 0)

    -- Update quest objective: GuildTraining -> TEXT_QUEST_GUILD_TRAINING_OBJECTIVE_04
    quest:SetQuestCardObjective("Q_GuildTraining", "TEXT_QUEST_GUILD_TRAINING_OBJECTIVE_04", "", "")

    -- Keep control until thread terminates
    while quest:NewScriptFrame(me) do
        -- Idle loop
    end
    quest:Log("TheRealGuildmaster: Main() finished.")
end
