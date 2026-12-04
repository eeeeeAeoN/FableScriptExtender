-- TH_Trigger_Bowerstone.lua
-- Entity script for TH_Trigger_Bowerstone in V_TravellingHeroes
-- Port of NScript::CV_TravellingHeroesScript::CTH_Trigger_Bowerstone

local EGP_ORCHARD_FARM = 450
local EGP_ARENA        = 900

local function isNightTime(quest)
    local t = quest:GetTimeOfDay() or 0
    return t > 1800 or t < 700
end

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

local function spawnThunderGroup(quest, thunderPos)
    local thunder = quest:CreateCreature("CREATURE_RIVAL_HERO_THUNDER", thunderPos, "TH_Thunder")

    local boyMarker = quest:GetThingWithScriptName("TH_ThunderBoyMarker2")
    local boyPos = (boyMarker and not boyMarker:IsNull()) and boyMarker:GetPos() or thunderPos
    local boy = quest:CreateCreature("CREATURE_BS_VILLAGER_BOY", boyPos, "TH_ThunderBoy")

    local girlMarker = quest:GetThingWithScriptName("TH_ThunderGirlMarker2")
    local girlPos = (girlMarker and not girlMarker:IsNull()) and girlMarker:GetPos() or thunderPos
    local girl = quest:CreateCreature("CREATURE_BS_VILLAGER_GIRL", girlPos, "TH_ThunderGirl")

    return thunder, boy, girl
end

function Init(quest, me)
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    quest:SetThingPersistent(me, true)
    local postSave = quest:GetMasterGameState("PostSavePosition") or 0

    if postSave > EGP_ARENA or quest:GetStateBool("ThunderSceneDone") then
        quest:RemoveRumourCategory("TravHero Thunder")
        quest:RemoveThing(me, false, true)
        return
    end

    if postSave <= EGP_ORCHARD_FARM then
        return
    end

    gossipSetup(quest, "TravHero Thunder", "TEXT_AI_GOSSIP_THUNDER_BOWERSTONE", "VILLAGE_BOWERSTONE_SLUMS", "FACTION_VILLAGERS")

    local myPos   = me:GetPos()
    local thunder = quest:GetThingWithScriptName("TH_Thunder")
    local boy     = quest:GetThingWithScriptName("TH_ThunderBoy")
    local girl    = quest:GetThingWithScriptName("TH_ThunderGirl")
    local thunderInPlay = false

    if (not thunder or thunder:IsNull() or not quest:IsAlive(thunder)) and not isNightTime(quest) then
        thunder, boy, girl = spawnThunderGroup(quest, myPos)
        thunderInPlay = true
    elseif thunder and not thunder:IsNull() and quest:IsAlive(thunder) then
        thunderInPlay = true
    end

    while not quest:GetStateBool("ThunderSceneStarted") do
        if not quest:NewScriptFrame() then
            return
        end

        local hero = quest:GetHero()
        if isNightTime(quest) then
            if thunderInPlay and thunder and not thunder:IsNull() then
                local thunderPos = thunder:GetPos()
                if not quest:IsCameraPosOnScreen(thunderPos)
                    and hero and not hero:IsNull()
                    and quest:IsDistanceBetweenThingsOver(thunder, hero, 25.0) then
                    if boy and not boy:IsNull() then quest:RemoveThing(boy, false, true) end
                    if girl and not girl:IsNull() then quest:RemoveThing(girl, false, true) end
                    quest:RemoveThing(thunder, false, true)
                    thunderInPlay = false
                end
            end
        else
            if not thunderInPlay and not isNightTime(quest)
                and not quest:IsCameraPosOnScreen(myPos)
                and hero and not hero:IsNull()
                and quest:IsDistanceBetweenThingsOver(me, hero, 25.0) then
                thunder, boy, girl = spawnThunderGroup(quest, myPos)
                thunderInPlay = true
            end
        end
    end

    while not quest:GetStateBool("ThunderSceneDone") do
        if not quest:NewScriptFrame() then
            return
        end
    end

    quest:RemoveRumourCategory("TravHero Thunder")
    quest:RemoveThing(me, false, true)
end
