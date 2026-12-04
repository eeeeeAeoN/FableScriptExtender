-- KickedChicken.lua
-- Entity script for KickedChicken in OakBay
-- Port of NScript::CV_ChickenKickingScript::CKickedChicken

local TWO_PI = 6.283185482025146

local function getPosSafe(thing)
    if thing and not thing:IsNull() then
        local pos = thing:GetPos()
        if pos then
            return pos.x or 0.0, pos.y or 0.0, pos.z or 0.0
        end
    end
    return 0.0, 0.0, 0.0
end

local function normalise2D(dx, dy)
    local lenSq = dx * dx + dy * dy
    if lenSq > 0.0 then
        local invLen = 1.0 / math.sqrt(lenSq)
        return dx * invLen, dy * invLen
    end
    return 0.0, 0.0
end

function Main(quest, me)
    local centreThing = quest:GetThingWithScriptName("ChickenKickingArena")
    local firstDistance = quest:GetDistanceBetweenThings(centreThing, quest:GetThingWithScriptName("FirstLineMarker"))
    local secondDistance = quest:GetDistanceBetweenThings(centreThing, quest:GetThingWithScriptName("SecondLineMarker"))
    local thirdDistance = quest:GetDistanceBetweenThings(centreThing, quest:GetThingWithScriptName("ThirdLineMarker"))
    local fourthDistance = quest:GetDistanceBetweenThings(centreThing, quest:GetThingWithScriptName("FourthLineMarker"))

    -- Preserve C++ marker lookups in case side-effects / existence matter
    quest:GetDistanceBetweenThings(centreThing, quest:GetThingWithScriptName("RearRight"))
    quest:GetDistanceBetweenThings(centreThing, quest:GetThingWithScriptName("MidRight"))
    quest:GetDistanceBetweenThings(centreThing, quest:GetThingWithScriptName("MidRight2"))
    quest:GetDistanceBetweenThings(centreThing, quest:GetThingWithScriptName("FrontRight"))

    local foul0X, foul0Y = getPosSafe(quest:GetThingWithScriptName("FoulLineMarkerA"))
    local foulBX, foulBY = getPosSafe(quest:GetThingWithScriptName("FoulLineMarkerB"))

    quest:SetStateInt("DistanceBand", 0)
    local landingPos = nil

    while true do
        if not quest:NewScriptFrame(me) then return end

        if me:MsgIsKicked() then
            if quest:IsActiveThreadTerminating() then return end
            quest:PlaySoundOnThing(me, "SND_MM_CHICKEN_BUKARK_0" .. tostring(math.random(1, 4)))
        end

        local hero = quest:GetHero()
        local heroX, heroY = getPosSafe(hero)

        landingPos = quest:EntityGetShotStrikePos(me)
        if landingPos then
            break
        end

        local diffX = foulBX - heroX
        local diffY = foulBY - heroY
        local vecAX = foul0X - heroX
        local vecAY = foul0Y - heroY
        local cross = vecAX * diffY - vecAY * diffX
        if cross > 0.0 then
            if quest:IsActiveThreadTerminating() then return end
            quest:SetStateInt("DistanceBand", -1)
            break
        end
    end

    if quest:IsActiveThreadTerminating() then return end

    if quest:GetStateInt("DistanceBand") == 0 and landingPos then
        local centreX, centreY = getPosSafe(centreThing)
        local chickX, chickY = normalise2D((landingPos.x or 0.0) - centreX, (landingPos.y or 0.0) - centreY)

        local scoreMarkers = {
            quest:GetThingWithScriptName("FirstAngleMarker"),
            quest:GetThingWithScriptName("SecondAngleMarker"),
            quest:GetThingWithScriptName("ThirdAngleMarker"),
            quest:GetThingWithScriptName("FourthAngleMarker"),
        }

        local sectorNumber = 1
        quest:SetStateInt("FinalSector", 0)
        local epsSq = 0.000099999997 * 0.000099999997

        for i = 2, #scoreMarkers do
            local cx1, cy1 = getPosSafe(centreThing)
            local m1X, m1Y = getPosSafe(scoreMarkers[i - 1])
            local l1X, l1Y = m1X - cx1, m1Y - cy1

            local cx2, cy2 = getPosSafe(centreThing)
            local m2X, m2Y = getPosSafe(scoreMarkers[i])
            local l2X, l2Y = m2X - cx2, m2Y - cy2

            if (l1Y * l1Y + l1X * l1X) > epsSq and (l2Y * l2Y + l2X * l2X) > epsSq then
                l1X, l1Y = normalise2D(l1X, l1Y)
                l2X, l2Y = normalise2D(l2X, l2Y)

                local dotVal = l2Y * l1Y + l2X * l1X
                if dotVal < -1.0 then
                    dotVal = -1.0
                elseif dotVal > 1.0 then
                    dotVal = 1.0
                end

                local angleTurns = (math.acos(dotVal) / TWO_PI) * 0.5
                local theta = angleTurns * TWO_PI
                local c = math.cos(theta)
                local s = math.sin(theta)
                -- Matches Fable's C3DVector::Rotate around +Z (sub_A55F90):
                -- x' = x*cos(theta) + y*sin(theta), y' = -x*sin(theta) + y*cos(theta)
                local rotX = l1X * c + l1Y * s
                local rotY = -l1X * s + l1Y * c

                local dotMid = rotY * chickY + rotX * chickX
                if dotMid > c then
                    quest:SetStateInt("FinalSector", sectorNumber)
                end
            end

            sectorNumber = sectorNumber + 1
        end

        local distFromCentre = quest:GetDistanceBetweenThingAndPos(centreThing, landingPos)
        if quest:IsActiveThreadTerminating() then return end

        if distFromCentre > fourthDistance then
            quest:SetStateInt("DistanceBand", 4)
        elseif distFromCentre > thirdDistance then
            quest:SetStateInt("DistanceBand", 3)
        elseif distFromCentre > secondDistance then
            quest:SetStateInt("DistanceBand", 2)
        elseif distFromCentre > firstDistance then
            quest:SetStateInt("DistanceBand", 1)
        else
            quest:SetStateInt("DistanceBand", 0)
        end
    end

    if quest:IsActiveThreadTerminating() then return end
    quest:SetStateBool("ChickenLanded", true)
end
