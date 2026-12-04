-- NecropolisEnemy.lua
-- Entity script for NecropolisEnemy in Q_AwakeningTheOracle
-- Ported from NScript::CQ_AwakeningTheOracleScript::CNecropolisEnemy (Main COMDAT-merged)

function Init(quest, me)
    AwakeningTheOracleState.TotalSpawnedCreaturesAlive = AwakeningTheOracleState.TotalSpawnedCreaturesAlive + 1
end

function Main(quest, me)
    local S = AwakeningTheOracleState
    if not me:IsAlive() then
        S.TotalSpawnedCreaturesAlive = S.TotalSpawnedCreaturesAlive - 1
        return
    end
    if not quest:NewScriptFrame(me) then
        S.TotalSpawnedCreaturesAlive = S.TotalSpawnedCreaturesAlive - 1
        return
    end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
    end

    while me:IsAlive() do
        if not quest:NewScriptFrame(me) then break end
    end

    S.TotalSpawnedCreaturesAlive = S.TotalSpawnedCreaturesAlive - 1
end
