-- ScorpionHome.lua
-- Entity script for the ScorpionHome marker in Guild Woods (Q_GuildTrainingWoodsDeparture.c)
-- Functional parity port of NScript::CQ_GuildTrainingWoodsDepartureScript::CScorpionHome

local TOTAL_BEETLES = 15 -- GUI_DepartureBeetles from main.def line 2371 (pGlobalScriptDef.Object[144].ResourceList)

function Init(quest, me)
    quest:Log("ScorpionHome: Init() started.")

    -- Reset non-persistent state variables (Rule 6)
    quest:SetStateInt("DepartureScorpionsLeft", TOTAL_BEETLES)
    quest:SetStateInt("DepartureFlourishHint", 0)

    quest:Log("ScorpionHome: Init() completed.")
end

function Main(quest, me)
    quest:Log("ScorpionHome: Main() started.")

    -- Wait until DepartureMissionPoint == 1 (triggered by DoMission in quest script)
    while quest:GetStateInt("DepartureMissionPoint") ~= 1 do
        if not quest:NewScriptFrame(me) then
            return
        end
    end

    quest:Log("ScorpionHome: DepartureMissionPoint is 1. Starting beetle spawning...")

    -- Setup HUD quest info counter for beetles
    local guiCounter = quest:AddQuestInfoCounter("HUD_BEETLE_ICON", TOTAL_BEETLES, 1.0)
    quest:DisplayQuestInfo(true)

    -- Rule 3: Cache hero outside loop to prevent memory leak
    local hero = quest:GetHero()

    while quest:GetStateInt("DepartureMissionPoint") == 1 do
        if not quest:NewScriptFrame(me) then
            break
        end

        local allScorpions = quest:GetAllThingsWithScriptName("GuildScorpions")
        local numAlive = allScorpions and #allScorpions or 0
        local scorpionsLeft = quest:GetStateInt("DepartureScorpionsLeft") or 0

        -- Update HUD counter: beetlesKilled = (TOTAL_BEETLES - scorpionsLeft) - numAlive
        local beetlesKilled = (TOTAL_BEETLES - scorpionsLeft) - numAlive
        quest:UpdateQuestInfoCounter(guiCounter, beetlesKilled, -1)

        -- Keep up to 3 scorpions alive concurrently (lines 621-662)
        if numAlive < 3 then
            if scorpionsLeft <= 0 then
                if numAlive == 0 then
                    -- All 15 beetles defeated
                    quest:Log("ScorpionHome: All 15 beetles defeated! Setting DepartureMissionPoint = 2.")
                    quest:SetStateInt("DepartureMissionPoint", 2)
                    quest:SetQuestCardObjective("Q_GuildTraining", "TEXT_QUEST_GUILD_TRAINING_OBJECTIVE_12", "", "")
                    break
                end
            else
                -- Spawn another beetle at furthest spawn point relative to hero (lines 671-725)
                local spawnPoint = quest:GetFurthestWithScriptName(hero, "ScorpionSpawn")
                if spawnPoint and spawnPoint:IsAlive() then
                    local spawnPos = spawnPoint:GetPos()
                    local beetle = quest:CreateCreature("CREATURE_GUILD_STAG_BEETLE", spawnPos, "GuildScorpions")
                    if beetle and beetle:IsAlive() then
                        beetle:SetToKillOnLevelUnload(false)
                        quest:EntityAttachToScript(beetle, "Q_GuildTrainingWoodsDeparture")
                        scorpionsLeft = scorpionsLeft - 1
                        quest:SetStateInt("DepartureScorpionsLeft", scorpionsLeft)
                        quest:Log("ScorpionHome: Spawned stag beetle. Beetles left to spawn: " .. tostring(scorpionsLeft))
                    end
                end
            end
        end
    end

    -- Cleanup HUD counter and quest info
    quest:RemoveQuestInfoElement(guiCounter)
    quest:DisplayQuestInfo(false)
    quest:Log("ScorpionHome: Main() finished.")
end
