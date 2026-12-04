-- AC_DummyMoving entity script (ported from NScript::CV_ArcheryCompetitionScript::CAC_DummyMoving)

local CONTEST_WAITING  = 0
local CONTEST_FINISHED = 2
local CONTEST_STARTED  = 3

local DUMMY_SPEED_FAST   = 40
local DUMMY_SPEED_MEDIUM = 60
local DUMMY_SPEED_SLOW   = 80

local SCORE_DUMMY_FRONT  = 3
local SCORE_DUMMY_CENTRE = 4
local SCORE_DUMMY_LEFT   = 5
local SCORE_DUMMY_RIGHT  = 7

local PointsValue = 0
local Steps       = 0

function Init(quest, me)
    PointsValue = 0
    Steps = 0
    local playerRing = quest:GetThingWithScriptName("AC_PlayerRing")
    if playerRing and not playerRing:IsNull() then
        quest:EntitySetFacingAngleTowardsThing(me, playerRing, false)
    end
end

function Main(quest, me)
    local S = ArcheryCompetitionState
    local targetThingName = me:GetDataString()
    local targetThing = quest:GetThingWithScriptName(targetThingName)
    local startPos = me:GetPos()
    local targetPos = (targetThing and not targetThing:IsNull()) and targetThing:GetPos() or startPos

    if targetThingName == "M_AC_DummyTargetCentre" then
        PointsValue = SCORE_DUMMY_CENTRE
        Steps = DUMMY_SPEED_FAST
    elseif targetThingName == "M_AC_DummyTargetRight" then
        PointsValue = SCORE_DUMMY_RIGHT
        Steps = DUMMY_SPEED_MEDIUM
    elseif targetThingName == "M_AC_DummyTargetLeft" then
        PointsValue = SCORE_DUMMY_LEFT
        Steps = DUMMY_SPEED_SLOW
    elseif targetThingName == "M_AC_DummyTargetFront" then
        PointsValue = SCORE_DUMMY_FRONT
        Steps = DUMMY_SPEED_MEDIUM
    end

    if Steps <= 0 then Steps = DUMMY_SPEED_MEDIUM end

    local stepX    = (targetPos.x - startPos.x) / Steps
    local stepY    = (targetPos.y - startPos.y) / Steps
    local revStepX = (startPos.x - targetPos.x) / Steps
    local revStepY = (startPos.y - targetPos.y) / Steps
    local reverse  = false

    if not quest:NewScriptFrame() then return end
    if not quest:NewScriptFrame() then return end

    local count = 0
    local playerRing = quest:GetThingWithScriptName("AC_PlayerRing")

    while true do
        while S.ContestState ~= CONTEST_STARTED do
            if not me:IsAlive() or not quest:NewScriptFrame() then return end
        end

        while S.ContestState ~= CONTEST_FINISHED and S.ContestState ~= CONTEST_WAITING do
            if not quest:NewScriptFrame() then return end

            local pos
            if reverse then
                pos = {
                    x = targetPos.x + count * revStepX,
                    y = targetPos.y + count * revStepY,
                    z = targetPos.z,
                }
            else
                pos = {
                    x = startPos.x + count * stepX,
                    y = startPos.y + count * stepY,
                    z = startPos.z,
                }
            end
            quest:EntityTeleportToPosition(me, pos, 0.0, false, false)

            if playerRing and not playerRing:IsNull() then
                quest:EntitySetFacingAngleTowardsThing(me, playerRing, false)
            end

            local hitPower = me:MsgIsHitByWithProjectileWeapon("SCRIPT_NAME_HERO")
            if hitPower then
                quest:PlaySoundOnThing(quest:GetHero(), "SND_ARROWIMPACT_02")
                S.CalculateScoreForHit(quest, PointsValue, hitPower)
                quest:EntityPlayObjectAnimation(me, "GET_HIT", false)
            end

            count = count + 1
            if count == Steps then
                count = 0
                reverse = not reverse
            end
        end

        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end
end
