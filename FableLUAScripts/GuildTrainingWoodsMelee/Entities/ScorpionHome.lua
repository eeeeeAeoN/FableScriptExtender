-- ScorpionHome.lua
-- Entity script for the ScorpionHome marker in Guild Woods (Q_GuildTrainingWoodsMelee.c)
-- Functional parity port of NScript::CQ_GuildTrainingWoodsMeleeScript::CScorpionHome

local TOTAL_BEETLES = 10 -- GUI_MeleeBeetles from main.def line 2372 (pGlobalScriptDef.Object[144].PrevResource)

function Init(quest, me)
    quest:Log("[ScorpionHome:Init] Started!")

    quest:SetStateInt("ScorpionsLeft", TOTAL_BEETLES)
    quest:SetStateInt("FlourishHint", 0)
    quest:Log(string.format("[ScorpionHome:Init] Completed! ScorpionsLeft set to %d, FlourishHint set to 0.", TOTAL_BEETLES))
end

function OnPersist(quest, context)
    quest:Log("[ScorpionHome:OnPersist] Triggered.")
    quest:Log("[ScorpionHome:OnPersist] Completed.")
end

function Main(quest, me)
    quest:Log("[ScorpionHome:Main] Started! me = " .. tostring(me))

    -- Setup HUD quest info counter for beetles
    quest:Log("[ScorpionHome:Main] Adding quest info counter HUD_BEETLE_ICON...")
    local guiCounter = quest:AddQuestInfoCounter("HUD_BEETLE_ICON", TOTAL_BEETLES, 1.0)
    quest:DisplayQuestInfo(true)
    quest:Log("[ScorpionHome:Main] Quest info counter added, display set to true.")

    -- Register stick reminder timer (initial delay 5 seconds)
    local stickTimer = quest:RegisterTimer()
    quest:SetTimer(stickTimer, 5)
    quest:Log(string.format("[ScorpionHome:Main] Registered stick reminder timer ID: %s (5s)", tostring(stickTimer)))

    -- Wait for level and hero to be fully loaded and alive
    local hero = quest:GetHero()
    while not hero or not hero:IsAlive() do
        if not quest:NewScriptFrame(me) then
            quest:RemoveQuestInfoElement(guiCounter)
            quest:DisplayQuestInfo(false)
            quest:DeregisterTimer(stickTimer)
            return
        end
        hero = quest:GetHero()
    end

    -- Safety yield to let level geometry and markers stabilize
    for i = 1, 3 do
        if not quest:NewScriptFrame(me) then
            quest:RemoveQuestInfoElement(guiCounter)
            quest:DisplayQuestInfo(false)
            quest:DeregisterTimer(stickTimer)
            return
        end
    end

    while quest:GetStateBool("ScorpionsAlive") do
        if not quest:NewScriptFrame(me) then
            break
        end

        if not hero or not hero:IsAlive() then
            hero = quest:GetHero()
        end

        -- Check if player is carrying OBJECT_HERO_STICK; remind every 8s if not carrying
        if not quest:IsPlayerCarryingItemOfType("OBJECT_HERO_STICK") and quest:GetTimer(stickTimer) <= 0 then
            if hero and hero:IsAlive() then
                local convo = quest:AddNewConversation(hero, false, false)
                quest:AddLineToConversation(convo, "TEXT_QST_028_GUILDMASTER_PREMELEE_STICK_REPEAT", hero, hero, false)
                quest:SetTimer(stickTimer, 8)
            end
        end

        -- Query all live scorpions currently in the world
        local allScorpions = quest:GetAllThingsWithScriptName("GuildScorpions")
        local numAlive = allScorpions and #allScorpions or 0
        local scorpionsLeft = quest:GetStateInt("ScorpionsLeft") or 0

        -- Update HUD counter: beetlesKilled = (totalBeetles - scorpionsLeft) - numAlive
        local beetlesKilled = (TOTAL_BEETLES - scorpionsLeft) - numAlive
        quest:UpdateQuestInfoCounter(guiCounter, beetlesKilled, -1)

        -- Keep up to 3 scorpions alive concurrently
        if numAlive < 3 then
            if numAlive == 0 and scorpionsLeft <= 0 then
                -- All beetles have been spawned and killed
                quest:Log("[ScorpionHome:Main] All scorpions killed! Setting ScorpionsAlive=false, MissionOver=true, MasterGameState ScorpionsDestroyed=true.")
                quest:SetStateBool("ScorpionsAlive", false)
                quest:SetStateBool("MissionOver", true)
                quest:SetMasterGameState("ScorpionsDestroyed", true)
                break
            elseif scorpionsLeft > 0 then
                -- Spawn another beetle at furthest spawn point relative to hero
                local spawnPoint = nil
                if hero and hero:IsAlive() then
                    spawnPoint = quest:GetFurthestWithScriptName(hero, "ScorpionSpawn")
                end
                if spawnPoint and spawnPoint:IsAlive() then
                    local spawnPos = spawnPoint:GetPos()
                    quest:Log(string.format("[ScorpionHome:Main] Spawning beetle at (%.2f, %.2f, %.2f)...", spawnPos.x or 0, spawnPos.y or 0, spawnPos.z or 0))
                    local beetle = quest:CreateCreature("CREATURE_GUILD_STAG_BEETLE", spawnPos, "GuildScorpions")
                    if beetle and beetle:IsAlive() then
                        beetle:SetToKillOnLevelUnload(false)
                        quest:EntityAttachToScript(beetle, "Q_GuildTrainingWoodsMelee")
                        scorpionsLeft = scorpionsLeft - 1
                        quest:SetStateInt("ScorpionsLeft", scorpionsLeft)
                        quest:Log(string.format("[ScorpionHome:Main] Spawned beetle. Scorpions left to spawn: %d", scorpionsLeft))
                    else
                        quest:Log("[ScorpionHome:Main] WARNING: CreateCreature failed or returned dead beetle!")
                    end
                else
                    quest:Log("[ScorpionHome:Main] WARNING: Could not find valid 'ScorpionSpawn' marker!")
                end
            end
        end
    end

    -- Cleanup HUD counter and timers
    quest:Log("[ScorpionHome:Main] Exited loop. Cleaning up HUD counter and timer...")
    quest:RemoveQuestInfoElement(guiCounter)
    quest:DisplayQuestInfo(false)
    quest:DeregisterTimer(stickTimer)
    quest:Log("[ScorpionHome:Main] Cleanup completed.")
end
