-- PrisonRacer.lua
-- Entity script for PrisonRacer in Q_PrisonRace
-- Ported from NScript::CQ_PrisonRaceScript::CPrisonRacer

local SCRIPT_AI_PRIORITY_HIGHEST    = 5
local ENTITY_MOVE_RUN               = 1
local PRISON_RACER_RUN_SPEED        = 0.35
local PRISON_RACER_SPRINT_SPEED     = 0.50
local PRISON_RACER_SPRINT_MAX_SEC   = 8
local PRISON_RACER_SPRINT_REST_SEC  = 4

local RaceWaypointIndex = 0

function Init(quest, me)
    RaceWaypointIndex = 0
    quest:EntitySetAsKillable(me, false, true)
    quest:EntitySetAllStategroupsEnabled(me, false)
    quest:MiniMapAddMarker(me, "HUD_ORB_GREEN_SMALL")
end

function Main(quest, me)
    local S = PrisonRaceState
    if not me:IsAlive() then return end

    while not S.RaceStarted do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:EntitySetMaxRunningSpeed(me, PRISON_RACER_RUN_SPEED - (S.RacerSpeed * 0.02))
    S.RacerSpeed = S.RacerSpeed + 1

    local warden          = quest:GetThingWithScriptName("PrisonRaceWarden")
    local isSprinting     = false
    local sprintTimer     = quest:RegisterTimer()
    local canSprintTimer  = quest:RegisterTimer()
    quest:SetTimer(canSprintTimer, 5)

    local wayPointMarker    = quest:GetNearestWithScriptName(me, "RaceMarker")
    local speedCheckMarkers = quest:GetAllThingsWithScriptName("WaypointSpeedCheck") or {}

    while true do
        if quest:GetWorldFrame() % 4 == 0 then
            local bestDist = 1000.0
            for _, m in ipairs(speedCheckMarkers) do
                if m and not m:IsNull() and m:IsAlive() then
                    local d = quest:GetDistanceBetweenThings(me, m)
                    if d < bestDist then
                        bestDist = d
                        RaceWaypointIndex = tonumber(m:GetDataString()) or 0
                    end
                end
            end
        end

        if not isSprinting and S.NearestRaceMarker > RaceWaypointIndex then
            isSprinting = true
            quest:SetTimer(sprintTimer, PRISON_RACER_SPRINT_MAX_SEC)
            quest:EntitySetMaxRunningSpeed(me, PRISON_RACER_SPRINT_SPEED - (S.RacerSpeed * 0.02))
            S.MakeRacerComment(quest, me, "SPRINT")
        end

        if isSprinting and quest:GetTimer(sprintTimer) == 0 then
            isSprinting = false
            quest:SetTimer(canSprintTimer, PRISON_RACER_SPRINT_REST_SEC)
            quest:EntitySetMaxRunningSpeed(me, PRISON_RACER_RUN_SPEED - (S.RacerSpeed * 0.02))
            S.MakeRacerComment(quest, me, "SLOW")
        end

        if warden and not warden:IsNull() and warden:IsAlive() and not me:IsPerformingScriptTask() then
            wayPointMarker = quest:GetNearestWithScriptName(me, "RaceMarker")
            local wp = quest:GetNearestWithScriptName(me, "WaypointSpeedCheck")
            if wp and not wp:IsNull() then
                RaceWaypointIndex = tonumber(wp:GetDataString()) or RaceWaypointIndex
            end
            if wayPointMarker and not wayPointMarker:IsNull() and wayPointMarker:IsAlive() then
                me:FollowPreCalculatedRoute(wayPointMarker, ENTITY_MOVE_RUN, false, true)
            end
        end

        if S.HeroWonRace then
            me:ClearCommands()
            while me:IsAlive() and quest:NewScriptFrame(me) do end
            quest:DeregisterTimer(canSprintTimer)
            quest:DeregisterTimer(sprintTimer)
            me:ReleaseControl()
            return
        end

        if warden and not warden:IsNull() and warden:IsAlive()
           and quest:IsDistanceBetweenThingsUnder(warden, me, 5.0) then
            S.RaceEnded = true
        end

        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(canSprintTimer)
            quest:DeregisterTimer(sprintTimer)
            me:ReleaseControl()
            return
        end
    end
end
