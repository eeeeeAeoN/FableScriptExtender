-- GuildTrainingWoodsDeparture.lua
-- Main quest script for GuildTrainingWoodsDeparture (Final test in Guild Woods before leaving)
-- Functional parity port of NScript::CQ_GuildTrainingWoodsDepartureScript (Q_GuildTrainingWoodsDeparture.c)

local QUEST_NAME = "Q_GuildTrainingWoodsDeparture"

function Init(quest)
    quest:Log("GuildTrainingWoodsDeparture: Init() started.")

    -- Reset non-persistent state variables (Rule 6)
    quest:SetStateBool("MissionSucceeded", false)
    quest:SetStateBool("MissionFailed", false)
    quest:SetStateBool("MissionOver", false)
    quest:SetStateInt("DepartureMissionPoint", 0)

    quest:Log("GuildTrainingWoodsDeparture: Init() completed.")
end

function Main(quest)
    quest:Log("GuildTrainingWoodsDeparture: Main() started.")

    -- Wait for GuildWoods level to load
    while not quest:IsLevelLoaded("GuildWoods") do
        if not quest:NewScriptFrame() then
            return
        end
    end

    -- Add entity bindings
    quest:AddEntityBinding("ArtifactThief", "GuildTrainingWoodsDeparture/Entities/ArtifactThief")
    quest:AddEntityBinding("FinalMaze",     "GuildTrainingWoodsDeparture/Entities/FinalMaze")
    -- Cut entity in vanilla (DepartureMissionPoint stays 0 in C++)
    -- quest:AddEntityBinding("ScorpionHome",  "GuildTrainingWoodsDeparture/Entities/ScorpionHome")
    quest:FinalizeEntityBindings()

    -- Spawn threads
    quest:CreateThread("WatchForTermination")
    quest:CreateThread("DoMission")

    -- Initialize quest state and card objective
    quest:SetStateInt("DepartureMissionPoint", 0)
    quest:SetQuestCardObjective("Q_GuildTraining", "TEXT_QUEST_GUILD_TRAINING_OBJECTIVE_12", "", "")

    -- Spawn FinalMaze creature at MazeCreationMarker (lines 240-266)
    local mazeMarker = quest:GetThingWithScriptName("MazeCreationMarker")
    if mazeMarker then
        local maze = quest:CreateCreature("CREATURE_RIVAL_HERO_MAZE_TUTORIAL", mazeMarker:GetPos(), "FinalMaze")
        if maze then
            quest:Log("GuildTrainingWoodsDeparture: Spawned FinalMaze creature at MazeCreationMarker.")
        end
    else
        quest:Log("!!! WARNING: GuildTrainingWoodsDeparture: MazeCreationMarker not found!")
    end

    quest:Log("GuildTrainingWoodsDeparture: Main() completed.")
end

function WatchForLeaving(quest)
    quest:Log("GuildTrainingWoodsDeparture: WatchForLeaving thread started.")

    -- Rule 3: Cache hero outside loop to avoid memory leak
    local hero = quest:GetHero()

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
        quest:Log("GuildTrainingWoodsDeparture: WatchForLeaving marked mission as failed.")
    end
end

function TeleportOutHero(quest)
    quest:Log("GuildTrainingWoodsDeparture: TeleportOutHero thread started.")

    -- Rule 3: Cache hero outside loop to avoid memory leak
    local hero = quest:GetHero()
    local exitMarker = quest:GetThingWithScriptName("GuildWoodsTeleportExitHSP")

    while not quest:GetStateBool("MissionFailed") and not quest:GetStateBool("MissionSucceeded") do
        if hero and quest:GetHealth(hero) < 6.0 then
            if exitMarker then
                quest:EntityTeleportToThing(hero, exitMarker, false)
            end
            quest:Pause(2.0)

            local convo = quest:AddNewConversation(hero, false, false)
            quest:AddLineToConversation(convo, "TEXT_QST_028_GUILDMASTER_WOODS_DEPARTURE_TELEPORT_OUT_FIRST", hero, hero, false)
            quest:ChangeHeroHealthBy(1000.0, true)
        end

        if not quest:NewScriptFrame() then
            return
        end
    end
end

function DoMission(quest)
    quest:Log("GuildTrainingWoodsDeparture: DoMission thread started.")

    quest:GiveHeroNewQuestObjective("first objective", 1)

    while not quest:IsLevelLoaded("GuildWoods") do
        if not quest:NewScriptFrame() then
            return
        end
    end

    quest:CreateThread("WatchForLeaving")
    quest:CreateThread("TeleportOutHero")

    while not quest:GetStateBool("MissionFailed") do
        if not quest:NewScriptFrame() then
            return
        end

        if quest:GetStateBool("MissionOver") then
            local activeQuestName = quest:GetActiveQuestName()
            quest:SetQuestAsCompleted(activeQuestName, true, true, false)
            quest:SetStateBool("MissionSucceeded", true)
            break
        end
    end
end

function WatchForTermination(quest)
    quest:Log("GuildTrainingWoodsDeparture: WatchForTermination thread started.")

    while not quest:GetStateBool("MissionFailed") and not quest:GetStateBool("MissionSucceeded") do
        if not quest:NewScriptFrame() then
            return
        end
    end

    quest:SetExperienceSpendingAsEnabled(true)

    local activeQuestName = quest:GetActiveQuestName()
    if quest:GetStateBool("MissionFailed") then
        quest:SetQuestAsFailed(activeQuestName, true, "", true)
        quest:Log("GuildTrainingWoodsDeparture: Quest set as failed.")
    else
        quest:SetQuestAsCompleted(activeQuestName, false, true, false)
        quest:Log("GuildTrainingWoodsDeparture: Quest set as completed.")
    end

    quest:DeactivateQuestLater("Q_GuildTrainingWoodsDeparture", 0)
end
