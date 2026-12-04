-- AT_Phase1Guard entity script (ported from NScript::CQ_AmbushTradersScript::CAT_Phase1Guard)

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_WALK           = 0
local ENTITY_MOVE_RUN            = 1
local ESSG_WANDER_NEAR           = 4

function Init(quest, me)
    local S    = AmbushTradersState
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

    local walkToMkr = quest:GetThingWithScriptName(me:GetDataString())
    if walkToMkr and not walkToMkr:IsNull() and walkToMkr:IsAlive() then
        while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not me:IsAlive() then CheckDeathCount(quest, me, defName); return end
            if not quest:NewScriptFrame() then return end
        end
        me:MoveToPosition(walkToMkr:GetPos(), 1.0, ENTITY_MOVE_WALK)
        while not quest:IsDistanceBetweenThingsUnder(me, walkToMkr, 2.0) do
            if not me:IsAlive() then CheckDeathCount(quest, me, defName); me:ReleaseControl(); return end
            if not quest:NewScriptFrame() then me:ReleaseControl(); return end
        end
        local lookAtMkr = quest:GetThingWithScriptName("M_AT_ConvoyExitCSTrigger")
        if lookAtMkr and not lookAtMkr:IsNull() and lookAtMkr:IsAlive() then
            quest:EntityForceToLookAtThing(me, lookAtMkr)
        end
        me:ReleaseControl()
    end

    quest:SetWanderCentrePoint(me, me:GetPos())
    quest:SetWanderMinDistance(me, 0.0)
    quest:SetWanderMaxDistance(me, C.Phase1GuardWanderDist)
    quest:SetScriptingStateGroup(me, ESSG_WANDER_NEAR)

    while me:IsAlive() do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:CanThingBe_Seen_ByOtherThing(hero, me) then
            quest:SetScriptingStateGroup(me, 0)
            quest:GiveThingBestEnemyTarget(me, hero)
            break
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
        if not quest:NewScriptFrame() then return end
    end

    while me:IsAlive() do
        if not quest:NewScriptFrame() then return end
    end
    CheckDeathCount(quest, me, defName)
end
