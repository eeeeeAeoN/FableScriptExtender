-- UndeadRisingZombieAttacker entity script (ported from NScript::CQ_UndeadRisingScript::CUndeadRisingZombieAttacker)

local SCRIPT_AI_PRIORITY_HIGH = 3
local predicateHandled = false

function Init(quest, me)
    predicateHandled = false
    local centre = quest:GetThingWithScriptName("UndeadRisingCentre")
    UndeadRisingState.UpdateSpectralState(quest, me, centre)
end

function OnPredicateFail(quest, me)
    if predicateHandled then return end
    predicateHandled = true
    local centre = quest:GetThingWithScriptName("UndeadRisingCentre")
    if centre and not centre:IsNull() and quest:IsDistanceBetweenThingsUnder(me, centre, 6.0) then
        UndeadRisingState.ActivateNextLamp(quest)
    end
end

function Main(quest, me)
    local S = UndeadRisingState
    if not quest:NewScriptFrame() then
        if not me:IsAlive() or me:IsDead() then OnPredicateFail(quest, me) end
        return
    end

    local centre = quest:GetThingWithScriptName("UndeadRisingCentre")
    if not me:IsAlive() then
        OnPredicateFail(quest, me)
        return
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGH) do
        S.UpdateSpectralState(quest, me, centre)
        if not me:IsAlive() then OnPredicateFail(quest, me); return end
        if not quest:NewScriptFrame() then
            if not me:IsAlive() or me:IsDead() then OnPredicateFail(quest, me) end
            return
        end
    end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
    end
    me:ReleaseControl()

    while S.QuestStatus ~= S.STATUS_BOSS_BATTLE do
        S.UpdateSpectralState(quest, me, centre)
        if not me:IsAlive() then
            OnPredicateFail(quest, me)
            return
        end
        if not quest:NewScriptFrame() then
            if not me:IsAlive() or me:IsDead() then OnPredicateFail(quest, me) end
            return
        end
    end

    if me:IsAlive() then
        quest:RemoveThing(me, true, true)
    end
end
