-- AT_Phase1Archer entity script (ported from NScript::CQ_AmbushTradersScript::CAT_Phase1Archer)

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_RUN            = 1

function Init(quest, me)
    local S    = AmbushTradersState
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetThingAsEnemyOfThing(me, hero)
        quest:EntitySetThingAsEnemyOfThing(hero, me)
        quest:EntitySetAsAwareOfThing(me, hero)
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
    local defName = me:GetDefName()

    while me:IsAlive() do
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

    CheckDeathCount(quest, me, defName)
end
