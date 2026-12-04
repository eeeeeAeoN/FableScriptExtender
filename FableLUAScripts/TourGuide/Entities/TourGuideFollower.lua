-- TourGuideFollower.lua
-- Entity script for TourGuideFollower in V_TourGuide
-- Port of NScript::CV_TourGuideScript::CTourGuideFollower

local SCRIPT_AI_PRIORITY_MEDIUM  = 2 -- SCRIPT_AI_PRIORITY_NORMAL
local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_WALK           = 0

local SEX_MALE   = 1
local SEX_FEMALE = 2

local TOUR_GUIDE_FOLLOWER_DISTANCE          = 2.0
local TOUR_GUIDE_FOLLOWER_STAND_STILL_TIMER = 3

local RANDOM_FOLLOWER_RESPONSES_M = {
    "TEXT_QST_066_RANDOM_FOLLOWER_RESPONSE_MALE_10",
    "TEXT_QST_066_RANDOM_FOLLOWER_RESPONSE_MALE_20",
    "TEXT_QST_066_RANDOM_FOLLOWER_RESPONSE_MALE_30",
    "TEXT_QST_066_RANDOM_FOLLOWER_RESPONSE_MALE_40",
    "TEXT_QST_066_RANDOM_FOLLOWER_RESPONSE_MALE_50",
}

local RANDOM_FOLLOWER_RESPONSES_F = {
    "TEXT_QST_066_RANDOM_FOLLOWER_RESPONSE_FEMALE_10",
    "TEXT_QST_066_RANDOM_FOLLOWER_RESPONSE_FEMALE_20",
    "TEXT_QST_066_RANDOM_FOLLOWER_RESPONSE_FEMALE_30",
    "TEXT_QST_066_RANDOM_FOLLOWER_RESPONSE_FEMALE_40",
    "TEXT_QST_066_RANDOM_FOLLOWER_RESPONSE_FEMALE_50",
}

local function distanceBetween(a, b)
    if not a or not b then return math.huge end
    local p1 = a:GetPos()
    local p2 = b:GetPos()
    if not p1 or not p2 or not p1.x or not p2.x then return math.huge end
    local dx = p1.x - p2.x
    local dy = p1.y - p2.y
    local dz = p1.z - p2.z
    return math.sqrt(dx * dx + dy * dy + dz * dz)
end

function Init(quest, me)
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    local talkToHeroTimer = quest:RegisterTimer()
    quest:SetTimer(talkToHeroTimer, 0)

    local function cleanup()
        quest:DeregisterTimer(talkToHeroTimer)
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_MEDIUM) do
        if not quest:NewScriptFrame() or not me:IsAlive() then
            cleanup()
            return
        end
    end

    local tourGuide = quest:GetThingWithScriptName("TourGuideGuide")
    if not quest:GetStateBool("TourGuideKilled") and tourGuide and not tourGuide:IsNull() then
        me:FollowThing_NonBlocking(tourGuide, TOUR_GUIDE_FOLLOWER_DISTANCE, true)
    end

    while me:IsAlive()
        and not quest:GetStateBool("TourGuideKilled")
        and not quest:GetStateBool("TourFinished") do
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") and (quest:GetTimer(talkToHeroTimer) or 0) == 0 then
            me:ClearCommands_NonBlocking()

            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)

                local idx = math.random(1, 5)
                local sex = quest:EntityGetSex(me)
                local speechText = nil
                if sex == SEX_MALE then
                    speechText = RANDOM_FOLLOWER_RESPONSES_M[idx]
                elseif sex == SEX_FEMALE then
                    speechText = RANDOM_FOLLOWER_RESPONSES_F[idx]
                end

                if speechText then
                    local convoId = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(convoId, hero)
                    quest:AddLineToConversation(convoId, speechText, me, hero, false)
                end
            end

            quest:SetTimer(talkToHeroTimer, TOUR_GUIDE_FOLLOWER_STAND_STILL_TIMER)

            tourGuide = quest:GetThingWithScriptName("TourGuideGuide")
            if not quest:GetStateBool("TourGuideKilled") and tourGuide and not tourGuide:IsNull() then
                me:FollowThing_NonBlocking(tourGuide, TOUR_GUIDE_FOLLOWER_DISTANCE, true)
            end
        end

        if not quest:NewScriptFrame() then
            cleanup()
            return
        end
    end

    if not me:IsAlive() then
        cleanup()
        return
    end

    quest:ClearThingHasInformation(me)
    me:ReleaseControl()
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() or not me:IsAlive() then
            cleanup()
            return
        end
    end

    while me:IsPerformingScriptTask() do
        if not quest:NewScriptFrame() or not me:IsAlive() then
            cleanup()
            return
        end
    end

    local tourExit = quest:GetThingWithScriptName("M_TG_ClosingTimeExit")
    if tourExit and not tourExit:IsNull() and quest:IsAlive(tourExit) then
        local exitPos = tourExit:GetPos()
        while distanceBetween(me, tourExit) > 3.0 do
            if not quest:NewScriptFrame() or not me:IsAlive() then
                cleanup()
                return
            end
            if exitPos and exitPos.x then
                me:MoveToPosition_NonBlocking(exitPos, 1.0, ENTITY_MOVE_WALK)
            end
            while me:IsPerformingScriptTask() do
                if not quest:NewScriptFrame() or not me:IsAlive() then
                    cleanup()
                    return
                end
            end
        end
        quest:FadeOutAndKillEntity(me, true, 1.0, true)
    else
        me:ReleaseControl()
        while quest:NewScriptFrame() and me:IsAlive() do
        end
    end

    cleanup()
end
