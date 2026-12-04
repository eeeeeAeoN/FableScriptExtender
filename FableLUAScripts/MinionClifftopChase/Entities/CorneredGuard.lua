-- CorneredGuard.lua
-- Entity script for CorneredGuard in Q_MinionClifftopChase
-- Ported from NScript::CQ_MinionClifftopChaseScript::CCorneredGuard (Init COMDAT-merged with CBalverineFightingGuard::Init)

local AskedForHerosHelp = false
local HealthBarID = 0

function Init(quest, me)
    AskedForHerosHelp = false
    HealthBarID = 0
    quest:MiniMapAddMarker(me, "HUD_ORB_GREEN_SMALL")
end

function Main(quest, me)
    local S = MinionClifftopChaseState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    local hero = quest:GetHero()
    local minionAttacking = (hero and not hero:IsNull()) and quest:GetNearestWithScriptName(hero, "MinionAttackingGuard") or nil

    if not AskedForHerosHelp then
        if minionAttacking and not minionAttacking:IsNull() and minionAttacking:IsAlive() then
            quest:GiveThingBestEnemyTarget(me, minionAttacking)
            quest:GiveThingBestEnemyTarget(minionAttacking, me)
        end

        while minionAttacking and not minionAttacking:IsNull() and minionAttacking:IsAlive() do
            hero = quest:GetHero()
            if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0) then
                break
            end
            if not me:IsAlive() or not quest:NewScriptFrame(me) then return end

            if me:MsgIsHitBy("") then
                quest:ModifyThingHealth(me, 100.0, false)
            end
            if minionAttacking:MsgIsHitBy("CorneredGuard") then
                quest:ModifyThingHealth(minionAttacking, 100.0, false)
            end
        end

        quest:DisplayQuestInfo(true)
        HealthBarID = quest:AddQuestInfoBarHealth(me, { R = 0, G = 255, B = 0, A = 255 }, "HUD_QUEST_ICON_GUARD", 1.0)

        if minionAttacking and not minionAttacking:IsNull() and minionAttacking:IsAlive() then
            local cidHelp = quest:AddNewConversation(me, false, false)
            quest:AddLineToConversation(cidHelp, "TEXT_QST_045_GUARD_CALL_FOR_HELP", me, nil, false)
        end
        AskedForHerosHelp = true

        while minionAttacking and not minionAttacking:IsNull() and minionAttacking:IsAlive() do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
        end

        quest:GiveHeroMorality(S.MCC_SAVED_GUARD_MORALITY)
        local cidThanks = quest:AddNewConversation(me, false, false)
        quest:AddLineToConversation(cidThanks, "TEXT_QST_045_CORNERED_GUARD_THANKS", me, nil, false)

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
