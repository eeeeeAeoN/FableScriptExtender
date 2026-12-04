-- V_RandomPopulationSim quest script (ported from NScript::CV_RandomPopulationSimScript)

-- Population type indices (0 = Villagers, 1 = Guards, 2 = Bandits)
local PT_VILLAGERS = 0
local PT_GUARDS    = 1
local PT_BANDITS   = 2

-- Extracted verbatim from CompiledDefs/script.bin (CRegionScriptDef records)
local REGION_MAX_POP = {
    REGION_LOOKOUT_POINT      = { [0] = 0, [1] = 0, [2] = 0 },
    REGION_GREATWOOD          = { [0] = 6, [1] = 4, [2] = 0 },
    REGION_GREATWOODLAKE      = { [0] = 4, [1] = 3, [2] = 0 },
    REGION_GREATWOODENTRANCE  = { [0] = 3, [1] = 2, [2] = 0 },
    REGION_DARKWOOD1          = { [0] = 3, [1] = 2, [2] = 0 },
    REGION_DARKWOOD2          = { [0] = 5, [1] = 2, [2] = 0 },
    REGION_DARKWOOD3          = { [0] = 5, [1] = 2, [2] = 0 },
    REGION_DARKWOOD5          = { [0] = 6, [1] = 3, [2] = 0 },
    REGION_DARKWOOD6          = { [0] = 4, [1] = 2, [2] = 0 },
    REGION_WITCHWOOD2         = { [0] = 6, [1] = 3, [2] = 0 },
    REGION_WITCHWOOD4         = { [0] = 6, [1] = 3, [2] = 0 },
    REGION_BANDITCAMPENTRANCE = { [0] = 0, [1] = 0, [2] = 0 },
    REGION_HOBBECAVE          = { [0] = 0, [1] = 0, [2] = 0 },
}

local REGION_INDEX_MAP = {
    GreatwoodEntrance   = 0,
    GreatwoodLake       = 0,
    Greatwood           = 0,
    GreatwoodBanditToll = 0,
    Darkwood1           = 1,
    Darkwood2           = 1,
    Darkwood3           = 1,
    Darkwood5           = 1,
    Darkwood6           = 1,
    Witchwood2          = 2,
    Witchwood4          = 2,
    LookoutPoint        = 3,
}

RandomPopulationSimState = RandomPopulationSimState or {
    CurrentPopulationScale = { [0] = 0.0, [1] = 0.0, [2] = 0.0, [3] = 0.0 },
    CreaturesAlive = { [0] = 0, [1] = 0, [2] = 0 },
    MaxPopulation = { [0] = 0, [1] = 0, [2] = 0 },
    CurrentPopulationRegion = 1,
    HighDetailSimulationActive = false,
    BanditCreatureGeneratorIndex = 0,
    VillagerCreatureGeneratorIndex = 0,
    GuardCreatureGeneratorIndex = 0,
}

function Init(quest)
    RandomPopulationSimState.CurrentPopulationScale = { [0] = 0.0, [1] = 0.0, [2] = 0.0, [3] = 0.0 }
    RandomPopulationSimState.CreaturesAlive = { [0] = 0, [1] = 0, [2] = 0 }
    RandomPopulationSimState.MaxPopulation = { [0] = 0, [1] = 0, [2] = 0 }
    RandomPopulationSimState.HighDetailSimulationActive = false
    RandomPopulationSimState.CurrentPopulationRegion = 1
    RandomPopulationSimState.BanditCreatureGeneratorIndex = 0
    RandomPopulationSimState.VillagerCreatureGeneratorIndex = 0
    RandomPopulationSimState.GuardCreatureGeneratorIndex = 0
end

local function SetCurrentPopulationRegionFromRegionName(regionName)
    local idx = REGION_INDEX_MAP[regionName]
    if idx ~= nil then
        RandomPopulationSimState.CurrentPopulationRegion = idx
    end
end

local function GetCurrentPopulationLevel(popType)
    local region = RandomPopulationSimState.CurrentPopulationRegion
    local scale = 0.0
    if popType == PT_VILLAGERS then
        scale = 1.0 - (RandomPopulationSimState.CurrentPopulationScale[region] or 0.0)
    elseif popType == PT_GUARDS then
        scale = RandomPopulationSimState.CurrentPopulationScale[region] or 0.0
    elseif popType == PT_BANDITS then
        scale = 0.0
    end

    if scale < 0.0 then
        scale = 0.0
    elseif scale > 1.0 then
        scale = 1.0
    end

    local maxPop = RandomPopulationSimState.MaxPopulation[popType] or 0
    return math.floor(maxPop * scale)
end

local function ChooseRandomVillagerFromDefs()
    local roll = math.random(0, 9)
    local defName = "CREATURE_TRADER_01"

    if roll == 0 or roll == 1 then
        local list = {
            "CREATURE_TRADER_STOCKED_01",
            "CREATURE_TRADER_STOCKED_02",
            "CREATURE_TRADER_STOCKED_03",
            "CREATURE_TRADER_STOCKED_04",
        }
        defName = list[math.random(1, 4)]
    elseif roll == 2 then
        local list = {
            "CREATURE_TRADER_STOCKED_TATTOOIST_01",
            "CREATURE_TRADER_STOCKED_TATTOOIST_02",
            "CREATURE_TRADER_STOCKED_TATTOOIST_03",
        }
        defName = list[math.random(1, 3)]
    elseif roll == 3 then
        local list = {
            "CREATURE_TRADER_STOCKED_BARBER_01",
            "CREATURE_TRADER_STOCKED_BARBER_02",
        }
        defName = list[math.random(1, 2)]
    end

    RandomPopulationSimState.VillagerCreatureGeneratorIndex = RandomPopulationSimState.VillagerCreatureGeneratorIndex + 1
    return defName
end

local function ChooseRandomGuardFromDefs()
    RandomPopulationSimState.GuardCreatureGeneratorIndex = RandomPopulationSimState.GuardCreatureGeneratorIndex + 1
    return "CREATURE_BS_GUARD"
end

local function ChooseRandomBanditGruntString(banditLevel)
    local suffixes = { "_A", "_B", "_C", "_D" }
    return "CREATURE_BANDIT_GRUNT_LEVEL" .. tostring(banditLevel) .. suffixes[math.random(1, 4)]
end

local function ChooseRandomBanditFromDefs(quest)
    local expLevel = quest:GetHeroRoughExperienceLevel()
    local families = {}

    if expLevel == 0 then
        families = {
            ChooseRandomBanditGruntString(1),
            ChooseRandomBanditGruntString(1),
        }
    elseif expLevel == 1 then
        families = {
            ChooseRandomBanditGruntString(1),
            ChooseRandomBanditGruntString(1),
            ChooseRandomBanditGruntString(1),
            "CREATURE_BANDIT_ARCHER_LEVEL1",
        }
    elseif expLevel == 2 then
        families = {
            ChooseRandomBanditGruntString(1),
            ChooseRandomBanditGruntString(1),
            ChooseRandomBanditGruntString(1),
            "CREATURE_BANDIT_ARCHER_LEVEL1",
            "CREATURE_BANDIT_ARCHER_LEVEL1",
        }
    elseif expLevel == 3 then
        families = {
            ChooseRandomBanditGruntString(1),
            ChooseRandomBanditGruntString(1),
            "CREATURE_BANDIT_ARCHER_LEVEL1",
            "CREATURE_BANDIT_ARCHER_LEVEL1",
            "CREATURE_BANDIT_LEADER_LEVEL1",
        }
    elseif expLevel == 4 then
        families = {
            ChooseRandomBanditGruntString(2),
            ChooseRandomBanditGruntString(2),
        }
    elseif expLevel == 5 then
        families = {
            ChooseRandomBanditGruntString(2),
            ChooseRandomBanditGruntString(2),
            ChooseRandomBanditGruntString(2),
            "CREATURE_BANDIT_ARCHER_LEVEL2",
        }
    elseif expLevel == 6 then
        families = {
            ChooseRandomBanditGruntString(2),
            ChooseRandomBanditGruntString(2),
            ChooseRandomBanditGruntString(2),
            "CREATURE_BANDIT_ARCHER_LEVEL2",
            "CREATURE_BANDIT_ARCHER_LEVEL2",
        }
    elseif expLevel == 7 then
        families = {
            ChooseRandomBanditGruntString(2),
            ChooseRandomBanditGruntString(2),
            "CREATURE_BANDIT_ARCHER_LEVEL2",
            "CREATURE_BANDIT_ARCHER_LEVEL2",
            "CREATURE_BANDIT_LEADER_LEVEL2",
        }
    elseif expLevel == 8 then
        families = {
            ChooseRandomBanditGruntString(3),
            ChooseRandomBanditGruntString(3),
            ChooseRandomBanditGruntString(3),
            "CREATURE_BANDIT_ARCHER_LEVEL3",
        }
    else
        families = {
            ChooseRandomBanditGruntString(3),
            ChooseRandomBanditGruntString(3),
            "CREATURE_BANDIT_ARCHER_LEVEL3",
            "CREATURE_BANDIT_ARCHER_LEVEL3",
            "CREATURE_BANDIT_LEADER_LEVEL3",
        }
    end

    local idx = (RandomPopulationSimState.BanditCreatureGeneratorIndex % #families) + 1
    RandomPopulationSimState.BanditCreatureGeneratorIndex = RandomPopulationSimState.BanditCreatureGeneratorIndex + 1
    return families[idx]
end

function ProcessAlbionPopulationSim(quest)
    while quest:NewScriptFrame() do
        local loadedRegion = quest:MsgOnRegionLoaded()
        if type(loadedRegion) == "string" and loadedRegion ~= "" then
            local avoidBountyHunt = false
            if quest:IsQuestActive("Q_BountyHunt") then
                if loadedRegion == "GreatwoodEntrance"
                   or loadedRegion == "GreatwoodLake"
                   or loadedRegion == "Fisherman" then
                    avoidBountyHunt = true
                end
            end

            RandomPopulationSimState.HighDetailSimulationActive = false
            if not avoidBountyHunt then
                local defKey = "REGION_" .. string.upper(loadedRegion)
                local regionDef = REGION_MAX_POP[defKey]
                if regionDef then
                    SetCurrentPopulationRegionFromRegionName(loadedRegion)
                    RandomPopulationSimState.MaxPopulation[PT_VILLAGERS] = regionDef[0]
                    RandomPopulationSimState.MaxPopulation[PT_GUARDS]    = regionDef[1]
                    RandomPopulationSimState.MaxPopulation[PT_BANDITS]   = regionDef[2]
                    if regionDef[0] ~= 0 or regionDef[1] ~= 0 or regionDef[2] ~= 0 then
                        RandomPopulationSimState.HighDetailSimulationActive = true
                    end
                end
            end
        end
    end
end

function HighDetailPopulationSim(quest)
    while quest:NewScriptFrame() do
        while not RandomPopulationSimState.HighDetailSimulationActive do
            if not quest:NewScriptFrame() then return end
        end

        local exitList = quest:GetAllThingsWithScriptName("RandomPopulationExit")
        local spawnList = quest:GetAllThingsWithScriptName("RandomPopulationSpawn")

        if #exitList > 0 and #spawnList > 0 then
            local curRegion = quest:GetRegionName()
            if quest:IsCreatureGenerationEnabledForRegion(curRegion) then
                local targetVillagers = GetCurrentPopulationLevel(PT_VILLAGERS)
                for _ = 1, targetVillagers do
                    local sp = spawnList[math.random(1, #spawnList)]
                    quest:CreateCreatureNearby(ChooseRandomVillagerFromDefs(), sp:GetPos(), 3.0, "RandomPopulationVillager")
                end

                local targetGuards = GetCurrentPopulationLevel(PT_GUARDS)
                for _ = 1, targetGuards do
                    local sp = spawnList[math.random(1, #spawnList)]
                    quest:CreateCreatureNearby(ChooseRandomGuardFromDefs(), sp:GetPos(), 3.0, "RandomPopulationGuard")
                end

                local targetBandits = GetCurrentPopulationLevel(PT_BANDITS)
                for _ = 1, targetBandits do
                    local sp = spawnList[math.random(1, #spawnList)]
                    quest:CreateCreatureNearby(ChooseRandomBanditFromDefs(quest), sp:GetPos(), 3.0, "RandomPopulationBandit")
                end
            end
        end

        while quest:MsgOnRegionUnloaded() do
            if not quest:NewScriptFrame() then return end
        end

        local spawnTimer = quest:RegisterTimer()
        while not quest:MsgOnRegionUnloaded() do
            if quest:GetTimer(spawnTimer) == 0 then
                local curRegion = quest:GetRegionName()
                if quest:IsCreatureGenerationEnabledForRegion(curRegion) and #exitList > 0 then
                    quest:SetTimer(spawnTimer, 9)
                    if RandomPopulationSimState.CreaturesAlive[PT_VILLAGERS] < GetCurrentPopulationLevel(PT_VILLAGERS) then
                        local ex = exitList[math.random(1, #exitList)]
                        quest:CreateCreatureNearby(ChooseRandomVillagerFromDefs(), ex:GetPos(), 3.0, "RandomPopulationVillager")
                    elseif RandomPopulationSimState.CreaturesAlive[PT_GUARDS] < GetCurrentPopulationLevel(PT_GUARDS) then
                        local ex = exitList[math.random(1, #exitList)]
                        quest:CreateCreatureNearby(ChooseRandomGuardFromDefs(), ex:GetPos(), 3.0, "RandomPopulationGuard")
                    elseif RandomPopulationSimState.CreaturesAlive[PT_BANDITS] < GetCurrentPopulationLevel(PT_BANDITS) then
                        local ex = exitList[math.random(1, #exitList)]
                        quest:CreateCreatureNearby(ChooseRandomBanditFromDefs(quest), ex:GetPos(), 3.0, "RandomPopulationBandit")
                    end
                end
            end

            if not quest:NewScriptFrame() then
                quest:DeregisterTimer(spawnTimer)
                return
            end
        end
        quest:DeregisterTimer(spawnTimer)
    end
end

function Main(quest)
    quest:AddEntityBinding("RandomPopulationVillager", "RandomPopulationSim/Entities/RandomPopulationCreature")
    quest:AddEntityBinding("RandomPopulationGuard",    "RandomPopulationSim/Entities/RandomPopulationCreature")
    quest:AddEntityBinding("RandomPopulationBandit",   "RandomPopulationSim/Entities/RandomPopulationCreature")
    quest:FinalizeEntityBindings()

    quest:CreateThread("ProcessAlbionPopulationSim")
    quest:CreateThread("HighDetailPopulationSim")

    while quest:NewScriptFrame() do
    end
end
