-- HTG_FreedomFighter.lua
-- Entity script for HTG_FreedomFighter in Q_HangingTreeGood
-- Ported from NScript::CQ_HangingTreeGoodScript::CHTG_FreedomFighter

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_RUN            = 1

function Main(quest, me)
    local S = HangingTreeGoodState
    if not me:IsAlive() then return end

    local nowAttackingHero = false
    while not S.BanditsFlee and not nowAttackingHero do
        local targeted = quest:GetHeroTargetedThing()
        if targeted and not targeted:IsNull() and targeted:IsEqualTo(me) then
            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                quest:GiveThingBestEnemyTarget(me, hero)
            end
            nowAttackingHero = true
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while not S.BanditsFlee do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local exitPt = quest:GetNearestWithDefName(me, "REGION_EXIT_POINT")
    if exitPt and not exitPt:IsNull() and exitPt:IsAlive() then
        me:MoveToPosition(exitPt:GetPos(), 0.0, ENTITY_MOVE_RUN, false, true)
        while quest:IsDistanceBetweenThingsOver(me, exitPt, 2.0) do
            if not me:IsPerformingScriptTask() then
                me:MoveToPosition(exitPt:GetPos(), 0.0, ENTITY_MOVE_RUN, false, true)
            end
            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end
    end

    me:FadeOutAndKillEntity(true, 0.5, true)
    me:ReleaseControl()
end
