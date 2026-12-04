-- DW5_Balv.lua
-- Entity script for DW5_Balv and DW5_Bandit in Darkwood (TraderEscort)
-- Port of NScript::CQ_TraderEscortScript::CDW5_Balv / CDW5_Bandit

function Init(quest, me)
end

function Main(quest, me)
    if not quest:NewScriptFrame(me) or not me:IsAlive() then return end

    while not me:IsAwareOfHero() do
        if not quest:NewScriptFrame(me) or not me:IsAlive() then return end
    end

    local hero = quest:GetHero()
    if hero then
        quest:GiveThingBestEnemyTarget(me, hero)
    end

    while me:IsAlive() do
        if not quest:NewScriptFrame(me) then return end
    end
end
