-- HTG_AmbushPointBackup.lua
-- Entity script for HTG_AmbushPointBackup in Q_HangingTreeGood
-- Ported from NScript::CQ_HangingTreeGoodScript::CHTG_AmbushPointBackup

function Main(quest, me)
    local S = HangingTreeGoodState
    if not me:IsAlive() then return end

    while true do
        local leader = S.Leader
        if leader and not leader:IsNull() and leader:IsAlive()
           and quest:IsDistanceBetweenThingsUnder(me, leader, 5.0) then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local spawnPoint  = quest:GetNearestWithScriptName(me, "HTG_AmbushPointCond")
    local spawnPoint2 = (spawnPoint and not spawnPoint:IsNull())
        and quest:GetNearestWithScriptName(spawnPoint, "HTG_AmbushPointCond") or nil

    local spawned = false
    while not spawned do
        if spawnPoint and not spawnPoint:IsNull() and spawnPoint:IsAlive() then
            if quest:IsCameraPosOnScreen(spawnPoint:GetPos()) then
                spawnPoint, spawnPoint2 = spawnPoint2, spawnPoint
            else
                S.SpawnEnemies(quest, spawnPoint:GetPos(), spawnPoint:GetDataString(), 4)
                spawned = true
                quest:RemoveThing(spawnPoint, false, true)
                if spawnPoint2 and not spawnPoint2:IsNull() and spawnPoint2:IsAlive() then
                    quest:RemoveThing(spawnPoint2, false, true)
                end
            end
        else
            break
        end
        quest:Pause(1.0)
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
end
