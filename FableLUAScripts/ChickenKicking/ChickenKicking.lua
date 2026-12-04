-- ChickenKicking.lua
-- Main quest script for V_ChickenKicking
-- Port of NScript::CV_ChickenKickingScript

Quest = nil

local QUEST_NAME = "V_ChickenKicking"

function Init(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Init()")

    Quest:SetStateInt("PrizesWon", 0)
    Quest:SetStateBool("InfoDisplayed", false)
    Quest:SetStateBool("KnowGhostHasGone", false)

    Quest:SetStateBool("SpectatorsCreated", false)
    Quest:SetStateBool("SpectatorsUnderAttack", false)
    Quest:SetStateBool("RanOff", false)
    Quest:SetStateBool("ChickenLanded", false)
    Quest:SetStateBool("TalkedTo", false)
    Quest:SetStateInt("DistanceBand", 0)
    Quest:SetStateInt("FinalSector", 0)
end

function OnPersist(questObject, context)
    Quest = questObject

    local prizesWon = Quest:GetStateInt("PrizesWon") or 0
    prizesWon = Quest:PersistTransferInt(context, "PrizesWon", prizesWon)
    Quest:SetStateInt("PrizesWon", prizesWon)

    local infoDisplayed = Quest:GetStateBool("InfoDisplayed") or false
    infoDisplayed = Quest:PersistTransferBool(context, "InfoDisplayed", infoDisplayed)
    Quest:SetStateBool("InfoDisplayed", infoDisplayed)

    local knowGhostHasGone = Quest:GetStateBool("KnowGhostHasGone") or false
    knowGhostHasGone = Quest:PersistTransferBool(context, "KnowGhostHasGone", knowGhostHasGone)
    Quest:SetStateBool("KnowGhostHasGone", knowGhostHasGone)
end

function Main(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Main() starting.")

    while not Quest:IsRegionLoaded("OakBay") do
        if not Quest:NewScriptFrame() then return end
    end

    if Quest:IsActiveThreadTerminating() then return end

    Quest:AddEntityBinding("ChickenMaster", "ChickenKicking/Entities/ChickenMaster")
    Quest:AddEntityBinding("ChickenSign",   "ChickenKicking/Entities/ChickenSign")
    Quest:AddEntityBinding("KickedChicken", "ChickenKicking/Entities/KickedChicken")
    Quest:AddEntityBinding("Spectator",     "ChickenKicking/Entities/Spectator")
    Quest:FinalizeEntityBindings()

    Quest:CreateThread("CreateSpectators")
    Quest:CreateThread("LookAfterOrganiser")
end

local function spawnSpectator(quest, markerName, defName)
    local marker = quest:GetThingWithScriptName(markerName)
    if marker and not marker:IsNull() then
        quest:CreateCreature(defName, marker:GetPos(), "Spectator")
    end
end

function CreateSpectators(quest)
    if quest:GetStateBool("SpectatorsCreated") then
        return
    end

    while quest:NewScriptFrame() do
        while quest:IsRegionLoaded("OakBay") and not quest:GetStateBool("SpectatorsCreated") do
            if not quest:NewScriptFrame() then return end
            if quest:GetStateBool("KnowGhostHasGone") then
                if quest:IsActiveThreadTerminating() then return end
                spawnSpectator(quest, "Spectator1", "CREATURE_OAKVALE_VILLAGER_MALE_UNEMPLOYED")
                spawnSpectator(quest, "Spectator2", "CREATURE_OAKVALE_VILLAGER_FEMALE_UNEMPLOYED")
                spawnSpectator(quest, "Spectator3", "CREATURE_OAKVALE_VILLAGER_MALE_UNEMPLOYED")
                quest:SetStateBool("SpectatorsCreated", true)
            end
        end

        if quest:IsActiveThreadTerminating() then return end

        while quest:IsRegionLoaded("OakBay") do
            if not quest:NewScriptFrame() then return end
        end

        if quest:IsActiveThreadTerminating() or quest:GetStateBool("SpectatorsCreated") then
            return
        end
    end
end

function LookAfterOrganiser(quest)
    if quest:IsActiveThreadTerminating() then return end

    while quest:IsRegionLoaded("OakBay") do
        if not quest:NewScriptFrame() then return end
    end

    while not quest:IsActiveThreadTerminating() do
        while not quest:IsRegionLoaded("OakBay") do
            if not quest:NewScriptFrame() then return end
        end

        if quest:IsActiveThreadTerminating() then return end

        if quest:GetStateBool("RanOff") then
            if quest:IsActiveThreadTerminating() then return end
            local markerName = quest:GetStateBool("KnowGhostHasGone") and "MK_CK_ORG" or "ScaredMasterMarker"
            local marker = quest:GetThingWithScriptName(markerName)
            if marker and not marker:IsNull() then
                quest:CreateCreature("CREATURE_OAKVALE_VILLAGER_MALE_UNEMPLOYED", marker:GetPos(), "ChickenMaster")
            end
            quest:SetStateBool("RanOff", false)
        end

        if not quest:NewScriptFrame() then return end

        while quest:IsRegionLoaded("OakBay") do
            if not quest:NewScriptFrame() then return end
        end
    end
end
