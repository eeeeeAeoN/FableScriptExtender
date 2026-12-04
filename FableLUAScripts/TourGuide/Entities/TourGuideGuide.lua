-- TourGuideGuide.lua
-- Entity script for TourGuideGuide in V_TourGuide
-- Port of NScript::CV_TourGuideScript::CTourGuideGuide

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_WALK           = 0

local TOUR_GUIDE_OVERHEAR_DISTANCE = 6.0
local TOUR_GUIDE_TALK_DISTANCE     = 3.0
local TOUR_GUIDE_STAND_STILL_TIMER = 8
local TOUR_GUIDE_TALK_TO_HERO_TIMER = 3

local WAYPOINTS = {
    { marker = "M_TG_LocationStart",         overheard = "TEXT_QST_066_LOCATION_OVERHEARD_START",     requested = "TEXT_QST_066_LOCATION_REQUESTED_START" },
    { marker = "M_TG_LocationTraining",      overheard = "TEXT_QST_066_LOCATION_OVERHEARD_TRAINING",  requested = "TEXT_QST_066_LOCATION_REQUESTED_TRAINING" },
    { marker = "M_TG_LocationServant",       overheard = "TEXT_QST_066_LOCATION_OVERHEARD_SERVANT",   requested = "TEXT_QST_066_LOCATION_REQUESTED_SERVANT" },
    { marker = "M_TG_LocationStatue",        overheard = "TEXT_QST_066_LOCATION_OVERHEARD_STATUE",    requested = "TEXT_QST_066_LOCATION_REQUESTED_STATUE" },
    { marker = "M_TG_LocationBanquet",       overheard = "TEXT_QST_066_LOCATION_OVERHEARD_BANQUET",   requested = "TEXT_QST_066_LOCATION_REQUESTED_BANQUET" },
    { marker = "M_TG_LocationMap",           overheard = "TEXT_QST_066_LOCATION_OVERHEARD_MAP",       requested = "TEXT_QST_066_LOCATION_REQUESTED_MAP" },
    { marker = "M_TG_LocationLibrary",       overheard = "TEXT_QST_066_LOCATION_OVERHEARD_LIBRARY",   requested = "TEXT_QST_066_LOCATION_REQUESTED_LIBRARY" },
    { marker = "M_TG_LocationBar",           overheard = "TEXT_QST_066_LOCATION_OVERHEARD_BAR",       requested = "TEXT_QST_066_LOCATION_REQUESTED_BAR" },
    { marker = "M_TG_LocationStairsOutside", overheard = "TEXT_QST_066_LOCATION_OVERHEARD_STAIRCASE", requested = "TEXT_QST_066_LOCATION_REQUESTED_STAIRCASE" },
    { marker = "M_TG_LocationBalcony",       overheard = "TEXT_QST_066_LOCATION_OVERHEARD_BALCONY",   requested = "TEXT_QST_066_LOCATION_REQUESTED_BALCONY" },
    { marker = "M_TG_LocationDorm1",         overheard = "TEXT_QST_066_LOCATION_OVERHEARD_DORM1",     requested = "TEXT_QST_066_LOCATION_REQUESTED_DORM1" },
    { marker = "M_TG_LocationDorm2",         overheard = "TEXT_QST_066_LOCATION_OVERHEARD_DORM2",     requested = "TEXT_QST_066_LOCATION_REQUESTED_DORM2" },
    { marker = "M_TG_LocationStairsInside",  overheard = "TEXT_QST_066_LOCATION_OVERHEARD_STAIR",     requested = "TEXT_QST_066_LOCATION_REQUESTED_STAIR" },
    { marker = "M_TG_LocationShop",          overheard = "TEXT_QST_066_LOCATION_OVERHEARD_SHOP",      requested = "TEXT_QST_066_LOCATION_REQUESTED_SHOP" },
    { marker = "M_TG_LocationCloisters",     overheard = "TEXT_QST_066_LOCATION_OVERHEARD_CLOISTERS", requested = "TEXT_QST_066_LOCATION_REQUESTED_CLOISTERS" },
    { marker = "M_TG_LocationTomb",          overheard = "TEXT_QST_066_LOCATION_OVERHEARD_TOMB",      requested = "TEXT_QST_066_LOCATION_REQUESTED_TOMB" },
    { marker = "M_TG_LocationMaze",          overheard = "TEXT_QST_066_LOCATION_OVERHEARD_MAZE",      requested = "TEXT_QST_066_LOCATION_REQUESTED_MAZE" },
    { marker = "M_TG_LocationBridge",        overheard = "TEXT_QST_066_LOCATION_OVERHEARD_BRIDGE",    requested = "TEXT_QST_066_LOCATION_REQUESTED_BRIDGE" },
}

local RANDOM_GUIDE_RESPONSES = {
    "TEXT_QST_066_RANDOM_GUIDE_RESPONSE_0",
    "TEXT_QST_066_RANDOM_GUIDE_RESPONSE_1",
    "TEXT_QST_066_RANDOM_GUIDE_RESPONSE_2",
    "TEXT_QST_066_RANDOM_GUIDE_RESPONSE_3",
    "TEXT_QST_066_RANDOM_GUIDE_RESPONSE_4",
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

local function isAliveThing(quest, thing)
    return thing and not thing:IsNull() and quest:IsAlive(thing)
end

local function startOneLineConversation(quest, me, listener, textKey)
    local convoId = quest:AddNewConversation(me, false, false)
    quest:AddPersonToConversation(convoId, listener)
    quest:AddLineToConversation(convoId, textKey, me, listener, false)
end

local function moveToNextWaypoint(quest, me, nextWaypoint)
    if isAliveThing(quest, nextWaypoint) then
        local pos = nextWaypoint:GetPos()
        if pos and pos.x then
            me:MoveToPosition_NonBlocking(pos, 1.0, ENTITY_MOVE_WALK)
        end
        return nextWaypoint
    end

    local count = #WAYPOINTS
    local wptIdx = quest:GetStateInt("WaypointCounter") or 1
    if wptIdx < 1 or wptIdx > count then
        wptIdx = 1
    end

    local resolved = nil
    for _ = 1, count do
        if not quest:NewScriptFrame() then
            return nil
        end
        wptIdx = wptIdx + 1
        if wptIdx > count then
            wptIdx = 1
        end
        local candidate = quest:GetThingWithScriptName(WAYPOINTS[wptIdx].marker)
        if isAliveThing(quest, candidate) then
            resolved = candidate
            break
        end
    end

    quest:SetStateInt("WaypointCounter", wptIdx)
    if resolved then
        local pos = resolved:GetPos()
        if pos and pos.x then
            me:MoveToPosition_NonBlocking(pos, 1.0, ENTITY_MOVE_WALK)
        end
    end
    return resolved
end

local function reacquireHighest(quest, me)
    me:ReleaseControl()
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() or not me:IsAlive() then
            return false
        end
    end
    return true
end

function Init(quest, me)
    quest:SetThingHasInformation(me, false, true, false)

    -- EntitySetPersonalityOverrideByString takes std::shared_ptr<CScriptThing>, not raw CScriptThing*
    local guideShared = quest:GetThingWithScriptName("TourGuideGuide")
    if guideShared and not guideShared:IsNull() then
        quest:EntitySetPersonalityOverrideByString(guideShared, "OPINION_PERSONALITY_PERMANENT_FRIEND")
    end
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() or not me:IsAlive() then
            return
        end
    end

    local standStillTimer = quest:RegisterTimer()
    local talkToHeroTimer = quest:RegisterTimer()
    quest:SetTimer(standStillTimer, 0)
    quest:SetTimer(talkToHeroTimer, 0)

    local function cleanup()
        quest:DeregisterTimer(talkToHeroTimer)
        quest:DeregisterTimer(standStillTimer)
    end

    quest:SetStateBool("Initialise", true)
    quest:SetStateBool("TourGuideKilled", false)
    quest:SetStateInt("WaypointCounter", 1)

    local nextWaypoint = nil
    local lastRandomSpeechIdx = -1

    while me:IsAlive() do
        if quest:GetStateBool("AllFollowersDead") or quest:GetStateBool("TourFinished") then
            quest:ClearThingHasInformation(me)
            if not reacquireHighest(quest, me) then
                cleanup()
                return
            end

            while me:IsPerformingScriptTask() do
                if not quest:NewScriptFrame() or not me:IsAlive() then
                    cleanup()
                    return
                end
            end

            local tourExit = quest:GetThingWithScriptName("M_TG_ClosingTimeExit")
            if isAliveThing(quest, tourExit) then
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
                cleanup()
                return
            else
                me:ReleaseControl()
                while quest:NewScriptFrame() and me:IsAlive() do
                end
                cleanup()
                return
            end
        end

        if quest:GetStateBool("Initialise") then
            if not reacquireHighest(quest, me) then
                cleanup()
                return
            end

            local wptIdx = quest:GetStateInt("WaypointCounter") or 1
            if isAliveThing(quest, nextWaypoint) and wptIdx >= 1 and wptIdx <= #WAYPOINTS then
                nextWaypoint = quest:GetThingWithScriptName(WAYPOINTS[wptIdx].marker)
            else
                nextWaypoint = quest:GetThingWithScriptName("M_TG_LocationStart")
                wptIdx = 1
                quest:SetStateInt("WaypointCounter", wptIdx)
            end

            nextWaypoint = moveToNextWaypoint(quest, me, nextWaypoint)

            if not quest:GetStateBool("SpawnedQuestFinishThread") then
                quest:CreateThread("WatchForNoFollowers")
                quest:SetStateBool("SpawnedQuestFinishThread", true)
            end

            quest:SetStateBool("Initialise", false)
            quest:SetStateBool("GuideSpokenToHeroThisWaypoint", false)
            quest:SetStateBool("OverheardTourGuideThisWaypoint", false)
        end

        if math.random(0, 49) == 0 then
            local randomFollower = quest:GetRandomThingWithScriptName("TourGuideFollower")
            if isAliveThing(quest, randomFollower) then
                quest:EntityForceToLookAtThing(me, randomFollower)
            end
        end

        local hero = quest:GetHero()
        local wptIdx = quest:GetStateInt("WaypointCounter") or 1
        if wptIdx < 1 or wptIdx > #WAYPOINTS then wptIdx = 1 end
        local wpInfo = WAYPOINTS[wptIdx]

        if isAliveThing(quest, hero)
            and distanceBetween(me, hero) < TOUR_GUIDE_OVERHEAR_DISTANCE
            and not quest:GetStateBool("OverheardTourGuideThisWaypoint") then
            if not quest:GetStateBool("TourGuideKilled") then
                local randomFollower = quest:GetRandomThingWithScriptName("TourGuideFollower")
                if isAliveThing(quest, randomFollower) then
                    startOneLineConversation(quest, me, randomFollower, wpInfo.overheard)
                end
            end
            quest:SetStateBool("OverheardTourGuideThisWaypoint", true)
        end

        if isAliveThing(quest, hero) and distanceBetween(me, hero) < TOUR_GUIDE_TALK_DISTANCE then
            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                if not reacquireHighest(quest, me) then
                    cleanup()
                    return
                end
                me:ClearCommands_NonBlocking()
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)

                local speechText
                if quest:GetStateBool("GuideSpokenToHeroThisWaypoint") then
                    local idx
                    repeat
                        idx = math.random(1, #RANDOM_GUIDE_RESPONSES)
                    until idx ~= lastRandomSpeechIdx
                    lastRandomSpeechIdx = idx
                    speechText = RANDOM_GUIDE_RESPONSES[idx]
                else
                    speechText = wpInfo.requested
                    quest:SetStateBool("GuideSpokenToHeroThisWaypoint", true)
                end

                if not quest:GetStateBool("TourGuideKilled") then
                    startOneLineConversation(quest, me, hero, speechText)
                    quest:SetTimer(talkToHeroTimer, TOUR_GUIDE_TALK_TO_HERO_TIMER)
                end

                if not reacquireHighest(quest, me) then
                    cleanup()
                    return
                end
                nextWaypoint = moveToNextWaypoint(quest, me, nextWaypoint)
            end
        end

        if isAliveThing(quest, nextWaypoint) and distanceBetween(me, nextWaypoint) < 2.0 then
            local nearestFollower = quest:GetNearestWithScriptName(me, "TourGuideFollower")
            if isAliveThing(quest, nearestFollower) then
                if not reacquireHighest(quest, me) then
                    cleanup()
                    return
                end
                me:ClearCommands_NonBlocking()
                for _ = 1, 2 do
                    if not quest:NewScriptFrame() or not me:IsAlive() then
                        cleanup()
                        return
                    end
                end
                quest:EntitySetFacingAngleTowardsThing(me, nearestFollower, false)
                for _ = 1, 2 do
                    if not quest:NewScriptFrame() or not me:IsAlive() then
                        cleanup()
                        return
                    end
                end
            end

            quest:SetTimer(standStillTimer, TOUR_GUIDE_STAND_STILL_TIMER)
            while (quest:GetTimer(standStillTimer) or 0) > 0 do
                if not me:IsAlive() then
                    cleanup()
                    return
                end

                if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                    if not reacquireHighest(quest, me) then
                        cleanup()
                        return
                    end
                    me:ClearCommands_NonBlocking()

                    local talkHero = quest:GetHero()
                    if talkHero and not talkHero:IsNull() then
                        quest:EntitySetFacingAngleTowardsThing(me, talkHero, false)
                    end

                    local idx
                    repeat
                        idx = math.random(1, #RANDOM_GUIDE_RESPONSES)
                    until idx ~= lastRandomSpeechIdx
                    lastRandomSpeechIdx = idx

                    if not quest:GetStateBool("TourGuideKilled") and talkHero and not talkHero:IsNull() then
                        startOneLineConversation(quest, me, talkHero, RANDOM_GUIDE_RESPONSES[idx])
                    end
                end

                if not quest:NewScriptFrame() then
                    cleanup()
                    return
                end
            end

            local nextIdx = (quest:GetStateInt("WaypointCounter") or 1) + 1
            if nextIdx > #WAYPOINTS then
                nextIdx = 1
            end
            quest:SetStateInt("WaypointCounter", nextIdx)
            quest:SetStateBool("Initialise", true)
        end

        if not quest:NewScriptFrame() then
            cleanup()
            return
        end
    end

    cleanup()
end
