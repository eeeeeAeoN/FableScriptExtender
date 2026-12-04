-- TH_Trigger_Guild_Maze.lua
-- Entity script for TH_Trigger_Guild_Maze in V_TravellingHeroes
-- Port of NScript::CV_TravellingHeroesScript::CTH_Trigger_Guild_Maze

local EGP_TRAINING = 100

local exitThisLoop = false

local function gossipSetup(quest, categoryName, dialogue, village, faction)
    quest:AddRumourCategory(categoryName)
    quest:AddNewRumourToCategory(categoryName, dialogue)
    quest:AddGossipVillage(categoryName, village)
    if faction == "FACTION_GUILD" then
        quest:AddGossipFactionToCategory(categoryName, "FACTION_GUILD_APPRENTICES_GOOD")
        quest:AddGossipFactionToCategory(categoryName, "FACTION_GUILD_SERVANTS")
        quest:AddGossipFactionToCategory(categoryName, "FACTION_VILLAGERS")
    else
        quest:AddGossipFactionToCategory(categoryName, faction)
    end
end

function Init(quest, me)
    exitThisLoop = false
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    quest:SetThingPersistent(me, true)
    local postSave = quest:GetMasterGameState("PostSavePosition") or 0
    if postSave <= EGP_TRAINING then
        gossipSetup(quest, "TravHero Maze-Scythe", "TEXT_AI_GOSSIP_MAZE_SCYTHE_GUILD", "VILLAGE_GUILD_COMPLEX_INSIDE", "FACTION_GUILD")
    else
        quest:RemoveRumourCategory("TravHero Maze-Scythe")
        quest:RemoveThing(me, false, true)
    end

    local maze = quest:GetThingWithScriptName("PreMeleeMaze")
    if maze and not maze:IsNull() then
        quest:SetThingHasInformation(maze, false, true, false)
    end

    while not exitThisLoop do
        if not quest:NewScriptFrame() then return end

        while true do
            local hero = quest:GetHero()
            if (hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 2.0))
                or quest:GetMasterGameState("GuildWarningOccuring") then
                break
            end
            if not quest:NewScriptFrame() then
                return
            end
        end

        postSave = quest:GetMasterGameState("PostSavePosition") or 0
        if postSave <= EGP_TRAINING then
            if quest:GetMasterGameState("GuildWarningOccuring") then
                while quest:GetMasterGameState("GuildWarningOccuring") do
                    if not quest:NewScriptFrame() then return end
                end
                if maze and not maze:IsNull() then
                    quest:ClearThingHasInformation(maze)
                end
                while true do
                    local hero = quest:GetHero()
                    if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsOver(me, hero, 40.0) then
                        break
                    end
                    if not quest:NewScriptFrame() then
                        return
                    end
                end
                if maze and not maze:IsNull() then
                    quest:SetThingHasInformation(maze, false, true, false)
                end
            else
                local hero = quest:GetHero()
                quest:PlayCutscene("CS_TRAVHERO_MAZEARGUMENT", { HERO = hero }, nil, nil, true)
                exitThisLoop = true
            end
        else
            exitThisLoop = true
        end
    end

    quest:RemoveRumourCategory("TravHero Maze-Scythe")
    quest:SetStateBool("MazeCutsceneDone", true)
    if maze and not maze:IsNull() then
        quest:ClearThingHasInformation(maze)
    end
    quest:RemoveThing(me, false, true)
end
