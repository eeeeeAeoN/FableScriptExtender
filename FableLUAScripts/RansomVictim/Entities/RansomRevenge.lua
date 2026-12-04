-- RansomRevenge.lua
-- Entity script for RansomRevenge in Q_RansomVictim
-- Ported from NScript::CQ_RansomVictimScript::CRansomRevenge

function Main(quest, me)
    local S = RansomVictimState
    if not me:IsAlive() then return end

    local randDistance = math.random(0, 19) + 10
    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, randDistance) then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local hero = quest:GetHero()
    local victim = quest:GetThingWithScriptName("Victim")
    if victim and not victim:IsNull() and victim:IsAlive() and math.random(0, 1) == 0 then
        quest:GiveThingBestEnemyTarget(me, victim)
        if math.random(0, 2) == 0 and hero and not hero:IsNull() then
            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            quest:AddLineToConversation(cid, "TEXT_QST_B06_ASSASSIN_ON_GOING_FOR_VICTIM", me, hero, false)
        end
    elseif hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
        if math.random(0, 2) == 0 then
            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            quest:AddLineToConversation(cid, "TEXT_QST_B06_ASSASSIN_ON_GOING_FOR_HERO", me, hero, false)
        end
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
