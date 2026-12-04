-- BalverineFightingGuard.lua
-- Entity script for BalverineFightingGuard in Q_MinionClifftopChase
-- Ported from NScript::CQ_MinionClifftopChaseScript::CBalverineFightingGuard

local ExplainedAboutSummoning = false
local HealthBarID = 0

function Init(quest, me)
    ExplainedAboutSummoning = false
    HealthBarID = 0
    quest:MiniMapAddMarker(me, "HUD_ORB_GREEN_SMALL")
end

function OnInterrupted(quest, me)
    local cid = quest:AddNewConversation(me, false, false)
    quest:AddLineToConversation(cid, "TEXT_QST_045_GUARD_ATTACK", me, nil, false)
end

function Main(quest, me)
    local S = MinionClifftopChaseState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    local hero = quest:GetHero()
    local minionToAttack = (hero and not hero:IsNull()) and quest:GetNearestWithScriptName(hero, "MinionAttackingGuard") or nil

    if not ExplainedAboutSummoning then
        if minionToAttack and not minionToAttack:IsNull() and minionToAttack:IsAlive() then
            quest:GiveThingBestEnemyTarget(me, minionToAttack)
            quest:GiveThingBestEnemyTarget(minionToAttack, me)
        end

        while not S.QuestStartScreened do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
        end
        if not quest:NewScriptFrame(me) then return end

        quest:DisplayQuestInfo(true)
        HealthBarID = quest:AddQuestInfoBarHealth(me, { R = 0, G = 255, B = 0, A = 255 }, "HUD_QUEST_ICON_GUARD", 1.0)

        while true do
            hero = quest:GetHero()
            if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, S.MCC_GUARD_TALKING_DISTANCE) then
                break
            end
            if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
        end

        local cid = quest:AddNewConversation(me, false, false)
        quest:AddLineToConversation(cid, "TEXT_QST_045_GUARD_SO_POWERFUL", me, nil, false)
        ExplainedAboutSummoning = true

        while minionToAttack and not minionToAttack:IsNull() and minionToAttack:IsAlive() do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
        end

        quest:GiveHeroMorality(S.MCC_SAVED_GUARD_MORALITY)
        local cidThanks = quest:AddNewConversation(me, false, false)
        quest:AddLineToConversation(cidThanks, "TEXT_QST_045_GUARD_THANKS", me, nil, false)

        hero = quest:GetHero()
        if hero and not hero:IsNull() then
            quest:EntityFollowThing(me, hero, 3.0, true)
            quest:SetEntityAsRegionFollowing(me, hero, true)
        end
    end

    quest:CreateThread("MCC_GuardChatter", { args = { me } })

    while not S.MissionFailed and not S.MissionSucceeded do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    if me:IsAlive() then
        quest:RemoveThing(me, false, true)
    end
end
