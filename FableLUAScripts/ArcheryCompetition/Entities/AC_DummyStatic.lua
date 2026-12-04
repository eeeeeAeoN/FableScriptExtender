-- AC_DummyStatic entity script (ported from NScript::CV_ArcheryCompetitionScript::CAC_DummyStatic)

local CONTEST_WAITING  = 0
local CONTEST_FINISHED = 2
local CONTEST_STARTED  = 3

local SCORE_DUMMY_STATIC = 1

local PointsValue = 0

function Init(quest, me)
    PointsValue = 0
    local playerRing = quest:GetThingWithScriptName("AC_PlayerRing")
    if playerRing and not playerRing:IsNull() then
        quest:EntitySetFacingAngleTowardsThing(me, playerRing, false)
    end
end

function Main(quest, me)
    local S = ArcheryCompetitionState
    local initialAngle = me:GetAngleXY()

    if not quest:NewScriptFrame() then return end
    if not quest:NewScriptFrame() then return end

    PointsValue = SCORE_DUMMY_STATIC

    while true do
        while S.ContestState ~= CONTEST_STARTED do
            if not me:IsAlive() or not quest:NewScriptFrame() then return end
        end

        while S.ContestState ~= CONTEST_FINISHED and S.ContestState ~= CONTEST_WAITING do
            if not quest:NewScriptFrame() then return end

            quest:EntitySetFacingAngle(me, initialAngle + 0.25, true)
            if not quest:NewScriptFrame() then return end
            if not quest:NewScriptFrame() then return end
            quest:EntitySetFacingAngle(me, initialAngle, true)

            local hitPower = me:MsgIsHitByWithProjectileWeapon("SCRIPT_NAME_HERO")
            while not hitPower do
                if S.ContestState == CONTEST_FINISHED or S.ContestState == CONTEST_WAITING then
                    break
                end
                if not me:IsAlive() or not quest:NewScriptFrame() then return end
                hitPower = me:MsgIsHitByWithProjectileWeapon("SCRIPT_NAME_HERO")
            end

            if hitPower then
                S.CalculateScoreForHit(quest, PointsValue, hitPower)
                quest:PlaySoundOnThing(quest:GetHero(), "SND_ARROWIMPACT_03")
                quest:EntityPlayObjectAnimation(me, "GET_HIT_SPIN", false)
                quest:EntitySetFacingAngle(me, initialAngle + 0.25, true)
                if not quest:NewScriptFrame() then return end
                if not quest:NewScriptFrame() then return end
                quest:EntitySetFacingAngle(me, initialAngle + 0.5, true)
                quest:Pause(PointsValue * 1.0)
            end
        end

        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end
end
