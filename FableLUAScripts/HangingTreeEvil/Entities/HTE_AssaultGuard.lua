-- HTE_AssaultGuard.lua
-- Entity script for HTE_AssaultGuard in Q_HangingTreeEvil
-- Ported from NScript::CQ_HangingTreeEvilScript::CHTE_AssaultGuard

local SCRIPT_AI_PRIORITY_HIGH = 3

function OnTerminated(quest, me)
    if not me:MsgIsKilledBy("") then
        HangingTreeEvilState.CarryOverGuards = HangingTreeEvilState.CarryOverGuards + 1
    end
end

function Main(quest, me)
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGH) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetThingAsEnemyOfThing(me, hero)
    end

    local target = quest:GetNearestWithScriptName(me, "HTE_FreedomFighter")

    while hero and not hero:IsNull()
          and quest:IsDistanceBetweenThingsOver(hero, me, 5.0)
          and target and not target:IsNull() and target:IsAlive()
          and quest:IsDistanceBetweenThingsOver(me, target, 5.0) do
        if not me:IsPerformingScriptTask() then
            me:FollowThing(hero, 1.0, true)
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    me:ClearCommands()
    me:ReleaseControl()

    while target and not target:IsNull() and target:IsAlive() do
        quest:GiveThingBestEnemyTarget(me, target)
        while target:IsAlive() do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
        end
        target = quest:GetRandomThingWithScriptName("HTE_FreedomFighter")
    end

    hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
    end
end
