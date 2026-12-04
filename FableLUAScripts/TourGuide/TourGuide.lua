-- TourGuide.lua
-- Main quest script for V_TourGuide
-- Port of NScript::CV_TourGuideScript

Quest = nil

local QUEST_NAME = "V_TourGuide"

-- Constants from main.def
local TOUR_GUIDE_OPENING_TIME = 800
local TOUR_GUIDE_CLOSING_TIME = 2000

function Init(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Init()")

    Quest:SetStateBool("TourGuideKilled", false)
    Quest:SetStateBool("TourFinished", false)
    Quest:SetStateBool("QuestActivated", false)
    Quest:SetStateBool("QuestFinished", false)
    Quest:SetStateBool("AllFollowersDead", false)
    Quest:SetStateBool("Initialise", true)
    Quest:SetStateBool("SpawnedQuestFinishThread", false)
    Quest:SetStateBool("GuideSpokenToHeroThisWaypoint", false)
    Quest:SetStateBool("OverheardTourGuideThisWaypoint", false)

    Quest:SetStateInt("WaypointCounter", 1)
end

function OnPersist(questObject, context)
    Quest = questObject

    local tourGuideKilled = Quest:GetStateBool("TourGuideKilled") or false
    tourGuideKilled = Quest:PersistTransferBool(context, "TourGuideKilled", tourGuideKilled)
    Quest:SetStateBool("TourGuideKilled", tourGuideKilled)

    local waypointCounter = Quest:GetStateInt("WaypointCounter") or 1
    waypointCounter = Quest:PersistTransferInt(context, "WaypointCounter", waypointCounter)
    Quest:SetStateInt("WaypointCounter", waypointCounter)

    local tourFinished = Quest:GetStateBool("TourFinished") or false
    tourFinished = Quest:PersistTransferBool(context, "TourFinished", tourFinished)
    Quest:SetStateBool("TourFinished", tourFinished)

    local questActivated = Quest:GetStateBool("QuestActivated") or false
    questActivated = Quest:PersistTransferBool(context, "QuestActivated", questActivated)
    Quest:SetStateBool("QuestActivated", questActivated)
end

function Main(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Main()")

    Quest:AddEntityBinding("TourGuideGuide",    "TourGuide/Entities/TourGuideGuide")
    Quest:AddEntityBinding("TourGuideFollower", "TourGuide/Entities/TourGuideFollower")
    Quest:FinalizeEntityBindings()

    Quest:CreateThread("WatchForGuideKilled")
    Quest:CreateThread("WatchForClosingTime")

    while not Quest:GetStateBool("QuestFinished") do
        if not Quest:NewScriptFrame() then return end
    end

    local activeQuest = Quest:GetActiveQuestName()
    if activeQuest == "" then
        activeQuest = QUEST_NAME
    end
    Quest:DeactivateQuestLater(activeQuest, 0)
end

function WatchForGuideKilled(questObject)
    Quest = questObject

    local guide = Quest:GetThingWithScriptName("TourGuideGuide")
    while not guide or guide:IsNull() or not Quest:IsAlive(guide) do
        if not Quest:NewScriptFrame() then return end
        guide = Quest:GetThingWithScriptName("TourGuideGuide")
    end

    while not guide:MsgIsKilledBy("") do
        if not Quest:NewScriptFrame() then return end
    end

    Quest:SetStateBool("TourGuideKilled", true)
end

function WatchForClosingTime(questObject)
    Quest = questObject

    while Quest:NewScriptFrame() do
        local timeOfDay = Quest:GetTimeOfDay() or 0
        local tourFinished = Quest:GetStateBool("TourFinished")
        if timeOfDay >= TOUR_GUIDE_CLOSING_TIME and not tourFinished then
            -- Retail C++ leaves the closing-time action empty and yields.
        elseif timeOfDay > TOUR_GUIDE_OPENING_TIME and tourFinished then
            -- Retail C++ leaves the opening-time action empty and yields.
        end
    end
end

function WatchForNoFollowers(questObject)
    Quest = questObject

    local followers = Quest:GetAllThingsWithScriptName("TourGuideFollower")

    while Quest:IsRegionLoaded("HeroGuildComplexInside") do
        local anyAlive = false
        if followers then
            for _, follower in ipairs(followers) do
                if follower and not follower:IsNull() and Quest:IsAlive(follower) then
                    anyAlive = true
                    break
                end
            end
        end

        if not anyAlive and not Quest:GetStateBool("TourFinished") then
            Quest:SetStateBool("AllFollowersDead", true)
            return
        end

        if not Quest:NewScriptFrame() then return end
    end
end
