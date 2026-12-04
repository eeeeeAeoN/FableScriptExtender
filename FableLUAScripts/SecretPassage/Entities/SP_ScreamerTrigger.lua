-- SP_ScreamerTrigger.lua
-- Entity script for SP_ScreamerTrigger in Q_SecretPassage
-- Ported from NScript::CQ_SecretPassageScript::CSP_ScreamerTrigger

function Main(quest, me)
    if not me:IsAlive() then return end

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(hero, me, 10.0) then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local count = tonumber(me:GetDataString()) or 0
    local hero  = quest:GetHero()
    for _ = 1, count do
        local sp = quest:GetRandomThingWithScriptName("SP_ScreamerSpawnPoint")
        if sp and not sp:IsNull() and sp:IsAlive() then
            local c = quest:CreateCreatureNearby("CREATURE_OK_UNDEAD_SOLDIER_SWORD", sp:GetPos(), 5.0, "EnemySeekingHero")
            if c and not c:IsNull() and c:IsAlive() and hero and not hero:IsNull() then
                quest:GiveThingBestEnemyTarget(c, hero)
            end
        end
    end

    local enemies = quest:GetAllThingsWithScriptName("EnemySeekingHero") or {}
    while SecretPassageState.AnyAlive(enemies) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
end
