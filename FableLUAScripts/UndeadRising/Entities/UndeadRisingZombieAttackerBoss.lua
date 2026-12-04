-- UndeadRisingZombieAttackerBoss entity script (ported from NScript::CQ_UndeadRisingScript::CUndeadRisingZombieAttackerBoss)

local SCRIPT_AI_PRIORITY_HIGH = 3
local ENTITY_MOVE_WALK        = 0

local initialHealth    = 0.0
local initialPos       = nil
local predicateHandled = false

function Init(quest, me)
    predicateHandled = false
    initialHealth    = quest:GetHealth(me)
    initialPos       = me:GetPos()
end

function OnPredicateFail(quest, me)
    if predicateHandled then return end
    predicateHandled = true
    quest:CreateEffectAtPos("ZOMBIE_BOSS1_DEATH", me:GetPos(), 0.0, false, false)
end

function Main(quest, me)
    local S = UndeadRisingState
    if not quest:NewScriptFrame() then
        if not me:IsAlive() or me:IsDead() then OnPredicateFail(quest, me) end
        return
    end

    while not S.BossCutscenePlayed do
        if not me:IsAlive() then OnPredicateFail(quest, me); return end
        if not quest:NewScriptFrame() then
            if not me:IsAlive() or me:IsDead() then OnPredicateFail(quest, me) end
            return
        end
    end

    local centre = quest:GetThingWithScriptName("UndeadRisingCentre")
    S.UpdateSpectralState(quest, me, centre)

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGH) do
        S.UpdateSpectralState(quest, me, centre)
        if not me:IsAlive() then OnPredicateFail(quest, me); return end
        if not quest:NewScriptFrame() then
            if not me:IsAlive() or me:IsDead() then OnPredicateFail(quest, me) end
            return
        end
    end

    if quest:GetHealth(me) < initialHealth * 0.5 and initialPos then
        me:MoveToPosition(initialPos, 0.0, ENTITY_MOVE_WALK)
        while quest:GetHealth(me) < initialHealth do
            S.UpdateSpectralState(quest, me, centre)
            if not me:IsAlive() then
                OnPredicateFail(quest, me)
                me:ReleaseControl()
                return
            end
            if not quest:NewScriptFrame() then
                if not me:IsAlive() or me:IsDead() then OnPredicateFail(quest, me) end
                me:ReleaseControl()
                return
            end
        end
    end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
    end

    while me:IsAlive() do
        S.UpdateSpectralState(quest, me, centre)
        if not quest:NewScriptFrame() then
            if not me:IsAlive() or me:IsDead() then OnPredicateFail(quest, me) end
            me:ReleaseControl()
            return
        end
    end

    OnPredicateFail(quest, me)
    me:ReleaseControl()
end
