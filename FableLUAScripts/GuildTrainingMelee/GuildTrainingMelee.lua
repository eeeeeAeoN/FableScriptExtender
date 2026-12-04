-- GuildTrainingMelee.lua
-- Main quest script for GuildTrainingMelee
-- Functional parity port of NScript::CQ_GuildTrainingMeleeScript (DECOMPILED-CODE/Q_GuildTrainingMelee.c)

local QUEST_NAME = "Q_GuildTrainingMelee"
local TUTORIAL_CATEGORY_MOVEMENT = 26 -- 0x1A from GameInterface.h

function Init(quest)
    quest:Log("GuildTrainingMelee: Init() started.")

    -- Reset all quest-scoped variables (Rule 6: no OnPersist in original C++)
    quest:SetStateInt("GenericTutorialCounter", 0)
    quest:SetStateInt("TutorialState", 1)
    quest:SetStateBool("TalkedToWhisper", false)
    quest:SetStateBool("WhisperArrived", false)
    quest:SetStateBool("EarlyHitWhisper", false)
    quest:SetStateBool("WhisperStopWalking", false)
    quest:SetStateBool("MeleeOpponentReset", false)
    quest:SetStateBool("MeleeRepeatKnown", false)
    quest:SetStateBool("MeleeRepeating", false)

    -- MasterScriptData variable
    quest:SetMasterGameState("HeroTakingGuildTest", false)

    quest:Log("GuildTrainingMelee: Init() completed.")
end

function Main(quest)
    quest:Log("GuildTrainingMelee: Main() started. Registering entity bindings...")

    -- Bind entities (lines 62-146)
    quest:AddEntityBinding("TheRealGuildmaster", "GuildTrainingMelee/Entities/TheRealGuildmaster")
    quest:AddEntityBinding("MeleeOpponent", "GuildTrainingMelee/Entities/MeleeOpponent")
    quest:AddEntityBinding("MeleeThunder", "GuildTrainingMelee/Entities/MeleeThunder")
    quest:FinalizeEntityBindings()

    -- Cache hero and markers outside of loops (Rule 3)
    local hero = quest:GetHero()
    local standMarker = quest:GetThingWithScriptName("M_MeleeTeacherStand")
    local guildMaster = quest:GetThingWithScriptName("TheRealGuildmaster")

    -- Teleport TheRealGuildmaster to M_MeleeTeacherStand
    if guildMaster and standMarker then
        quest:EntityTeleportToThing(guildMaster, standMarker, false)
    end

    -- Clean up any leftover Phase 1 PreMeleeWhisper before spawning MeleeOpponent
    local oldWhispers = quest:GetAllThingsWithScriptName("PreMeleeWhisper")
    if oldWhispers then
        for _, w in ipairs(oldWhispers) do
            if w and not w:IsNull() and w:IsAlive() then
                quest:RemoveThing(w, false, true)
            end
        end
    end

    -- Spawn Whisper (MeleeOpponent) at MK_GTWU_WHISPER
    local whisperMarker = quest:GetThingWithScriptName("MK_GTWU_WHISPER")
    local whisper = nil
    if whisperMarker and whisperMarker:IsAlive() then
        whisper = quest:CreateCreature("CREATURE_RIVAL_HERO_WHISPER_TEEN_APPRENTICE", whisperMarker:GetPos(), "MeleeOpponent")
    end

    -- Lines 236-244: EntitySetInFaction FACTION_HERO and SetFriendsWithEverythingFlag(true)
    if whisper then
        quest:EntitySetInFaction(whisper, "FACTION_HERO")
        whisper:SetFriendsWithEverythingFlag(true)
        -- Line 270: EntitySetAllowBossPhaseChanges(whisper, 0)
        quest:EntitySetAllowBossPhaseChanges(whisper, false)
    end

    -- Lines 308-348: Cutscene CS_GUILD_MELEE_INTRO (HERO, WHISPER)
    -- End cutscene first so entities are unpaused before Whisper starts running
    local actors = {
        HERO = hero,
        WHISPER = whisper
    }
    quest:StartCutscene(actors)
    quest:RunCutscene("CS_GUILD_MELEE_INTRO", true, false)
    quest:EndCutscene()
    quest:SetStateBool("TalkedToWhisper", true)

    -- Set quest card objective TEXT_QUEST_GUILD_TRAINING_OBJECTIVE_03
    quest:SetQuestCardObjective("Q_GuildTraining", "TEXT_QUEST_GUILD_TRAINING_OBJECTIVE_03", "", "")

    -- AddLogbookStoryEntry(40)
    quest:AddLogbookStoryEntry(40)

    -- DisplayTutorial TUTORIAL_CATEGORY_MOVEMENT (26)
    if quest:DisplayTutorial(TUTORIAL_CATEGORY_MOVEMENT) then
        local waitFrames = 0
        while not quest:MsgIsTutorialClickedPast() do
            if not quest:NewScriptFrame() then
                return
            end
            waitFrames = waitFrames + 1
            if waitFrames > 150 then
                break
            end
        end
    end

    -- Keep main quest thread running until entities complete the quest
    while not quest:GetStateBool("MeleeQuestFinished") do
        if not quest:NewScriptFrame() then
            return
        end
    end

    quest:Log("GuildTrainingMelee: Main() finished.")
end
