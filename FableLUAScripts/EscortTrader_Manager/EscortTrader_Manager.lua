-- EscortTrader_Manager quest script (ported from NScript::CQR_EscortTrader_ManagerScript)

local ET_MANAGER_PHASE_ONE   = 0
local ET_MANAGER_PHASE_TWO   = 1
local ET_MANAGER_PHASE_THREE = 2
local ET_MANAGER_PHASE_FOUR  = 3
local ET_MANAGER_PHASE_FIVE  = 4
local ET_MANAGER_PHASE_SIX   = 5
local ET_MANAGER_PHASE_SEVEN = 6
local ET_MANAGER_PHASE_EIGHT = 7
local ET_MANAGER_PHASE_MAX   = 8

local ESCORT_TRADER_QUEST_DAY_INTERVAL = 3
local ESCORT_TRADER_QUEST_START_TIME   = 945

EscortTraderManagerState = EscortTraderManagerState or {
    OrchardFarmTraderEscortCounter = 0,
    OrchardFarmTraderEscortPhase   = ET_MANAGER_PHASE_ONE,
    Activated                      = false,
}

function Init(quest)
    EscortTraderManagerState.Activated = false
end

function OnPersist(quest, context)
    local S = EscortTraderManagerState
    S.OrchardFarmTraderEscortCounter = quest:PersistTransferInt(
        context, "OrchardFarmTraderEscortCounter", S.OrchardFarmTraderEscortCounter
    )
    S.OrchardFarmTraderEscortPhase = quest:PersistTransferInt(
        context, "OrchardFarmTraderEscortPhase", S.OrchardFarmTraderEscortPhase
    )
    S.Activated = quest:PersistTransferBool(
        context, "Activated", S.Activated
    )
end

local function ActivateEscort(quest)
    while quest:IsRegionLoaded("LookoutPoint") do
        if not quest:NewScriptFrame() then return false end
    end

    local counter = tonumber(quest:GetMasterGameState("OrchardFarmTraderEscortCounter")) or 0
    quest:SetMasterGameState("OrchardFarmTraderEscortCounter", counter + 1)
    quest:ActivateQuest("QR_EscortTrader")
    return true
end

local function WaitWhileEscortActiveAndUntilCompleted(quest, prerequisiteQuest)
    while quest:IsQuestActive("QR_EscortTrader") do
        if not quest:NewScriptFrame() then return false end
    end
    while not quest:IsQuestCompleted(prerequisiteQuest) do
        if not quest:NewScriptFrame() then return false end
    end
    return true
end

function Main(quest)
    local S = EscortTraderManagerState

    if not S.Activated then
        S.OrchardFarmTraderEscortCounter = 0
        S.OrchardFarmTraderEscortPhase   = ET_MANAGER_PHASE_ONE
        S.Activated                      = true
    end

    while true do
        local phase = S.OrchardFarmTraderEscortPhase
        if phase == ET_MANAGER_PHASE_ONE then
            if not ActivateEscort(quest) then return end
            S.OrchardFarmTraderEscortPhase = ET_MANAGER_PHASE_TWO
        elseif phase == ET_MANAGER_PHASE_TWO then
            if not WaitWhileEscortActiveAndUntilCompleted(quest, "Q_TraderEscort") then return end
            S.OrchardFarmTraderEscortPhase = ET_MANAGER_PHASE_THREE
        elseif phase == ET_MANAGER_PHASE_THREE then
            if not ActivateEscort(quest) then return end
            S.OrchardFarmTraderEscortPhase = ET_MANAGER_PHASE_FOUR
        elseif phase == ET_MANAGER_PHASE_FOUR then
            if not WaitWhileEscortActiveAndUntilCompleted(quest, "Q_BanditCamp") then return end
            S.OrchardFarmTraderEscortPhase = ET_MANAGER_PHASE_FIVE
        elseif phase == ET_MANAGER_PHASE_FIVE then
            if not ActivateEscort(quest) then return end
            S.OrchardFarmTraderEscortPhase = ET_MANAGER_PHASE_SIX
        elseif phase == ET_MANAGER_PHASE_SIX then
            if not WaitWhileEscortActiveAndUntilCompleted(quest, "Q_Arena") then return end
            quest:ActivateQuest("Q_OrchardFarm_Barricade")
            S.OrchardFarmTraderEscortPhase = ET_MANAGER_PHASE_SEVEN
        elseif phase == ET_MANAGER_PHASE_SEVEN then
            if not ActivateEscort(quest) then return end
            S.OrchardFarmTraderEscortPhase = ET_MANAGER_PHASE_EIGHT
        elseif phase == ET_MANAGER_PHASE_EIGHT then
            if not WaitWhileEscortActiveAndUntilCompleted(quest, "Q_OpeningGraveyardSecretPassage") then return end
            S.OrchardFarmTraderEscortPhase = ET_MANAGER_PHASE_MAX
        else
            -- ET_MANAGER_PHASE_MAX: periodic repeatable activations
            if not ActivateEscort(quest) then return end
            while true do
                while quest:IsQuestActive("QR_EscortTrader") do
                    if not quest:NewScriptFrame() then return end
                end
                while quest:IsRegionLoaded("LookoutPoint")
                   or (quest:GetDayOfWeek() % ESCORT_TRADER_QUEST_DAY_INTERVAL) ~= 0
                   or quest:GetTimeOfDay() <= ESCORT_TRADER_QUEST_START_TIME do
                    if not quest:NewScriptFrame() then return end
                end
                if not ActivateEscort(quest) then return end
                if not quest:NewScriptFrame() then return end
            end
        end

        if not quest:NewScriptFrame() then return end
    end
end
