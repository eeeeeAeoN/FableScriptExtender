-- TE_BanditLeader.lua
-- Entity script for TE_BanditLeader in Darkwood (TraderEscort)
-- Port of NScript::CQ_TraderEscortScript::CTE_BanditLeader

function Init(quest, me)
end

function Main(quest, me)
    if not quest:NewScriptFrame(me) or not me:IsAlive() then return end

    local hero = quest:GetHero()
    while not (hero and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0)) do
        if not quest:NewScriptFrame(me) or not me:IsAlive() then return end
        hero = quest:GetHero()
    end

    local convID = quest:AddNewConversation(me, false, false)
    quest:AddPersonToConversation(convID, hero)
    quest:AddLineToConversation(convID, "TEXT_QST_067_BANDIT_ATTACK", me, hero, false)

    quest:GiveThingBestEnemyTarget(me, hero)

    while me:IsAlive() do
        if not quest:NewScriptFrame(me) then return end
    end
end
