-- AT_Phase3Guard entity script (ported from NScript::CQ_AmbushTradersScript::CAT_Phase3Guard)

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_RUN            = 1
local ESSG_WANDER_NEAR           = 4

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
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then CheckDeathCount(quest, me, defName); return end

    quest:SetWanderCentrePoint(me, me:GetPos())
    quest:SetWanderMinDistance(me, 0.0)
    quest:SetWanderMaxDistance(me, C.Phase2GuardWanderDist)
    quest:SetScriptingStateGroup(me, ESSG_WANDER_NEAR)

    local spy = quest:GetThingWithScriptName("AT_ConvoySpy")
    for _, b in ipairs(S.AllBandits) do
        if b and not b:IsNull() and b:IsAlive() and spy and not spy:IsNull() and spy:IsAlive() then
            quest:EntitySetThingAsAllyOfThing(spy, b)
            quest:EntitySetThingAsAllyOfThing(b, spy)
        end
    end

    if spy and not spy:IsNull() and spy:IsAlive() then
        quest:EntitySetThingAsEnemyOfThing(me, spy)
        quest:EntitySetThingAsEnemyOfThing(spy, me)
    end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetThingAsEnemyOfThing(me, hero)
        quest:EntitySetThingAsEnemyOfThing(hero, me)
    end
    quest:MiniMapAddMarker(me, "HUD_ORB_RED_SMALL")

    while not S.QuestFailed and not S.QuestFinished do
        if not me:IsAlive() then CheckDeathCount(quest, me, defName); return end
        if not quest:NewScriptFrame() then return end
    end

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
