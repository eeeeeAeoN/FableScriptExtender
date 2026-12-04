-- DarkwoodBalverineTrader.lua
-- Entity script for transformed balverine trader in Darkwood (TraderEscort)
-- Port of NScript::CQ_TraderEscortScript::CDarkwoodBalverineTrader

function Init(quest, me)
end

function Main(quest, me)
    if not quest:NewScriptFrame(me) or not me:IsAlive() then return end

    local hero = quest:GetHero()
    if hero then
        quest:GiveThingBestEnemyTarget(me, hero)
    end

    while me:IsAlive() do
        if not quest:NewScriptFrame(me) then return end
    end
end
