-- MC_SpawnPoint.lua
-- Entity script for MC_SpawnPoint in Q_MinionCamp
-- Ported from NScript::CQ_MinionCampScript::CMC_SpawnPoint

function Init(quest, me)
    local S = MinionCampState
    local v = tonumber(me:GetDataString())
    if v == 0 then
        table.insert(S.LeftSpawnPoints, me)
    elseif v == 1 then
        table.insert(S.RightSpawnPoints, me)
    end
end

function Main(quest, me)
    local S = MinionCampState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    while not (S.MinionsSummoned and S.CurrentStage == S.MC_STAGE_TWO) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local activeQuest = S.GetQuestName(quest)
    while S.CurrentStage == S.MC_STAGE_TWO do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end

        if S.ShouldSpawn and S.SpawnPointToSpawn and not S.SpawnPointToSpawn:IsNull()
           and me:IsEqualTo(S.SpawnPointToSpawn) then
            local defName
            if math.random(0, 2) ~= 0 then
                defName = "CREATURE_MINION_CAMP_MINION_DREADWINGS"
            else
                defName = "CREATURE_MINION_CAMP_MINION_WARDOG"
            end
            local minion = quest:CreateCreature(defName, me:GetPos(), "MC_Minion", true)
            if minion and not minion:IsNull() then
                quest:EntityAttachToScript(minion, activeQuest)
            end
            S.ShouldSpawn = false
        end
    end
end
