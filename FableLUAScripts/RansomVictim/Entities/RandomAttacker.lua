-- RandomAttacker.lua
-- Entity script for RandomAttacker in Q_RansomVictim
-- Ported from NScript::CQ_RansomVictimScript::CRandomAttacker

function Main(quest, me)
    local S = RansomVictimState
    if not me:IsAlive() then return end

    local randDistance = math.random(0, 11) + 8
    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, randDistance) then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local hero = quest:GetHero()
    local victim = quest:GetThingWithScriptName("Victim")
    if victim and not victim:IsNull() and victim:IsAlive()
       and math.random(0, 1) == 0
       and me:GetDataString() ~= "HeroOnly" then
        quest:GiveThingBestEnemyTarget(me, victim)
    elseif hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
    end

    while not S.HitByHero(me) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:ClearThingBestEnemyTarget(me)
    hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
    end
end
