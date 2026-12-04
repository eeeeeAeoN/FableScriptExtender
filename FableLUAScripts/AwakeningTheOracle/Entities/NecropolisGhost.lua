-- NecropolisGhost.lua
-- Entity script for NecropolisGhost in Q_AwakeningTheOracle
-- Ported from NScript::CQ_AwakeningTheOracleScript::CNecropolisGhost

local SEX_MALE      = 1
local MyGraveNumber = 0

function Init(quest, me)
    MyGraveNumber = 0
    quest:EntitySetInFaction(me, "FACTION_NEUTRALS")
end

function OnPersist(quest, me, context)
    MyGraveNumber = quest:PersistTransferInt(context, "MyGraveNumber", MyGraveNumber)
end

function Main(quest, me)
    local S = AwakeningTheOracleState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    S.GraveNumbersGivenOut = S.GraveNumbersGivenOut + 1
    MyGraveNumber = S.GraveNumbersGivenOut

    local diggingPoint = nil
    if #S.DiggingPoints > S.PositionTaken then
        S.PositionTaken = S.PositionTaken + 1
        diggingPoint = S.DiggingPoints[S.PositionTaken]
    end

    local ghostPos = (diggingPoint and not diggingPoint:IsNull()) and quest:GetNearestWithScriptName(diggingPoint, "GhostPos") or nil
    if ghostPos and not ghostPos:IsNull() then
        ghostPos:SetDataString("SpotTaken")
        quest:EntityTeleportToThing(me, ghostPos, false)
    end

    while me:IsAlive() do
        local diggingFlash = quest:RegisterTimer()
        local convDelay    = quest:RegisterTimer()

        while diggingPoint and not diggingPoint:IsNull() and diggingPoint:IsAlive()
              and quest:IsDiggingSpotEnabled(diggingPoint) do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                quest:DeregisterTimer(convDelay)
                quest:DeregisterTimer(diggingFlash)
                return
            end

            if quest:GetTimer(diggingFlash) == 0 then
                quest:CreateEffectAtPos("Ghost_Appear_01", me:GetPos(), 0.0, false, false)
                quest:SetTimer(diggingFlash, 8)
            end

            local hero = quest:GetHero()
            if quest:GetTimer(convDelay) == 0 and hero and not hero:IsNull()
               and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0)
               and MyGraveNumber < 13 then
                quest:CreateEffectAtPos("Ghost_Appear_01", me:GetPos(), 0.0, false, false)
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                local linePrefix = (quest:EntityGetSex(me) == SEX_MALE)
                    and "TEXT_QST_B03_GHOST_MALE_NEAR_GRAVE"
                    or  "TEXT_QST_B03_GHOST_NEAR_GRAVE"
                quest:AddLineToConversation(cid, linePrefix .. MyGraveNumber, me, hero, false)
                quest:SetTimer(convDelay, 16)
            end
        end

        quest:CreateEffectAtPos("Ghost_Appear_01", me:GetPos(), 0.0, false, false)

        if #S.DiggingPoints > 0 then
            local nextDP = S.DiggingPoints[#S.DiggingPoints]
            for _, dp in ipairs(S.DiggingPoints) do
                if dp and not dp:IsNull() and dp:IsAlive() then
                    local gp = quest:GetNearestWithScriptName(dp, "GhostPos")
                    if gp and not gp:IsNull() and (gp:GetDataString() or "") ~= "SpotTaken" then
                        nextDP = dp
                        break
                    end
                end
            end
            diggingPoint = nextDP
            local gp = (diggingPoint and not diggingPoint:IsNull()) and quest:GetNearestWithScriptName(diggingPoint, "GhostPos") or nil
            if gp and not gp:IsNull() and (gp:GetDataString() or "") ~= "SpotTaken" then
                quest:EntityTeleportToThing(me, gp, false)
                gp:SetDataString("SpotTaken")
                S.GraveNumbersGivenOut = S.GraveNumbersGivenOut + 1
                MyGraveNumber = S.GraveNumbersGivenOut
                quest:EntitySetFacingAngleTowardsThing(me, diggingPoint, false)
            else
                quest:DeregisterTimer(convDelay)
                quest:DeregisterTimer(diggingFlash)
                quest:RemoveThing(me, false, true)
                return
            end
        else
            quest:DeregisterTimer(convDelay)
            quest:DeregisterTimer(diggingFlash)
            quest:RemoveThing(me, false, true)
            return
        end

        quest:DeregisterTimer(convDelay)
        quest:DeregisterTimer(diggingFlash)
        if not quest:NewScriptFrame(me) then return end
    end
end
