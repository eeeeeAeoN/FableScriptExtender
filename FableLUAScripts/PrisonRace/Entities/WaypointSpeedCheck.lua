-- WaypointSpeedCheck.lua
-- Entity script for WaypointSpeedCheck in Q_PrisonRace
-- Ported from NScript::CQ_PrisonRaceScript::CWaypointSpeedCheck

function Main(quest, me)
    local S = PrisonRaceState
    if not me:IsAlive() then return end

    local markerVal = tonumber(me:GetDataString()) or 0
    local isZero    = (me:GetDataString() == "0")

    while true do
        if isZero then
            S.NearestRaceMarkerDistanceToHero = 1000.0
        end
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            local dist = quest:GetDistanceBetweenThings(me, hero)
            if dist < S.NearestRaceMarkerDistanceToHero then
                S.NearestRaceMarkerDistanceToHero = dist
                S.NearestRaceMarker = markerVal
            end
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
end
