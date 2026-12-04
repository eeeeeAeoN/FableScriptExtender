-- TH_Trigger_Oakvale_Gossip.lua
-- Entity script for TH_Trigger_Oakvale_Gossip in V_TravellingHeroes
-- Port of NScript::CV_TravellingHeroesScript::CTH_Trigger_Oakvale_Gossip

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
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    quest:SetThingPersistent(me, true)
    local postSave = quest:GetMasterGameState("PostSavePosition") or 0
    if postSave >= 901 and postSave <= 2299 then
        if not quest:GetMasterGameState("WhisperKilledByHero")
            and not quest:GetStateBool("WhisperCutscenePlayed") then
            gossipSetup(quest, "TravHero Whisper", "TEXT_AI_GOSSIP_WHISPER_OAKVALE", "VILLAGE_GUILD_COMPLEX_INSIDE", "FACTION_GUILD")
        end
        quest:RemoveThing(me, false, true)
    end
end
