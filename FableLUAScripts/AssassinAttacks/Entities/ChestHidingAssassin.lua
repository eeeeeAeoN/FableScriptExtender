-- ChestHidingAssassin entity script (ported from NScript::CV_AssassinAttacksScript::CChestHidingAssassin)

local Screamed = false

function Init(quest, me)
    Screamed = false
    quest:EntityAttachToScript(me, quest:GetActiveQuestName())
    table.insert(AssassinAttacksState.WatchAssassinQueue, me)
    quest:CreateThread("WatchForAssassinDead")
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    if not Screamed then
        Screamed = true
        while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not me:IsAlive() or not quest:NewScriptFrame() then return end
        end

        me:PlayCombatAnimation_NonBlocking("SCRIPT_JUMP_FROM_CHEST", false)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame() then return end
        end
        me:ReleaseControl()
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGH) do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end

    local hero = quest:GetHero()
    quest:EntitySetThingAsEnemyOfThing(me, hero)
    me:FollowThing_NonBlocking(hero, 1.0, true)

    while me:IsAlive() and quest:NewScriptFrame() do
    end
end
