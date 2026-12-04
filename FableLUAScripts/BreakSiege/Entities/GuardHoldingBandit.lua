-- GuardHoldingBandit.lua
-- Entity script for GuardHoldingBandit in Q_BreakSiege
-- Ported from NScript::CQ_BreakSiegeScript::CGuardHoldingBandit

local SCRIPT_AI_PRIORITY_HIGHEST = 5

function Init(quest, me)
    me:SetIsPushableByHero(false)
    local khg = quest:GetThingWithScriptName("VILLAGE_KNOTHOLEGLADE")
    if khg and not khg:IsNull() then
        quest:EntityAttachToVillage(me, khg)
    end
end

function Main(quest, me)
    local S = BreakSiegeState
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:ModifyThingHealth(me, 1.0 - quest:GetHealth(me), false)
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)

    local prisoner = quest:GetThingWithScriptName("ImprisonedBanditLeader")
    if prisoner and not prisoner:IsNull() and prisoner:IsAlive() then
        quest:EntitySetThingAsAllyOfThing(me, prisoner)
        quest:EntitySetThingAsAllyOfThing(prisoner, me)
    end

    local prefix = "TEXT_QST_018_" .. me:GetDataString()

    while not S.BanditLeaderFree and not S.EndCutsceneDone do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if me:IsTalkedToByHero() then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, prefix .. "_STAY_BACK", me, hero, false)
            elseif S.HitByHero(me) then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, prefix .. "_ON_HIT", me, hero, false)
                quest:EntitySetThingAsAllyOfThing(me, hero)
                quest:EntitySetThingAsAllyOfThing(hero, me)
            elseif me:MsgExpressionPerformedTo() == "EXPRESSION_FOLLOW" then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, prefix .. "_WONT_FOLLOW", me, hero, false)
            end
        end
        if not me:IsAlive() or me:IsUnconscious() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    quest:EntitySetAsKillable(me, false, true)
    me:ReleaseControl()

    while not S.EndCutsceneDone do
        if not me:IsAlive() or me:IsUnconscious() or not quest:NewScriptFrame(me) then return end
    end
    quest:RemoveThing(me, false, true)
end
