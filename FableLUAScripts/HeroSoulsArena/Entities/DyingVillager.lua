-- DyingVillager.lua
-- Entity script for DyingVillager in Q_HeroSoulsArena
-- Ported from NScript::CQ_HeroSoulsArenaScript::CDyingVillager (Init COMDAT-merged)

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local PlayedOnce                 = false

function Init(quest, me)
    PlayedOnce = false
end

function OnPersist(quest, me, context)
    PlayedOnce = quest:PersistTransferBool(context, "PlayedOnce", PlayedOnce)
end

function Main(quest, me)
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    if PlayedOnce then
        quest:RemoveThing(me, false, true)
        return
    end

    quest:AddCreatureScriptedMode(me, "MORTALLY_WOUNDED")
    me:SetFriendsWithEverythingFlag(true)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:EntitySetAsKillable(me, false, false)
    quest:SetIsPushableByHero(me, false)
    quest:SetIsThingForcePushable(me, false)
    quest:EntitySetAsAllowedToFollowHero(me, false)

    me:PlayLoopingAnimation("CS_VILLAGER_DYING_CYCLE", -1, false, false)
    quest:EntitySetTargetable(me, false)
    quest:EntitySetAsRespondToHit(me, false)

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 18.0) then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    local hero = quest:GetHero()
    local cid = quest:AddNewConversation(me, false, false)
    if hero and not hero:IsNull() then
        quest:AddPersonToConversation(cid, hero)
    end
    quest:AddLineToConversation(cid, "TEXT_QST_B04_DYINGVILLAGER_COMMENT_10", me, hero, false)
    while quest:IsConversationActive(cid) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    me:PlayAnimation("VILLAGER_MALE_DYING", true, true, false)
    PlayedOnce = true

    while me:IsAlive() and quest:NewScriptFrame(me) do
    end
    me:ReleaseControl()
end
