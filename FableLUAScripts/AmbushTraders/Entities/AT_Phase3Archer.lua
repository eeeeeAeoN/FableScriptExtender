-- AT_Phase3Archer entity script (ported from NScript::CQ_AmbushTradersScript::CAT_Phase3Archer)

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_RUN            = 1

local function CheckDeathCount(quest, me, defName)
    local killer = me:MsgWhoKilledMe()
    if killer and not killer:IsNull() and killer:GetName() == "SCRIPT_NAME_HERO" then
        AmbushTradersState.EntityCountDecrease(quest, defName)
    end
end

function Main(quest, me)
    local S = AmbushTradersState
    local defName = me:GetDefName()
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then CheckDeathCount(quest, me, defName); return end

    local spy = quest:GetThingWithScriptName("AT_ConvoySpy")
    for _, b in ipairs(S.AllBandits) do
        if b and not b:IsNull() and b:IsAlive() and spy and not spy:IsNull() and spy:IsAlive() then
            quest:EntitySetThingAsAllyOfThing(spy, b)
            quest:EntitySetThingAsAllyOfThing(b, spy)
        end
    end

    local hero = quest:GetHero()
    if spy and not spy:IsNull() and spy:IsAlive() then
        quest:EntitySetThingAsEnemyOfThing(me, spy)
        quest:EntitySetThingAsEnemyOfThing(spy, me)
        quest:GiveThingBestEnemyTarget(me, spy)
    elseif hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
    end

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
