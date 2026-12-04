-- HTE_Audience.lua
-- Entity script for HTE_Audience in Q_HangingTreeEvil
-- Ported from NScript::CQ_HangingTreeEvilScript::CHTE_Audience

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_RUN            = 1

function Main(quest, me)
    local S = HangingTreeEvilState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while S.HTE_State ~= 6 do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end
    me:ReleaseControl()

    while not S.AudienceLeggit do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local myExit = quest:GetThingWithScriptName("HTE_PartySpawnPoint")
    while true do
        if myExit and not myExit:IsNull() and myExit:IsAlive() then
            if not me:IsPerformingScriptTask() then
                me:MoveToPosition(myExit:GetPos(), 0.0, ENTITY_MOVE_RUN, false, true)
            end
            if quest:IsDistanceBetweenThingsUnder(me, myExit, 4.0) then
                me:ReleaseControl()
                quest:RemoveThing(me, false, true)
                return
            end
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end
end
