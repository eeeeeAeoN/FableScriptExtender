-- GuildTrainingWoodsWill.lua
-- Main quest script for GuildTrainingWoodsWill (Guild Woods Will Training)
-- Functional parity port of NScript::CQ_GuildTrainingWoodsWillScript (Q_GuildTrainingWoodsWill.c)

local QUEST_NAME = "Q_GuildTrainingWoodsWill"
local ORIGINAL_QUEST_NAME = "Q_GuildTrainingWoodsWill"

-- Constants
-- GUI_MinHealth from main.def line 2358: GUI_MinHealth 6; (pGlobalScriptDef.Object[142].PrevResource)
local GUI_MIN_HEALTH = 6.0

function Init(quest)
    quest:Log("GuildTrainingWoodsWill: Init() started.")

    -- Reset all quest state variables (Rule 6: reset non-persisted states to avoid save pollution)
    -- Matches C++ lines 129-130: MissionSucceeded = 0, MissionFailed = 0, BanditsAlive = 1, WhisperAnimate = 0, MissionOver = 0
    quest:SetStateBool("MissionSucceeded", false)
    quest:SetStateBool("MissionFailed", false)
    quest:SetStateBool("MissionOver", false)
    quest:SetStateBool("BanditsAlive", true)
    quest:SetStateBool("WhisperAnimate", false)

    quest:Log("GuildTrainingWoodsWill: Init() completed.")
end

function OnPersist(quest, context)
    -- Q_GuildTrainingWoodsWill.c has no CPersistContext / OnPersist.
    -- None of the variables in this script persist across game saves (Rule 6).
end

function Main(quest)
    quest:Log("GuildTrainingWoodsWill: Main() started.")

    -- 1. Bind entity script for Whisper
    -- C++ lines 136-161: AddEntityScriptBinding "WillWhisper" -> CWillWhisper
    quest:AddEntityBinding("WillWhisper", "GuildTrainingWoodsWill/Entities/WillWhisper")
    quest:FinalizeEntityBindings()

    -- 2. Wait until "GuildWoods" level is loaded
    -- C++ lines 162-170, 726-740
    while not quest:IsLevelLoaded("GuildWoods") do
        if not quest:NewScriptFrame() then
            return
        end
    end

    -- 3. Set quest card objective
    -- C++ lines 174-192: SetQuestCardObjective("Q_GuildTrainingWoodsWill", "TEXT_QUEST_GUILD_TRAINING_OBJECTIVE_06_OPTION_02", "", "")
    quest:SetQuestCardObjective(ORIGINAL_QUEST_NAME, "TEXT_QUEST_GUILD_TRAINING_OBJECTIVE_06_OPTION_02", "", "")

    -- 4. Spawn background threads
    -- C++ lines 193-256: AddSpawnedFunction "WatchForTermination" and "DoMission"
    quest:CreateThread("WatchForTermination")
    quest:CreateThread("DoMission")

    -- 5. Give quest card directly to hero
    -- C++ lines 257-267: GiveHeroQuestCardDirectly("OBJECT_QUEST_CARD_TRAINING_KILL_BANDITS", "Q_GuildTrainingWoodsWill", false)
    quest:GiveHeroQuestCardDirectly("OBJECT_QUEST_CARD_TRAINING_KILL_BANDITS", ORIGINAL_QUEST_NAME, false)

    -- 6. Cache hero outside loops (Rule 3: prevent memory leaks)
    local hero = quest:GetHero()

    -- Get Whisper entity
    local whisper = quest:GetThingWithScriptName("WillWhisper")
    while not whisper do
        if not quest:NewScriptFrame() then return end
        whisper = quest:GetThingWithScriptName("WillWhisper")
    end

    -- 7. Get all bandits
    -- C++ lines 302-310: GetAllThingsWithScriptName("WillBandit", &AllBandits)
    local bandits = quest:GetAllThingsWithScriptName("WillBandit")

    -- 8. Intro Cutscene
    -- C++ lines 375-445: RunCutsceneMacro("CS_GUILD_WILL_WOODS_INTRO", ...)
    local cutsceneActors = {
        HERO = hero,
        WHISPER = whisper,
    }
    if bandits[1] then cutsceneActors.BAN1 = bandits[1] end
    if bandits[2] then cutsceneActors.BAN2 = bandits[2] end
    if bandits[3] then cutsceneActors.BAN3 = bandits[3] end

    quest:StartCutscene(cutsceneActors)
    quest:FixMovieSequenceCamera(true)
    quest:RunCutscene("CS_GUILD_WILL_WOODS_INTRO", true, false)
    quest:FixMovieSequenceCamera(false)
    quest:EndCutscene()

    -- 9. Setup bandits target, health and unload persistence
    -- C++ lines 446-475
    for i = 1, #bandits do
        local bandit = bandits[i]
        if bandit and bandit:IsAlive() then
            quest:GiveThingBestEnemyTarget(bandit, hero)
            local currentHealth = quest:GetHealth(bandit)
            quest:ModifyThingHealth(bandit, 15.0 - currentHealth, true)
            bandit:SetToKillOnLevelUnload(false)
        end
    end

    -- 10. Combat Loop
    -- C++ lines 483-614: while (this->BanditsAlive)
    while quest:GetStateBool("BanditsAlive") do
        if not quest:NewScriptFrame() then
            return
        end

        -- Check if level "GuildWoods" unloaded; if so, wait until reloaded
        if not quest:IsLevelLoaded("GuildWoods") then
            while not quest:IsLevelLoaded("GuildWoods") do
                if not quest:NewScriptFrame() then
                    return
                end
            end
        end

        -- Check remaining bandits
        local currentBandits = quest:GetAllThingsWithScriptName("WillBandit")
        if #currentBandits == 0 then
            quest:SetStateBool("BanditsAlive", false)
            break
        end

        -- Check hero health vs GUI_MIN_HEALTH (6.0)
        -- C++ lines 548-613
        if hero and hero:IsAlive() and quest:GetHealth(hero) < GUI_MIN_HEALTH then
            local convo = quest:AddNewConversation(whisper, false, false)
            quest:AddPersonToConversation(convo, hero)
            quest:AddLineToConversation(convo, "TEXT_QST_028_TEEN_WHISPER_SKILL_WOODS_HEALTH", whisper, hero, false)

            if quest:IsXbox() then
                quest:DisplayGameInfo("TEXT_QST_028_ONSCREENHELP_STRAFE_HELP")
            else
                quest:DisplayGameInfo("TEXT_QST_028_ONSCREENHELP_STRAFE_HELP_PC")
            end

            while not quest:MsgIsGameInfoClickedPast() do
                if not quest:NewScriptFrame() then
                    return
                end
            end

            -- Signal Whisper entity script to animate spell cast
            quest:SetStateBool("WhisperAnimate", true)

            -- Heal hero: ChangeHeroHealthBy(1000.0, allowed_to_kill = 1, show_change = 0)
            quest:ChangeHeroHealthBy(1000.0, true, false)
        end
    end

    -- 11. Outro Cutscene
    -- C++ lines 616-713: RunCutsceneMacro("CS_GUILD_WILL_WOODS_OUTRO", ...)
    local outroActors = {
        HERO = hero,
        WHISPER = whisper,
    }
    quest:StartCutscene(outroActors)
    quest:FixMovieSequenceCamera(true)
    quest:RunCutscene("CS_GUILD_WILL_WOODS_OUTRO", true, false)
    quest:FixMovieSequenceCamera(false)
    quest:EndCutscene()

    -- 12. Mission succeeded
    -- C++ line 714: this->MissionSucceeded = 1;
    quest:SetStateBool("MissionSucceeded", true)
    quest:Log("GuildTrainingWoodsWill: Main() completed successfully.")
end

function WatchForTermination(quest)
    quest:Log("GuildTrainingWoodsWill: WatchForTermination() started.")

    -- Wait until MissionFailed or MissionSucceeded
    -- C++ lines 758-764
    while not quest:GetStateBool("MissionFailed") and not quest:GetStateBool("MissionSucceeded") do
        if not quest:NewScriptFrame() then
            return
        end
    end

    local activeQuestName = quest:GetActiveQuestName()
    if quest:GetStateBool("MissionFailed") then
        quest:SetQuestAsFailed(activeQuestName, true, "", true)
    else
        quest:SetQuestAsCompleted(activeQuestName, false, true, false)
    end

    quest:DeactivateQuestLater(QUEST_NAME, 0)
    quest:Log("GuildTrainingWoodsWill: WatchForTermination() finished.")
end

function DoMission(quest)
    quest:Log("GuildTrainingWoodsWill: DoMission() started.")

    -- C++ line 849: GiveHeroNewQuestObjective("first objective", 1)
    quest:GiveHeroNewQuestObjective("first objective", 1)

    -- Wait for GuildWoods level to be loaded
    -- C++ lines 852-876
    while not quest:IsLevelLoaded("GuildWoods") do
        if not quest:NewScriptFrame() then
            return
        end
    end

    -- C++ line 895: AddSpawnedFunction "WatchForLeaving"
    quest:CreateThread("WatchForLeaving")

    if not quest:NewScriptFrame() then
        return
    end

    -- C++ lines 912-913
    if not quest:GetStateBool("MissionFailed") then
        EndMission(quest)
    end
end

function WatchForLeaving(quest)
    quest:Log("GuildTrainingWoodsWill: WatchForLeaving() started.")

    -- Rule 3: Cache hero outside loop to avoid memory leak
    local hero = quest:GetHero()

    -- C++ lines 275-283 (CQ_GuildTrainingWoodsDepartureScript::WatchForLeaving)
    while true do
        if not hero or not hero:IsAlive() or quest:GetStateBool("MissionFailed") or quest:GetStateBool("MissionSucceeded") then
            break
        end
        if not quest:NewScriptFrame() then
            return
        end
    end

    if not quest:GetStateBool("MissionSucceeded") then
        quest:SetStateBool("MissionFailed", true)
        quest:Log("GuildTrainingWoodsWill: WatchForLeaving marked MissionFailed.")
    end
end

function EndMission(quest)
    quest:Log("GuildTrainingWoodsWill: EndMission() waiting for MissionOver...")

    -- C++ lines 813-821
    while not quest:GetStateBool("MissionOver") do
        if not quest:NewScriptFrame() then
            return
        end
    end

    quest:SetStateBool("MissionSucceeded", true)
end
