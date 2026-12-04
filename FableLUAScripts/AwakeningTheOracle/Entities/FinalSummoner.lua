-- FinalSummoner.lua
-- Entity script for FinalSummoner in Q_AwakeningTheOracle
-- Ported from NScript::CQ_AwakeningTheOracleScript::CFinalSummoner (Main COMDAT-merged)

local decremented = false

function Init(quest, me)
    decremented = false
    AwakeningTheOracleState.FinalSummonersAlive = AwakeningTheOracleState.FinalSummonersAlive + 1
end

function OnPredicateFail(quest, me)
    if decremented then return end
    if me:MsgIsKilledBy("") or me:IsDead() or not me:IsAlive() then
        decremented = true
        if AwakeningTheOracleState.FinalSummonersAlive > 0 then
            AwakeningTheOracleState.FinalSummonersAlive = AwakeningTheOracleState.FinalSummonersAlive - 1
        end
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

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
    end

    while me:IsAlive() do
        if not quest:NewScriptFrame(me) then break end
    end

    OnPredicateFail(quest, me)
end
