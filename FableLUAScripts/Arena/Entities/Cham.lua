-- Cham.lua
-- Entity script for Cham in Q_Arena
-- Ported from NScript::CQ_ArenaScript::CCham

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_RUN            = 1

function Init(quest, me)
    quest:EntitySetOpinionReactionsEnabled(me, false)
    quest:EntitySetDeedReactionsEnabled(me, false)
end

function Main(quest, me)
    local S = ArenaState
    if not me:IsAlive() then return end

    quest:EntityUnsetAsOpinionSource(me)
    quest:EntitySetInFaction(me, "FACTION_HERO")
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)

    while not S.ChamLeaving do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local doorMarker = quest:GetThingWithScriptName("GuardingDoorMarkerLeft")
    if doorMarker and not doorMarker:IsNull() and doorMarker:IsAlive() then
        me:MoveToPosition(doorMarker:GetPos(), 1.0, ENTITY_MOVE_RUN, false, true)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end
    end

    me:ReleaseControl()
    quest:RemoveThing(me, false, true)
end
