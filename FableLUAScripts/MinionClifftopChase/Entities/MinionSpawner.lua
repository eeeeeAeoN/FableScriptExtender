-- MinionSpawner.lua
-- Entity script for MinionSpawner in Q_MinionClifftopChase
-- Ported from NScript::CQ_MinionClifftopChaseScript::CMinionSpawner

function Main(quest, me)
    local dist = tonumber(me:GetDataString()) or 0
    if dist == 0 then
        dist = 10
    end

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, dist) then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:CreateEffectAtPos("SUMMON_CREATURE_SUMMON_EVIL", me:GetPos(), 0.0, false, false)
    quest:Pause(0.2)

    local minion = quest:CreateCreature("CREATURE_MINION_WARDOG", me:GetPos(), "MinionEscort", true)
    local hero = quest:GetHero()
    if minion and not minion:IsNull() and hero and not hero:IsNull() then
        quest:EntitySetFacingAngleTowardsThing(minion, hero, false)
    end

    quest:RemoveThing(me, false, true)
end
