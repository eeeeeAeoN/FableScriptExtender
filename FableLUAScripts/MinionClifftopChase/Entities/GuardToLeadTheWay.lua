-- GuardToLeadTheWay.lua
-- Entity script for GuardToLeadTheWay in Q_MinionClifftopChase
-- Ported from NScript::CQ_MinionClifftopChaseScript::CGuardToLeadTheWay (Init COMDAT-merged with CPrisonRaceWarden::Init)

local SCRIPT_AI_PRIORITY_HIGH = 4
local HealthBarID = 0

function Init(quest, me)
    HealthBarID = 0
    quest:MiniMapAddMarker(me, "HUD_ORB_GREEN_SMALL")
end

function Main(quest, me)
    local S = MinionClifftopChaseState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    quest:EntityAttachToScript(me, S.GetQuestName(quest))

    local hero = quest:GetHero()
    local minionToAttack = (hero and not hero:IsNull()) and quest:GetNearestWithScriptName(hero, "MinionAttackingGuard") or nil
    while not minionToAttack or minionToAttack:IsNull() or not minionToAttack:IsAlive() do
        quest:Pause(0.5)
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
        hero = quest:GetHero()
        minionToAttack = (hero and not hero:IsNull()) and quest:GetNearestWithScriptName(hero, "MinionAttackingGuard") or nil
    end

    if minionToAttack and not minionToAttack:IsNull() and minionToAttack:IsAlive() then
        quest:GiveThingBestEnemyTarget(me, minionToAttack)
        quest:GiveThingBestEnemyTarget(minionToAttack, me)
        while minionToAttack:IsAlive() do
            if me:MsgIsHitBy("") then
                quest:ModifyThingHealth(me, 100.0, false)
            end
            if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
        end
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGH) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    if not S.PointedToPrisonPath then
        hero = quest:GetHero()
        local cid = quest:AddNewConversation(me, false, false)
        if hero and not hero:IsNull() then quest:AddPersonToConversation(cid, hero) end
        quest:AddLineToConversation(cid, "TEXT_QST_045_" .. (me:GetDataString() or "") .. "_HINT_10", me, hero, false)
        S.PointedToPrisonPath = true
    end

    me:ReleaseControl()

    hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntityFollowThing(me, hero, 3.0, true)
        quest:SetEntityAsRegionFollowing(me, hero, true)
    end

    quest:DisplayQuestInfo(true)
    HealthBarID = quest:AddQuestInfoBarHealth(me, { R = 0, G = 255, B = 0, A = 255 }, "HUD_QUEST_ICON_GUARD", 1.0)

    quest:CreateThread("MCC_GuardChatter", { args = { me } })

    while not S.MissionFailed and not S.MissionSucceeded do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    if me:IsAlive() then
        quest:RemoveThing(me, false, true)
    end
end
