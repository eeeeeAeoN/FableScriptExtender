-- HTG_Boss.lua
-- Entity script for HTG_Boss in Q_HangingTreeGood
-- Ported from NScript::CQ_HangingTreeGoodScript::CHTG_Boss

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_RUN            = 1

function Main(quest, me)
    local S = HangingTreeGoodState
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while true do
        local hero = quest:GetHero()
        local nearHero = hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 25.0)
        local nearLead = S.Leader and not S.Leader:IsNull() and S.Leader:IsAlive() and quest:IsDistanceBetweenThingsUnder(me, S.Leader, 30.0)
        if nearHero or nearLead or S.HTG_State == 7 then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    local exitMarker = quest:GetThingWithScriptName("HTG_BossExitPoint")
    if exitMarker and not exitMarker:IsNull() and exitMarker:IsAlive() then
        me:MoveToPosition(exitMarker:GetPos(), 0.0, ENTITY_MOVE_RUN, false, true)
        while quest:IsDistanceBetweenThingsOver(me, exitMarker, 2.0) do
            if not me:IsPerformingScriptTask() then
                me:MoveToPosition(exitMarker:GetPos(), 0.0, ENTITY_MOVE_RUN, false, true)
            end
            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end
        me:ReleaseControl()
        quest:RemoveThing(me, false, true)
    else
        -- At ExecutionTree: yield control so FinalRound can commandeer Boss at HIGH priority
        me:ReleaseControl()
        while me:IsAlive() and quest:NewScriptFrame(me) do end
    end
end
