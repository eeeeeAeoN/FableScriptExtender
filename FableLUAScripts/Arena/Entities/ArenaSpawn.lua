-- ArenaSpawn.lua
-- Entity script for ArenaSpawn marker in Q_Arena
-- Ported from NScript::CQ_ArenaScript::CArenaSpawn

function Main(quest, me)
    local S = ArenaState
    if not me:IsAlive() then return end

    local idx = tonumber(me:GetDataString()) or 0
    while true do
        if S.ArenaSpawnNeeded[idx] then
            if S.ArenaRound ~= 3 then
                quest:CreateEffectAtPos("SUMMON_ARENA", me:GetPos(), 0.0, false, false)
            end
            S.ArenaSpawnNeeded[idx] = false
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
end
