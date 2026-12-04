-- PrisonRaceGuard.lua
-- Entity script for PrisonRaceGuard in Q_PrisonRace
-- Ported from NScript::CQ_PrisonRaceScript::CPrisonRaceGuard

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_RUN            = 1

local DISTANCE_MAP = {
    STANDARD_POINT      = 12,
    CS_POINT            = 16,
    ST_COME_ON          = 10,
    AGGRESSIVE_POINTING = 12,
}

local DistanceToPlayAnim = 12

function Init(quest, me)
    DistanceToPlayAnim = DISTANCE_MAP[me:GetDataString()] or 12
    quest:EntitySetAsKillable(me, false, true)
end

function Main(quest, me)
    local S = PrisonRaceState
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:Pause(1.0)
    local homePos = quest:GetNearestWithScriptName(me, "GuardPosition")
    quest:EntitySheatheWeapons(me, false)
    if homePos and not homePos:IsNull() and homePos:IsAlive() then
        quest:EntityTeleportToThing(me, homePos)
        quest:EntitySetFacingAngle(me, homePos:GetAngleXY(), true)
    end

    local waveTimer = quest:RegisterTimer()
    quest:SetTimer(waveTimer, 0)

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if quest:IsDistanceBetweenThingsUnder(me, hero, DistanceToPlayAnim) and quest:GetTimer(waveTimer) == 0 then
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, "TEXT_QST_055_RACE_TAUNT", me, hero, false)
                me:PlayAnimation(me:GetDataString(), false, false, true)
                while me:IsPerformingScriptTask() do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then
                        quest:DeregisterTimer(waveTimer)
                        me:ReleaseControl()
                        return
                    end
                end
                quest:SetTimer(waveTimer, 10)
            end

            if S.HitByHero(me) then
                me:ReleaseControl()
                quest:GiveThingBestEnemyTarget(me, hero)
                local atkTimer = quest:RegisterTimer()
                quest:SetTimer(atkTimer, 20)
                while quest:GetTimer(atkTimer) > 0 do
                    if S.HitByHero(me) then
                        quest:SetTimer(atkTimer, 20)
                    end
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then
                        quest:DeregisterTimer(atkTimer)
                        quest:DeregisterTimer(waveTimer)
                        return
                    end
                end
                quest:ClearThingBestEnemyTarget(me)
                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then
                        quest:DeregisterTimer(atkTimer)
                        quest:DeregisterTimer(waveTimer)
                        return
                    end
                end
                if homePos and not homePos:IsNull() and homePos:IsAlive() then
                    local hp = homePos:GetPos()
                    while quest:GetDistanceBetweenThingAndPos(me, hp) > 2.0 do
                        me:MoveToPosition(hp, 0.0, ENTITY_MOVE_RUN)
                        while me:IsPerformingScriptTask() do
                            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                                quest:DeregisterTimer(atkTimer)
                                quest:DeregisterTimer(waveTimer)
                                me:ReleaseControl()
                                return
                            end
                        end
                        if not me:IsAlive() or not quest:NewScriptFrame(me) then
                            quest:DeregisterTimer(atkTimer)
                            quest:DeregisterTimer(waveTimer)
                            me:ReleaseControl()
                            return
                        end
                    end
                    quest:EntitySetFacingAngle(me, homePos:GetAngleXY(), false)
                end
                quest:Pause(2.0)
                quest:DeregisterTimer(atkTimer)
            end
        end

        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(waveTimer)
            me:ReleaseControl()
            return
        end
    end
end
