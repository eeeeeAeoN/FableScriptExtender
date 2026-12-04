-- HHUndead entity script (ported from NScript::CV_HauntedHouseScript::CHHUndead)

local RaiseUndeadBarAmount = 0.0
local RecordedDeath        = false

function Init(quest, me)
    RecordedDeath = false
    quest:GiveThingBestEnemyTarget(me, quest:GetHero())
    RaiseUndeadBarAmount = quest:GetHealth(me)
end

function OnPredicateFail(quest, me)
    if RecordedDeath then return end
    if me:MsgIsKilledBy("") or me:IsDead() or not me:IsAlive() then
        RecordedDeath = true
        local S = HauntedHouseState
        local delta = RaiseUndeadBarAmount
        if S.UndeadBar < 50.0 then
            delta = delta * 4.0
        elseif S.UndeadBar < 100.0 then
            delta = delta * 3.0
        elseif S.UndeadBar < 200.0 then
            delta = delta * 2.0
        end
        S.UndeadBar = S.UndeadBar + delta
        S.UndeadAlive = S.UndeadAlive - 1
    end
end

function Main(quest, me)
    if not quest:NewScriptFrame() then
        OnPredicateFail(quest, me)
        return
    end

    if HauntedHouseState.CellarDoorOpen then
        quest:RemoveThing(me, true, true)
    end

    while me:IsAlive() do
        if not quest:NewScriptFrame() then break end
    end

    OnPredicateFail(quest, me)
end
