-- UndeadRisingBoss entity script (ported from NScript::CQ_UndeadRisingScript::CUndeadRisingBoss)

function Main(quest, me)
    local S = UndeadRisingState

    while S.QuestStatus ~= S.STATUS_BOSS_BATTLE do
        if not quest:NewScriptFrame() then return end
    end

    local zombieBoss = quest:CreateCreature("CREATURE_OK_UNDEAD_LIEUTENANT", me:GetPos(), "UndeadRisingZombieAttackerBoss")
    if zombieBoss and not zombieBoss:IsNull() then
        quest:MiniMapAddMarker(zombieBoss, "HUD_ORB_QUEST_CORE")
        quest:EntitySetAlpha(zombieBoss, 0.0, true)

        while zombieBoss:IsAlive() do
            if not quest:NewScriptFrame() then return end
            if quest:IsDistanceBetweenThingsUnder(me, zombieBoss, 0.5) then
                quest:ModifyThingHealth(zombieBoss, 0.5, false)
                quest:Pause(1.0)
            end
        end
    end

    quest:Pause(1.0)
    S.NumberOfBossKills = S.NumberOfBossKills + 1

    -- Maintain the large circle light across level reloads
    while true do
        local dyingEffect = quest:CreateEffectAtPos("GRAVEYARD_CIRCLE_LIGHT_LARGE", me:GetPos(), 0.0, false, false)
        while dyingEffect and not dyingEffect:IsNull() and dyingEffect:IsAlive() do
            if not quest:NewScriptFrame() then return end
        end
        while not dyingEffect or dyingEffect:IsNull() or not dyingEffect:IsAlive() do
            if not quest:NewScriptFrame() then return end
            quest:Pause(3.0)
            dyingEffect = quest:CreateEffectAtPos("GRAVEYARD_CIRCLE_LIGHT_LARGE", me:GetPos(), 0.0, false, false)
        end
        if not quest:NewScriptFrame() then return end
    end
end
