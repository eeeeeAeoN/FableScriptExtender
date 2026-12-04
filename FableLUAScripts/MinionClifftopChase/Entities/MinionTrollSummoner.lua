-- MinionTrollSummoner.lua
-- Entity script for MinionTrollSummoner in Q_MinionClifftopChase
-- Ported from NScript::CQ_MinionClifftopChaseScript::CMinionTrollSummoner

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_RUN            = 1

function Main(quest, me)
    local S = MinionClifftopChaseState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    if not S.RockTrollAppeared then
        quest:RunCutsceneWithSetup("CS_MINIONCHASE_TROLL", { MINION = me }, nil, false, true, false)
    end
    S.RockTrollAppeared = true

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local runOffPoint = quest:GetThingWithScriptName("M_SummonerRunOffPoint")
    if runOffPoint and not runOffPoint:IsNull() then
        local runOffPos = runOffPoint:GetPos()
        while me:GetDistanceBetweenThingAndPos(runOffPos) > 2.0 do
            me:MoveToPosition(runOffPos, 0.0, ENTITY_MOVE_RUN)
            while me:IsPerformingScriptTask() do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    me:ReleaseControl()
                    return
                end
            end
            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end
    end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetFacingAngleTowardsThing(me, hero, false)
    end

    while true do
        hero = quest:GetHero()
        if me:MsgIsHitBy("") or (hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 10.0)) then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    me:ReleaseControl()

    while me:IsAlive() do
        if not quest:NewScriptFrame(me) then return end
    end
end
