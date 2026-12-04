-- TheRealGuildmaster.lua
-- Entity script for TheRealGuildmaster during GuildTrainingPreMelee
-- Functional parity port of NScript::CQ_GuildTrainingPreMeleeScript::CTheRealGuildmaster (DECOMPILED-CODE/Q_GuildTrainingPreMelee.c)

function Init(quest, me)
    quest:Log("TheRealGuildmaster: Init() started.")

    -- Entity state initialization (Rule 6)
    quest:SetStateBool("HeroSpokenToGM", false)

    quest:Log("TheRealGuildmaster: Init() completed.")
end

function RunPhase6(quest, me, hero, guardPos)
    quest:Log("TheRealGuildmaster: RunPhase6() started.")

    quest:EntitySetAsKillable(me, false, true)
    me:SetIsPushableByHero(false)
    quest:SetThingHasInformation(me, false, false, false)

    while not me:AcquireControl(4) do
        if not quest:NewScriptFrame(me) then return end
    end

    local turned = false
    local stillChild = true
    local woodsEndPlayed = quest:GetStateBool("TheRealGuildmaster_WoodsEndPlayed") or false
    local chatAlt = 1
    local postTimer = quest:RegisterTimer()
    quest:SetTimer(postTimer, 10)

    local phase6Tick = 0
    while stillChild do
        phase6Tick = phase6Tick + 1
        if phase6Tick % 30 == 1 then
            quest:Log("TheRealGuildmaster: Phase 6 loop tick " .. phase6Tick .. " | HeroGuildComplex=" .. tostring(quest:IsLevelLoaded("HeroGuildComplex")) .. " GuildWoods=" .. tostring(quest:IsLevelLoaded("GuildWoods")))
        end

        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(postTimer)
            me:ReleaseControl()
            return
        end

        local scorpionsDestroyed = quest:GetMasterGameState("ScorpionsDestroyedCutscenePlayed") or quest:GetMasterGameState("ScorpionsDestroyed") or quest:GetStateBool("ScorpionsDestroyedCutscenePlayed")

        -- First check: cutscene played in Woods Melee (Movie sequence with Yes/No question inside)
        if scorpionsDestroyed and not woodsEndPlayed then
            woodsEndPlayed = true
            quest:SetStateBool("TheRealGuildmaster_WoodsEndPlayed", true)
            quest:MiniMapRemoveMarker(me)
            quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_CORE")

            me:ReleaseControl()
            quest:StartCutscene({ HERO = hero, GUARD = me })
            quest:RunCutscene("CS_GUILD_MELEE_WOODSWON", true, false)

            -- Question appears inside movie mode with camera holding
            local ans = quest:GiveHeroYesNoQuestion("TEXT_QST_028_GUILDMASTER_PREMELEE_END_QUESTION", "TEXT_OBJECT_HERO_ANSWER_YES", "TEXT_OBJECT_HERO_ANSWER_NO", "")

            if ans == 1 then
                quest:FadeScreenOut(0.5, 0.5)
                quest:Pause(1.0)
                quest:PlayAVIMovie("Data\\Video\\2_guild_split_1_comp.xmv")
                quest:EndCutscene()
                stillChild = false
                break
            else
                quest:EndCutscene()
                while not me:AcquireControl(4) do
                    if not quest:NewScriptFrame(me) then
                        return
                    end
                end
                me:SpeakAndWait("TEXT_QST_028_GUILDMASTER_PREMELEE_END_NO")
                me:MoveToPosition(guardPos, 1.0, 0)
                turned = false
            end
        end

        -- Second check: Woods Melee active while ScorpionsDestroyedCutscenePlayed
        if scorpionsDestroyed and quest:IsQuestActive("Q_GuildTrainingWoodsMelee") then
            while quest:IsQuestActive("Q_GuildTrainingWoodsMelee") do
                if not quest:NewScriptFrame(me) then
                    quest:DeregisterTimer(postTimer)
                    me:ReleaseControl()
                    return
                end
            end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            if quest:GetHealth(me) > 0.0 and hero then
                me:Speak(hero, "TEXT_QST_028_GUILDMASTER_PREMELEE_END", 0, false, true, false)
            end
            local ans = quest:GiveHeroYesNoQuestion("TEXT_QST_028_GUILDMASTER_PREMELEE_END_QUESTION", "TEXT_OBJECT_HERO_ANSWER_YES", "TEXT_OBJECT_HERO_ANSWER_NO", "")
            if ans == 1 then
                quest:FadeScreenOut(0.5, 0.5)
                quest:Pause(1.0)
                quest:PlayAVIMovie("Data\\Video\\2_guild_split_1_comp.xmv")
                stillChild = false
            else
                if quest:GetHealth(me) > 0.0 and hero then
                    me:Speak(hero, "TEXT_QST_028_GUILDMASTER_PREMELEE_END_NO", 0, false, true, false)
                end
                if guardPos then
                    me:MoveToPosition_NonBlocking(guardPos, 1.0, 0)
                end
                turned = false
            end
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end

        -- Third check: Hero interacts with Guildmaster
        if stillChild and (me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") or me:IsTalkedToByHero()) then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            me:ClearCommands()

            if scorpionsDestroyed then
                if quest:GetHealth(me) > 0.0 and hero then
                    me:Speak(hero, "TEXT_QST_028_GUILDMASTER_PREMELEE_END", 0, false, true, false)
                end

                local ans = quest:GiveHeroYesNoQuestion("TEXT_QST_028_GUILDMASTER_PREMELEE_END_QUESTION", "TEXT_OBJECT_HERO_ANSWER_YES", "TEXT_OBJECT_HERO_ANSWER_NO", "")
                if ans == 1 then
                    quest:FadeScreenOut(0.5, 0.5)
                    quest:Pause(1.0)
                    quest:PlayAVIMovie("Data\\Video\\2_guild_split_1_comp.xmv")
                    stillChild = false
                else
                    if quest:GetHealth(me) > 0.0 and hero then
                        me:Speak(hero, "TEXT_QST_028_GUILDMASTER_PREMELEE_END_NO", 0, false, true, false)
                    end
                    if guardPos then
                        me:MoveToPosition_NonBlocking(guardPos, 1.0, 0)
                    end
                    turned = false
                end
            else
                -- Beetles are not dead yet!
                if quest:GetHealth(me) > 0.0 and hero then
                    me:Speak(hero, "TEXT_QST_028_GUILDMASTER_PRE_MELEE_BEETLES_NOT_DEAD", 0, false, true, false)
                end
                if guardPos then
                    me:MoveToPosition_NonBlocking(guardPos, 1.0, 0)
                end
                turned = false
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end

        -- Ambient chatter while waiting near woods gate
        if stillChild and quest:IsLevelLoaded("HeroGuildComplex") then
            if hero and hero:IsAlive() and quest:IsDistanceBetweenThingsUnder(hero, me, 5.5) and quest:GetTimer(postTimer) <= 0 and not me:IsPerformingScriptTask() then
                local conv = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(conv, hero)
                quest:SetTimer(postTimer, 10)

                if not scorpionsDestroyed then
                    if chatAlt == 1 then
                        quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                        quest:AddLineToConversation(conv, "TEXT_QST_028_GUILDMASTER_PREMELEE_END_NO_BEETLES_COMMENT_FIRST", me, hero)
                        chatAlt = 2
                    else
                        quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                        quest:AddLineToConversation(conv, "TEXT_QST_028_GUILDMASTER_PREMELEE_END_NO_BEETLES_COMMENT_SECOND", me, hero)
                        chatAlt = 1
                    end
                else
                    quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                    quest:AddLineToConversation(conv, "TEXT_QST_028_GUILDMASTER_PREMELEE_END_BEETLES_COMMENT_FIRST", me, hero)
                end
            end
        end

        -- Turn towards hero when idle
        if not turned and not me:IsPerformingScriptTask() then
            if hero then
                turned = true
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
            end
        end
    end

    -- Lines 3302-3314: Advance childhood to next stage
    quest:DeregisterTimer(postTimer)
    quest:SetStateBool("HeroSleeps", true)
    quest:FadeScreenOut(0.5, 0.5)
    quest:SetTimeOfDay(11.0)
    quest:ChangeHeroHealthBy(1000.0, true, false)
    quest:ResetPlayerCreatureCombatMultiplier()

    me:ReleaseControl()
    quest:Log("TheRealGuildmaster: Phase 6 completed.")
end

function Main(quest, me)
    quest:Log("TheRealGuildmaster: Main() started.")

    -- Cache Hero outside loops (Rule 3)
    local hero = quest:GetHero()

    -- Check if we are returning from WoodsMelee or already reached Phase 6
    local scorpionsDestroyed = quest:GetMasterGameState("ScorpionsDestroyedCutscenePlayed") or quest:GetMasterGameState("ScorpionsDestroyed") or quest:GetStateBool("ScorpionsDestroyedCutscenePlayed")
    local savedPhase = quest:GetStateInt("TheRealGuildmaster_Phase") or 0

    if savedPhase >= 6 or scorpionsDestroyed or quest:IsQuestActive("Q_GuildTrainingWoodsMelee") then
        quest:Log("TheRealGuildmaster: Skipping pre-melee training, jumping directly to Phase 6 at woods gate.")
        local oldWhispers = quest:GetAllThingsWithScriptName("PreMeleeWhisper")
        if oldWhispers then
            for _, w in ipairs(oldWhispers) do
                if w and not w:IsNull() and w:IsAlive() then
                    quest:RemoveThing(w, false, true)
                end
            end
        end
        quest:EntitySetAsKillable(me, false, true)
        me:SetIsPushableByHero(false)
        quest:SetThingHasInformation(me, false, false, false)

        local guardMarker = quest:GetThingWithScriptName("MK_GTM_WD_GUARD")
        local guardPos = { x = 0.0, y = 0.0, z = 0.0 }
        if guardMarker then
            guardPos = guardMarker:GetPos()
            quest:EntityTeleportToThing(me, guardMarker, false)
        end

        while not me:AcquireControl(4) do
            if not quest:NewScriptFrame(me) then return end
        end

        RunPhase6(quest, me, hero, guardPos)
        return
    end

    -- Wait until intro cutscenes have finished (lines 973-978 of Q_GuildTrainingPreMelee.c)
    while not quest:GetStateBool("GuildmasterTeleport") do
        if not quest:NewScriptFrame(me) then
            return
        end
    end

    -- Initial setup (lines 1023-1057)
    quest:EntitySetAsKillable(me, false, true)
    me:SetIsPushableByHero(false)
    quest:SetThingHasInformation(me, false, false, false)

    local standMarker = quest:GetThingWithScriptName("M_MeleeTeacherStand")
    if standMarker then
        quest:EntityTeleportToThing(me, standMarker, false)
    end

    -- Acquire script control (Rule 4)
    while not me:AcquireControl() do
        if not quest:NewScriptFrame(me) then
            return
        end
    end

    -- =========================================================================
    -- Phase 1: Wait for Hero to talk to Guildmaster, or play ambient lines
    -- (Lines 1058-1210)
    -- =========================================================================
    local chatTimer = quest:RegisterTimer()
    quest:SetTimer(chatTimer, 0)
    local commentIndex = 0
    local stillWaitingForHero = true

    while stillWaitingForHero do
        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(chatTimer)
            me:ReleaseControl()
            return
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            stillWaitingForHero = false
        elseif hero and quest:IsDistanceBetweenThingsUnder(hero, me, 5.5) and quest:GetTimer(chatTimer) <= 0 and not me:IsPerformingScriptTask() then
            local conv = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(conv, hero)
            quest:SetTimer(chatTimer, 5)

            if commentIndex == 0 then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                quest:AddLineToConversation(conv, "TEXT_QST_028_GUILDMASTER_PREMELEE_COMMENT_FIRST", me, hero)
                me:PlayAnimation_NonBlocking("ST_WAVE_SPECIAL_02", false, false, false)
                commentIndex = 1
            elseif commentIndex == 1 then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                quest:AddLineToConversation(conv, "TEXT_QST_028_GUILDMASTER_PREMELEE_COMMENT_SECOND", me, hero)
                commentIndex = 2
            elseif commentIndex == 2 then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                quest:AddLineToConversation(conv, "TEXT_QST_028_GUILDMASTER_PREMELEE_COMMENT_THIRD", me, hero)
                commentIndex = 3
            elseif commentIndex == 3 then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                quest:AddLineToConversation(conv, "TEXT_QST_028_GUILDMASTER_PREMELEE_COMMENT_FOURTH", me, hero)
                commentIndex = 2
            end
        end
    end
    quest:DeregisterTimer(chatTimer)

    -- Tell Whisper to stop following (line 1212)
    quest:SetStateBool("WhisperStopFollowing", true)

    -- =========================================================================
    -- Phase 2: Fist combat tutorial & punching dummy
    -- (Lines 1258-1518)
    -- =========================================================================
    me:ReleaseControl()
    quest:PlayCutscene("CS_GUILD_PREMELEE_PUNCH", { HERO = hero, TEACHER = me })

    local whisper = quest:GetThingWithScriptName("PreMeleeWhisper")
    if whisper then
        quest:RemoveThing(whisper, false, true)
    end

    while not me:AcquireControl() do
        if not quest:NewScriptFrame(me) then
            return
        end
    end

    if quest:IsXbox() then
        quest:DisplayGameInfo("TEXT_QST_028_PREMELEE_INSTRUCTIONS_PUNCH")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end
        quest:AddLogbookTutorialEntry("TEXT_QST_LOG_COMBAT_LOCKINGON")
        quest:AddLogbookTutorialEntry("TEXT_QST_LOG_COMBAT_PUNCHING")
    else
        quest:DisplayGameInfo("TEXT_QST_028_PREMELEE_INSTRUCTIONS_PUNCH_PC")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end
        quest:AddLogbookTutorialEntryPC("TEXT_QST_LOG_COMBAT_LOCKINGON")
        quest:AddLogbookTutorialEntryPC("TEXT_QST_LOG_COMBAT_PUNCHING")
    end

    local dummyTimer = quest:RegisterTimer()
    quest:SetTimer(dummyTimer, 10)
    quest:SetStateInt("PreMeleeMode", 1)
    quest:SetStateInt("DummyHits", 0)
    local counter = quest:AddQuestInfoCounter("HUD_QUEST_ICON_TARGET_DUMMY", 7, 1.0)
    quest:DisplayQuestInfo(true)
    local lastHits = 0

    while quest:GetStateInt("DummyHits") < 7 do
        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(dummyTimer)
            me:ReleaseControl()
            return
        end

        local currentHits = quest:GetStateInt("DummyHits")
        quest:UpdateQuestInfoCounter(counter, currentHits, -1)
        if currentHits ~= lastHits then
            lastHits = currentHits
            quest:SetTimer(dummyTimer, 10)
        end

        if quest:GetTimer(dummyTimer) <= 0 then
            local conv = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(conv, hero)
            quest:AddLineToConversation(conv, "TEXT_QST_028_GUILDMASTER_PREMELEE_HIT_DUMMY", me, hero)

            if quest:IsXbox() then
                quest:DisplayGameInfo("TEXT_QST_028_ONSCREENHELP_ATTACK_HELP")
            else
                quest:DisplayGameInfo("TEXT_QST_028_ONSCREENHELP_ATTACK_HELP_PC")
            end
            while not quest:MsgIsGameInfoClickedPast() do
                if not quest:NewScriptFrame(me) then
                    quest:DeregisterTimer(dummyTimer)
                    me:ReleaseControl()
                    return
                end
            end
            quest:SetTimer(dummyTimer, 10)
        end
    end

    quest:RemoveQuestInfoElement(counter)
    quest:DisplayQuestInfo(false)

    -- =========================================================================
    -- Phase 3: Stick weapon tutorial & hitting dummy
    -- (Lines 1571-1776)
    -- =========================================================================
    me:ReleaseControl()
    quest:PlayCutscene("CS_GUILD_PREMELEE_STICK", { HERO = hero, TEACHER = me })

    while not me:AcquireControl() do
        if not quest:NewScriptFrame(me) then
            return
        end
    end

    if quest:IsXbox() then
        quest:DisplayGameInfo("TEXT_QST_028_PREMELEE_INSTRUCTIONS_STICK")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame(me) then
                quest:DeregisterTimer(dummyTimer)
                me:ReleaseControl()
                return
            end
        end
        quest:AddLogbookTutorialEntry("TEXT_QST_LOG_COMBAT_MELEE")
    else
        quest:DisplayGameInfo("TEXT_QST_028_PREMELEE_INSTRUCTIONS_STICK_PC")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame(me) then
                quest:DeregisterTimer(dummyTimer)
                me:ReleaseControl()
                return
            end
        end
        quest:AddLogbookTutorialEntryPC("TEXT_QST_LOG_COMBAT_MELEE")
    end

    quest:SetStateInt("PreMeleeMode", 2)
    quest:SetStateInt("DummyHits", 0)
    quest:SetTimer(dummyTimer, 10)
    counter = quest:AddQuestInfoCounter("HUD_QUEST_ICON_TARGET_DUMMY", 7, 1.0)
    quest:DisplayQuestInfo(true)
    lastHits = 0

    while quest:GetStateInt("DummyHits") < 7 do
        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(dummyTimer)
            me:ReleaseControl()
            return
        end

        local currentHits = quest:GetStateInt("DummyHits")
        quest:UpdateQuestInfoCounter(counter, currentHits, -1)
        if currentHits ~= lastHits then
            lastHits = currentHits
            quest:SetTimer(dummyTimer, 10)
        end

        if quest:GetTimer(dummyTimer) <= 0 then
            local conv = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(conv, hero)
            quest:AddLineToConversation(conv, "TEXT_QST_028_GUILDMASTER_PREMELEE_STICK_USAGE", me, hero)

            if quest:IsXbox() then
                quest:DisplayGameInfo("TEXT_QST_028_ONSCREENHELP_WIELD_HELP")
            else
                quest:DisplayGameInfo("TEXT_QST_028_ONSCREENHELP_WIELD_HELP_PC")
            end
            while not quest:MsgIsGameInfoClickedPast() do
                if not quest:NewScriptFrame(me) then
                    quest:DeregisterTimer(dummyTimer)
                    me:ReleaseControl()
                    return
                end
            end
            quest:SetTimer(dummyTimer, 10)
        end
    end

    quest:RemoveQuestInfoElement(counter)
    quest:DisplayQuestInfo(false)
    quest:DeregisterTimer(dummyTimer)

    -- =========================================================================
    -- Phase 4: Smashes dummy, gives XP orb
    -- (Lines 1838-2017)
    -- =========================================================================
    local dummy = quest:GetThingWithScriptName("PreMeleeDummy")
    local dummyPos = { x = 0.0, y = 0.0, z = 0.0 }
    if dummy then
        dummyPos = dummy:GetPos()
    end

    quest:CreateEffectAtPos("SMASH_DUMMY_01", dummyPos, 0.0, false, false)
    if dummy then
        dummy:FadeOutAndKillEntity(true, 1.0, true)
    end

    -- Play CS_GUILD_PREMELEE_PASSED_SETUP (unskippable) + create XP orb + CS_GUILD_PREMELEE_PASSED (skippable)
    me:ReleaseControl()
    quest:StartCutscene({ HERO = hero, TEACHER = me }, nil, true)
    quest:RunCutscene("CS_GUILD_PREMELEE_PASSED_SETUP", false, false)

    local expOrb = quest:CreateExperienceOrb(dummyPos, 1)
    if expOrb then
        quest:EntitySetCutsceneBehaviour(expOrb, 2) -- CUTSCENE_BEHAVIOUR_NOT_PAUSED
    end

    quest:RunCutscene("CS_GUILD_PREMELEE_PASSED", true, false)
    quest:EndCutscene()

    while not me:AcquireControl() do
        if not quest:NewScriptFrame(me) then
            return
        end
    end

    if quest:IsXbox() then
        quest:DisplayGameInfo("TEXT_QST_028_PREMELEE_INSTRUCTIONS_XP")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end
        quest:AddLogbookTutorialEntry("TEXT_QST_LOG_HERO_EXPERIENCEORBS")
    else
        quest:DisplayGameInfo("TEXT_QST_028_PREMELEE_INSTRUCTIONS_XP_PC")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end
        quest:AddLogbookTutorialEntryPC("TEXT_QST_LOG_HERO_EXPERIENCEORBS")
    end

    local expTimer = quest:RegisterTimer()
    quest:SetTimer(expTimer, 10)
    while expOrb and quest:IsAlive(expOrb) do
        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(expTimer)
            me:ReleaseControl()
            return
        end

        if quest:GetTimer(expTimer) <= 0 then
            local conv = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(conv, hero)
            quest:AddLineToConversation(conv, "TEXT_QST_028_PREMELEE_INSTRUCTIONS_XP_REPEAT_10", me, hero)
            quest:SetTimer(expTimer, 10)
        end
    end
    quest:DeregisterTimer(expTimer)
    quest:Pause(0.5)

    -- =========================================================================
    -- Phase 5: Alarm cutscene & Woods Melee quest dispatch
    -- (Lines 2075-2272)
    -- =========================================================================
    me:ReleaseControl()
    quest:PlayCutscene("CS_GUILD_PREMELEE_ALARM", { HERO = hero, TEACHER = me })

    while not me:AcquireControl() do
        if not quest:NewScriptFrame(me) then
            return
        end
    end

    quest:GiveQuestCardDirectly("OBJECT_QUEST_CARD_TRAINING_KILL_BEETLES", "Q_GuildTrainingWoodsMelee", false)
    quest:SetQuestCardObjective("Q_GuildTrainingWoodsMelee", "TEXT_QUEST_GUILD_TRAINING_OBJECTIVE_02_OPTION_01", "GuildWoods", "")
    quest:KickOffQuestStartScreen("Q_GuildTrainingWoodsMelee", true, false)

    for i = 1, 5 do
        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    if quest:DisplayTutorial(28) then
        while not quest:MsgIsTutorialClickedPast() do
            if not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end
    end

    quest:MiniMapRemoveMarker(me)
    quest:MiniMapAddMarker(me, "HUD_ORB_GREEN_SMALL")

    local guardMarker = quest:GetThingWithScriptName("MK_GTM_WD_GUARD")
    local guardPos = { x = 0.0, y = 0.0, z = 0.0 }
    if guardMarker then
        guardPos = guardMarker:GetPos()
        me:MoveToPosition_NonBlocking(guardPos, 1.0, 0)
    end

    quest:SetQuestCardObjective("Q_GuildTraining", "TEXT_QUEST_GUILD_TRAINING_OBJECTIVE_02_OPTION_01", "GuildWoods", "")

    -- =========================================================================
    -- Phase 6: Waiting at woods gate & childhood conclusion
    -- =========================================================================
    quest:SetStateInt("TheRealGuildmaster_Phase", 6)

    RunPhase6(quest, me, hero, guardPos)
end
