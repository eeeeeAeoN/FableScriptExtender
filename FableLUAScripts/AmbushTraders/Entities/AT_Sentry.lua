-- AT_Sentry entity script (ported from NScript::CQ_AmbushTradersScript::CAT_Sentry)

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_RUN            = 1
local ESSG_WANDER_NEAR           = 4

local sentrySeenSpy = false

function OnPersist(quest, me, context)
    sentrySeenSpy = quest:PersistTransferBool(context, "SentrySeenSpy", sentrySeenSpy)
end

function Init(quest, me)
    local S = AmbushTradersState
    local C = AmbushTradersConstants
    quest:SetWanderCentrePoint(me, me:GetPos())
    quest:SetWanderMinDistance(me, 0.0)
    quest:SetWanderMaxDistance(me, C.SentryWanderDist)
    quest:SetScriptingStateGroup(me, ESSG_WANDER_NEAR)

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetThingAsEnemyOfThing(me, hero)
        quest:EntitySetThingAsEnemyOfThing(hero, me)
    end
    for _, b in ipairs(S.AllBandits) do
        if b and not b:IsNull() and b:IsAlive() then
            quest:EntitySetThingAsEnemyOfThing(me, b)
            quest:EntitySetThingAsEnemyOfThing(b, me)
        end
    end
    sentrySeenSpy = false
end

local function CheckDeathCount(quest, me, defName)
    local killer = me:MsgWhoKilledMe()
    if killer and not killer:IsNull() and killer:GetName() == "SCRIPT_NAME_HERO" then
        AmbushTradersState.EntityCountDecrease(quest, defName)
    end
end

function Main(quest, me)
    local S = AmbushTradersState
    local C = AmbushTradersConstants
    local defName = me:GetDefName()
    local spy     = quest:GetThingWithScriptName("AT_ConvoySpy")

    while me:IsAlive() do
        if me:MsgIsHitBy("SCRIPT_NAME_HERO") or me:MsgIsHitByAnyAggressiveSpecialAbilityFrom("SCRIPT_NAME_HERO") then
            S.SentryAttackedByHero = true
        end

        if S.QuestFailed or S.QuestFinished then
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() then CheckDeathCount(quest, me, defName); return end
                if not quest:NewScriptFrame() then return end
            end
            local exitMkr = quest:GetNearestWithDefName(me, "REGION_EXIT_POINT")
            if exitMkr and not exitMkr:IsNull() and exitMkr:IsAlive() then
                me:MoveToPosition(exitMkr:GetPos(), 1.0, ENTITY_MOVE_RUN)
                while not quest:IsDistanceBetweenThingsUnder(me, exitMkr, 2.0) do
                    if not me:IsAlive() then CheckDeathCount(quest, me, defName); me:ReleaseControl(); return end
                    if not quest:NewScriptFrame() then me:ReleaseControl(); return end
                end
                me:ReleaseControl()
                me:FadeOutAndKillEntity(true, 1.0, true)
                return
            end
            me:ReleaseControl()
        end

        local hero = quest:GetHero()
        if S.SentryAttackedByHero or (hero and not hero:IsNull() and quest:CanThingBe_Seen_ByOtherThing(hero, me)) then
            quest:SetScriptingStateGroup(me, 0)
            if not S.SpySeenBySentry and hero and not hero:IsNull() then
                quest:GiveThingBestEnemyTarget(me, hero)
            end
            if hero and not hero:IsNull() then
                quest:SetEntityAsRegionFollowing(hero, me, true)
            end
            me:ReleaseControl()
            while me:IsAlive() do
                if not quest:NewScriptFrame() then return end
            end
            CheckDeathCount(quest, me, defName)
            return
        end

        if spy and not spy:IsNull() and spy:IsAlive()
           and quest:IsDistanceBetweenThingsUnder(me, spy, C.SpySentryProx) and not S.SpySeenBySentry then
            S.SpySeenBySentry = true
            quest:EntitySetAsScared(spy, true)
        end

        if not sentrySeenSpy and S.SpySeenBySentry then
            if spy and not spy:IsNull() and spy:IsAlive() then
                quest:EntitySetThingAsEnemyOfThing(me, spy)
                quest:EntitySetThingAsEnemyOfThing(spy, me)
                quest:GiveThingBestEnemyTarget(me, spy)
            end
            if hero and not hero:IsNull() then
                quest:EntitySetThingAsEnemyOfThing(me, hero)
                quest:EntitySetThingAsEnemyOfThing(hero, me)
            end
            for _, b in ipairs(S.AllBandits) do
                if b and not b:IsNull() and b:IsAlive() and spy and not spy:IsNull() and spy:IsAlive() then
                    quest:EntitySetThingAsAllyOfThing(spy, b)
                    quest:EntitySetThingAsAllyOfThing(b, spy)
                end
            end
            sentrySeenSpy = true
        end

        if not quest:NewScriptFrame() then return end
    end

    CheckDeathCount(quest, me, defName)
end
