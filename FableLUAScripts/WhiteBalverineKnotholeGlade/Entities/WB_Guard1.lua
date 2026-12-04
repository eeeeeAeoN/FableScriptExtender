-- WB_Guard1 entity script (ported from NScript::CQ_WhiteBalverineKnotholeGladeScript::CWB_Guard1)

local CUTSCENE_BEHAVIOUR_PAUSED = 1
local ENTITY_MOVE_RUN           = 1
local SCRIPT_AI_PRIORITY_HIGH   = 3

function Main(quest, me)
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGH) do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end

    quest:EntitySetCutsceneBehaviour(me, CUTSCENE_BEHAVIOUR_PAUSED)

    local post = quest:GetThingWithScriptName("WB_Guard1Pos")
    if post and not post:IsNull() then
        me:MoveToPosition(post:GetPos(), 3.0, ENTITY_MOVE_RUN)
        while not quest:IsDistanceBetweenThingsUnder(me, post, 5.0) do
            if not me:IsAlive() or not quest:NewScriptFrame() then
                me:ReleaseControl()
                return
            end
        end
    end

    while not quest:GetMasterGameState("WhiteBalverineFinished") do
        if not me:IsAlive() or not quest:NewScriptFrame() then
            me:ReleaseControl()
            return
        end

        local balv = quest:GetThingWithScriptName("WB_WhiteBalverine")
        local hero = quest:GetHero()
        if balv and not balv:IsNull() and hero and not hero:IsNull()
           and quest:IsDistanceBetweenThingsUnder(me, balv, 30.0) then
            local targetPos = hero:GetPos()
            while quest:GetDistanceBetweenThingAndPos(me, targetPos) > 2.0 do
                if not me:IsAlive() or not quest:NewScriptFrame() then
                    me:ReleaseControl()
                    return
                end
                me:MoveToPosition(targetPos, 0.0, ENTITY_MOVE_RUN)
                while me:IsPerformingScriptTask() do
                    if not me:IsAlive() or not quest:NewScriptFrame() then
                        me:ReleaseControl()
                        return
                    end
                end
            end
        end
    end

    me:ReleaseControl()
    quest:RemoveThing(me, false, true)
end
