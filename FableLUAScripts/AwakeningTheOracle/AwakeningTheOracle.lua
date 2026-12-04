-- AwakeningTheOracle.lua
-- Main quest script for Q_AwakeningTheOracle
-- Ported from NScript::CQ_AwakeningTheOracleScript

local ATO_MAX_SPAWNED_CREATURES = 4

local ATO_DIGGING_REWARDS = {
    "OBJECT_GOLDBAG_MEDIUM_WITH_COINS_500",
    "OBJECT_HEALTH_POTION",
    "OBJECT_GOLDBAG_MEDIUM_WITH_COINS_500",
    "OBJECT_MANA_POTION",
    "OBJECT_GOLDBAG_MEDIUM_WITH_COINS_500",
    "OBJECT_HEALTH_POTION",
    "OBJECT_MANA_POTION",
    "OBJECT_GOLDBAG_MEDIUM_WITH_COINS_500",
    "OBJECT_HEALTH_POTION",
}

AwakeningTheOracleState = AwakeningTheOracleState or {}

function AwakeningTheOracleState.Reset()
    local S = AwakeningTheOracleState
    S.MissionSucceeded          = false
    S.PlayedOpeningCS           = false
    S.PlayedLostBayCS           = false
    S.PlayedNecroCS             = false
    S.TabletsCollected          = 0
    S.SpawnedFinalSpotsStuff    = false
    S.PositionTaken             = 0
    S.GivenDiggingSpotsRewards  = false
    S.GraveNumbersGivenOut      = 0
    S.FinalSummonersAlive       = 0
    S.DisplayedBadTabletMessage = false
    S.PlayedOpeningNecroCS      = false
    S.TotalSpawnedCreaturesAlive = 0
    S.AutosavedInNW3            = false
    S.GotY                      = false
    S.GotM                      = false
    S.GotC                      = false
    S.GotA                      = false
    S.DiggingPoints             = {}
    S.ATO_MAX_SPAWNED_CREATURES = ATO_MAX_SPAWNED_CREATURES
end

function AwakeningTheOracleState.GetQuestName(quest)
    local q = quest:GetActiveQuestName()
    if q and q ~= "" then return q end
    return "Q_AwakeningTheOracle"
end

function AwakeningTheOracleState.PlayCutscene(quest, cutsceneDef, startSpeechMovie)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return end
    if startSpeechMovie ~= false then
        quest:RunCutsceneWithSetup(cutsceneDef, { HERO = hero }, nil, false, true, true)
    else
        if quest:StartCutscene({ HERO = hero }, nil, nil, true) then
            quest:PauseAllNonScriptedEntities(false)
            quest:RunCutscene(cutsceneDef, true, false)
            quest:EndCutscene()
        end
    end
end

function Init(quest)
    AwakeningTheOracleState.Reset()
    local activeQuest = AwakeningTheOracleState.GetQuestName(quest)
    quest:AddQuestRegion(activeQuest, "NorthernWastes2")
    quest:AddQuestRegion(activeQuest, "DemonDoor_Necropolis")
end

function OnPersist(quest, context)
    local S = AwakeningTheOracleState
    S.PlayedLostBayCS           = quest:PersistTransferBool(context, "PlayedLostBayCS",           S.PlayedLostBayCS)
    S.PlayedOpeningCS           = quest:PersistTransferBool(context, "PlayedOpeningCS",           S.PlayedOpeningCS)
    S.PlayedNecroCS             = quest:PersistTransferBool(context, "PlayedNecroCS",             S.PlayedNecroCS)
    S.TabletsCollected          = quest:PersistTransferInt (context, "TabletsCollected",          S.TabletsCollected)
    S.SpawnedFinalSpotsStuff    = quest:PersistTransferBool(context, "SpawnedFinalSpotsStuff",    S.SpawnedFinalSpotsStuff)
    S.GivenDiggingSpotsRewards  = quest:PersistTransferBool(context, "GivenDiggingSpotsRewards",  S.GivenDiggingSpotsRewards)
    S.GraveNumbersGivenOut      = quest:PersistTransferInt (context, "GraveNumbersGivenOut",      S.GraveNumbersGivenOut)
    S.DisplayedBadTabletMessage = quest:PersistTransferBool(context, "DisplayedBadTabletMessage", S.DisplayedBadTabletMessage)
    S.PlayedOpeningNecroCS      = quest:PersistTransferBool(context, "PlayedOpeningNecroCS",      S.PlayedOpeningNecroCS)
    S.AutosavedInNW3            = quest:PersistTransferBool(context, "AutosavedInNW3",            S.AutosavedInNW3)
end

local function AssignSpotAndGrave(quest, spot, itemDef, dataStr, graveTextNum)
    quest:AddItemToContainer(spot, itemDef)
    spot:SetDataString(dataStr)
    local grave = quest:GetNearestWithScriptName(spot, "NecropolisGrave")
    if grave and not grave:IsNull() then
        grave:SetDataString("TEXT_QST_B03_NECROPOLIS_GRAVE_" .. graveTextNum)
        quest:SetThingPersistent(grave, true)
    end
end

function ATO_WatchForAliveTablets(quest)
    local S = AwakeningTheOracleState
    while true do
        while not quest:IsRegionLoaded("NorthernWastes2") do
            if not quest:NewScriptFrame() then return end
        end

        S.DiggingPoints = quest:GetAllThingsWithScriptName("OracleTablet") or {}
        local tempSpots = quest:GetAllThingsWithScriptName("OracleTablet") or {}
        S.PositionTaken = 0

        if not S.GivenDiggingSpotsRewards then
            if #tempSpots == 0 then
                return
            end

            local graveTextNum = 1

            -- Pass 1: 3 good tablets (C, M, Y)
            local goodDefs = {
                [3] = "OBJECT_SS_EXPRESSION_TABLET_C",
                [2] = "OBJECT_SS_EXPRESSION_TABLET_M",
                [1] = "OBJECT_SS_EXPRESSION_TABLET_Y",
            }
            for i = 3, 1, -1 do
                if #tempSpots > 0 then
                    local idx = math.random(1, #tempSpots)
                    local spot = tempSpots[idx]
                    if spot and not spot:IsNull() then
                        AssignSpotAndGrave(quest, spot, goodDefs[i], "GOOD_ONE", graveTextNum)
                        graveTextNum = graveTextNum + 1
                    end
                    table.remove(tempSpots, idx)
                end
                if not quest:NewScriptFrame() then return end
            end

            -- Pass 2: 9 reward spots
            for _, rewardDef in ipairs(ATO_DIGGING_REWARDS) do
                if #tempSpots == 0 then break end
                local idx = math.random(1, #tempSpots)
                local spot = tempSpots[idx]
                if spot and not spot:IsNull() then
                    AssignSpotAndGrave(quest, spot, rewardDef, "Neutral", graveTextNum)
                    graveTextNum = graveTextNum + 1
                end
                table.remove(tempSpots, idx)
            end

            -- Pass 3: remaining cursed spots
            for idx, spot in ipairs(tempSpots) do
                if spot and not spot:IsNull() then
                    AssignSpotAndGrave(quest, spot, "OBJECT_SS_EXPRESSION_TABLET_CURSED_" .. idx, "BAD_ONE", graveTextNum)
                    graveTextNum = graveTextNum + 1
                end
            end

            S.GivenDiggingSpotsRewards = true
        end

        while quest:IsRegionLoaded("NorthernWastes2") do
            if not quest:NewScriptFrame() then return end
        end
        if not quest:NewScriptFrame() then return end
    end
end

function Main(quest)
    local S = AwakeningTheOracleState
    local activeQuest = S.GetQuestName(quest)

    quest:AddEntityBinding("OracleTablet",             "AwakeningTheOracle/Entities/OracleTablet")
    quest:AddEntityBinding("FinalTabletSarcophagus",   "AwakeningTheOracle/Entities/FinalTabletSarcophagus")
    quest:AddEntityBinding("NecropolisGhost",          "AwakeningTheOracle/Entities/NecropolisGhost")
    quest:AddEntityBinding("NecropolisGate",           "AwakeningTheOracle/Entities/NecropolisGate")
    quest:AddEntityBinding("LostBayCutsceneTrigger",   "AwakeningTheOracle/Entities/LostBayCutsceneTrigger")
    quest:AddEntityBinding("ChunkCollectionIndicator", "AwakeningTheOracle/Entities/ChunkCollectionIndicator")
    quest:AddEntityBinding("NecropolisEnemy",          "AwakeningTheOracle/Entities/NecropolisEnemy")
    quest:AddEntityBinding("ScytheBeforeGettingTablets","AwakeningTheOracle/Entities/ScytheBeforeGettingTablets")
    quest:AddEntityBinding("ATO_MagicBarrier",         "AwakeningTheOracle/Entities/ATO_MagicBarrier")
    quest:AddEntityBinding("FinalSummoner",            "AwakeningTheOracle/Entities/FinalSummoner")
    quest:AddEntityBinding("PretendGuard",             "AwakeningTheOracle/Entities/PretendGuard")
    quest:FinalizeEntityBindings()

    quest:SetCreatureGeneratorsEnabled("NorthernWastes3", false)
    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_AWAKEN_ORACLE_OBJECTIVE_01", "SnowspireVillage", "LostBay")

    if not S.PlayedOpeningCS then
        while not quest:IsRegionLoaded("NorthernWastes3") do
            if not quest:NewScriptFrame() then return end
        end
        if not S.AutosavedInNW3 then
            S.AutosavedInNW3 = true
            quest:AutoSave()
        end
        quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_AWAKEN_ORACLE_OBJECTIVE_01", "SnowspireVillage", "NorthernWastes3")

        while not quest:IsRegionLoaded("SnowspireVillage") do
            if not quest:NewScriptFrame() then return end
        end
        AwakeningTheOracleState.PlayCutscene(quest, "CS_SNOWSPIRE_INTRO", true)
        S.PlayedOpeningCS = true
        quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_AWAKEN_ORACLE_OBJECTIVE_02", "NorthernWastes2", "NorthernWastes3")
        quest:FadeScreenIn()
    end

    quest:SetCreatureGeneratorsEnabled("NorthernWastes3", true)
    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_AWAKEN_ORACLE_OBJECTIVE_02", "NorthernWastes2", "NorthernWastes3")
    quest:CreateThread("ATO_WatchForAliveTablets")
    quest:SetCreatureGeneratorsEnabled("NorthernWastes2", false)

    if not S.PlayedNecroCS then
        while not quest:IsRegionLoaded("NorthernWastes2") do
            if not quest:NewScriptFrame() then return end
        end
        AwakeningTheOracleState.PlayCutscene(quest, "CS_ORACLE_NECROPOLIS_INTRO", true)
        S.PlayedNecroCS = true
        quest:KickOffQuestStartScreen(activeQuest, true, false)
        quest:FadeScreenIn()
    end

    while S.TabletsCollected ~= 4 do
        if not quest:NewScriptFrame() then return end
    end

    quest:SetQuestAsCompleted(activeQuest, true, false, false)
    quest:DeactivateQuestLater(activeQuest, 0)
    quest:FadeScreenIn()
end
