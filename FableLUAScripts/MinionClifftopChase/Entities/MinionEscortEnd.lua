-- MinionEscortEnd.lua
-- Entity script for MinionEscortEnd in Q_MinionClifftopChase
-- Ported from NScript::CQ_MinionClifftopChaseScript::CMinionEscortEnd

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local CountedKill = false

function OnPredicateFail(quest, me)
    if CountedKill then return end
    if me:MsgIsKilledBy("") or me:IsDead() or not me:IsAlive() then
        CountedKill = true
        local S = MinionClifftopChaseState
        S.CountedGuardingMinions = S.CountedGuardingMinions or {}
        local uid = me.GetUniqueID and me:GetUniqueID() or nil
        if uid and uid ~= 0 then
            if S.CountedGuardingMinions[uid] then return end
            S.CountedGuardingMinions[uid] = true
        end
        S.KilledGuardingMinions = S.KilledGuardingMinions + 1
    end
end

function Main(quest, me)
    if not me:IsAlive() then
        OnPredicateFail(quest, me)
        return
    end
    if not quest:NewScriptFrame(me) then
        OnPredicateFail(quest, me)
        return
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() then OnPredicateFail(quest, me) return end
        if not quest:NewScriptFrame(me) then
            OnPredicateFail(quest, me)
            return
        end
    end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetFacingAngleTowardsThing(me, hero, false)
    end

    while not me:IsAwareOfHero() do
        if not me:IsAlive() then
            me:ReleaseControl()
            OnPredicateFail(quest, me)
            return
        end
        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            OnPredicateFail(quest, me)
            return
        end
    end

    hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
    end
    quest:OpinionSourceSetAsAttentionGrabbing(me, true)
    me:ReleaseControl()

    while me:IsAlive() do
        if not quest:NewScriptFrame(me) then
            OnPredicateFail(quest, me)
            return
        end
    end

    OnPredicateFail(quest, me)
end
