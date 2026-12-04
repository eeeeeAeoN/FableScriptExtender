-- GuildTrainingWoodsMelee.lua
-- Main quest script for the Guild Woods Melee Training quest (Q_GuildTrainingWoodsMelee.c)
-- Functional parity port of NScript::CQ_GuildTrainingWoodsMeleeScript

local QUEST_NAME = "Q_GuildTrainingWoodsMelee"

function Init(quest)
    quest:Log("[WoodsMelee:Init] Started.")

    -- Ensure quest is non-persistent across saves
    quest:SetQuestAsPersistent(QUEST_NAME, false)

    -- Reset all quest state variables (Rule 6: reset non-persisted states to avoid save pollution)
    -- Matches C++ line 28: *(_DWORD *)&this->MissionSucceeded = 0x01000000;
    quest:SetStateBool("MissionSucceeded", false)
    quest:SetStateBool("MissionFailed", false)
    quest:SetStateBool("MissionOver", false)
    quest:SetStateBool("ScorpionsAlive", true)
    quest:SetStateInt("ScorpionsLeft", 10)

    quest:Log("[WoodsMelee:Init] Completed.")
end

function OnPersist(quest, context)
end

function Main(quest)
    quest:Log("[WoodsMelee:Main] Started.")

    -- Register entity bindings early so the level loader binds ScorpionHome when GuildWoods loads
    quest:AddEntityBinding("ScorpionHome", "GuildTrainingWoodsMelee/Entities/ScorpionHome")
    quest:FinalizeEntityBindings()

    -- Wait until "GuildWoods" level is loaded
    while not quest:IsLevelLoaded("GuildWoods") do
        if not quest:NewScriptFrame() then
            return
        end
    end

    quest:Log("[WoodsMelee:Main] GuildWoods level loaded.")

    -- Spawn background functions
    quest:CreateThread("WatchForTermination")
    quest:CreateThread("DoMission")

    -- Main loop: wait until all scorpions are destroyed
    while quest:GetStateBool("ScorpionsAlive") do
        if not quest:NewScriptFrame() then
            return
        end
    end

    quest:SetStateBool("MissionOver", true)
    quest:SetStateBool("MissionSucceeded", true)
    quest:Log("[WoodsMelee:Main] All scorpions killed, MissionSucceeded set to true.")
end

function DoMission(quest)
    -- Ensure hero is killable and can receive damage (clearing any unkillable state from Oakvale)
    local hero = quest:GetHero()
    if hero then
        quest:EntitySetAsKillable(hero, true, true)
    end

    -- Give the hero the quest objective
    quest:GiveHeroNewQuestObjective("first objective", 1)

    -- Spawn child threads
    quest:CreateThread("WatchForLeaving")
    quest:CreateThread("TeleportOutHero")

    if not quest:NewScriptFrame() then
        return
    end

    local failed = quest:GetStateBool("MissionFailed")
    if not failed then
        EndMission(quest)
    end
end

function EndMission(quest)
    while not quest:GetStateBool("MissionOver") do
        if not quest:NewScriptFrame() then
            return
        end
    end

    quest:SetQuestAsCompleted("Q_GuildTrainingWoodsMelee", true, false, false)
    quest:SetStateBool("MissionSucceeded", true)
    quest:Log("[WoodsMelee:EndMission] Mission succeeded with completion screen displayed.")
end

function TeleportOutHero(quest)
    local hero = quest:GetHero()

    while not quest:GetStateBool("MissionFailed") and not quest:GetStateBool("MissionSucceeded") do
        if not hero or not hero:IsAlive() then
            hero = quest:GetHero()
        end

        if hero and hero:IsAlive() then
            local health = quest:GetHealth(hero)
            if health > 0.0 and health < 6.0 then
                quest:Log(string.format("[WoodsMelee:TeleportOutHero] Hero health low (%.1f), teleporting out...", health))

                local exitHSP = quest:GetThingWithScriptName("GuildWoodsTeleportExitHSP")
                if exitHSP and exitHSP:IsAlive() then
                    quest:EntityTeleportToThing(hero, exitHSP, false)
                end

                quest:Pause(2.0)

                local convo = quest:AddNewConversation(hero, false, false)
                quest:AddLineToConversation(convo, "TEXT_QST_028_GUILDMASTER_WOODS_DEPARTURE_TELEPORT_OUT_FIRST", hero, hero, false)

                quest:ChangeHeroHealthBy(1000.0, true, false)
            end
        end

        if not quest:NewScriptFrame() then
            return
        end
    end
end

function WatchForLeaving(quest)
    while not quest:GetStateBool("MissionFailed") and not quest:GetStateBool("MissionSucceeded") do
        if not quest:NewScriptFrame() then
            return
        end
    end

    if not quest:GetStateBool("MissionSucceeded") then
        quest:SetStateBool("MissionFailed", true)
        quest:Log("[WoodsMelee:WatchForLeaving] Marked MissionFailed = true.")
    end
end

function WatchForTermination(quest)
    while not quest:GetStateBool("MissionFailed") and not quest:GetStateBool("MissionSucceeded") do
        if not quest:NewScriptFrame() then
            return
        end
    end

    local failed = quest:GetStateBool("MissionFailed")
    local activeQuestName = quest:GetActiveQuestName()

    if failed then
        quest:SetQuestAsFailed(activeQuestName, true, "", true)
        quest:Log("[WoodsMelee:WatchForTermination] Mission ended as failed.")
    else
        quest:SetQuestAsCompleted(activeQuestName, true, false, false)
        quest:Log("[WoodsMelee:WatchForTermination] Mission ended as succeeded.")
    end

    -- Update parent guild training quest card objective
    quest:SetQuestCardObjective("Q_GuildTraining", "TEXT_QUEST_GUILD_TRAINING_OBJECTIVE_02", "HeroGuildComplexInside", "")

    -- Wait 5 script frames before Guildmaster telepathic conversation
    for i = 1, 5 do
        if not quest:NewScriptFrame() then
            return
        end
    end

    local hero = quest:GetHero()
    if hero and hero:IsAlive() then
        local convo = quest:AddNewConversation(hero, false, false)
        quest:AddLineToConversation(convo, "TEXT_QST_028_GUILDSEAL_COME_BACK", hero, hero, false)
    end

    if quest:GetStateBool("MissionSucceeded") then
        quest:SetMasterGameState("ScorpionsDestroyedCutscenePlayed", true)
        quest:SetMasterGameState("ScorpionsDestroyed", true)
    end

    -- Wait until hero returns to HeroGuildComplex
    while not quest:IsLevelLoaded("HeroGuildComplex") do
        if not quest:NewScriptFrame() then
            return
        end
    end

    quest:Log("[WoodsMelee:WatchForTermination] HeroGuildComplex loaded! Deactivating quest: " .. QUEST_NAME)
    quest:DeactivateQuestLater(QUEST_NAME, 0)
end
