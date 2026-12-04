-- TalentlessBard.lua
-- Main quest script for V_TalentlessBard
-- Port of NScript::CV_TalentlessBardScript

Quest = nil

local QUEST_NAME = "V_TalentlessBard"

-- Tracked quests (indices 1..12 match QuestInfo[0..11] in CV_TalentlessBardScript::Init; slot 5 is unused)
local QUEST_ENTRIES = {
    [1]  = { "Q_Arena", "Arena" },
    [2]  = { "Q_BanditCamp", "BanditCamp" },
    [3]  = { "Q_OpeningGraveyardSecretPassage", "OpeningGraveyardSecretPassage" },
    [4]  = { "Q_EndGameBossBattle", "EndGameBossBattle" },
    [6]  = { "Q_OrchardFarmRaidGood", "OrchardFarmRaidGood" },
    [7]  = { "Q_OrchardFarmRaidEvil", "OrchardFarmRaidEvil" },
    [8]  = { "Q_PrisonEscapeRescueMother", "PrisonEscapeRescueMother" },
    [9]  = { "Q_TraderEscort", "TraderEscort" },
    [10] = { "Q_WaspBoss", "WaspBoss" },
    [11] = { "Q_WhiteBalverineKnotholeGlade", "WhiteBalverineKnotholeGlade" },
    [12] = { "Q_WizardBattle", "WizardBattle" },
}

local function isAnyQuestCompleted(questObject, names)
    for _, name in ipairs(names) do
        if questObject:IsQuestCompleted(name) then
            return true
        end
    end
    return false
end

local function matchesAnyName(value, names)
    for _, name in ipairs(names) do
        if value == name then
            return true
        end
    end
    return false
end

function Init(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Init()")

    Quest:SetStateBool("AttackedByHero", false)
    Quest:SetStateBool("BardFollowing", false)
    Quest:SetStateBool("BardIntroComplete", false)
    Quest:SetStateBool("bBard_finished", false)
    Quest:SetStateBool("bRewardGiven", false)
    Quest:SetStateBool("bHurtBard", false)
    Quest:SetStateInt("lNumber_of_things_sung_about", 0)

    for i = 1, 12 do
        Quest:SetStateBool("SongThingAvailable_" .. i, false)
    end
end

function OnPersist(questObject, context)
    Quest = questObject

    local boolKeys = {
        "bBard_finished",
        "bRewardGiven",
        "bHurtBard",
        "AttackedByHero",
        "BardIntroComplete",
        "BardFollowing",
    }
    for _, key in ipairs(boolKeys) do
        local val = Quest:GetStateBool(key) or false
        val = Quest:PersistTransferBool(context, key, val)
        Quest:SetStateBool(key, val)
    end

    local num = Quest:GetStateInt("lNumber_of_things_sung_about") or 0
    num = Quest:PersistTransferInt(context, "lNumber_of_things_sung_about", num)
    Quest:SetStateInt("lNumber_of_things_sung_about", num)

    for i = 1, 12 do
        local key = "SongThingAvailable_" .. i
        local val = Quest:GetStateBool(key) or false
        val = Quest:PersistTransferBool(context, key, val)
        Quest:SetStateBool(key, val)
    end
end

function Main(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Main()")

    Quest:AddEntityBinding("TB_BardSpawnPoint", "TalentlessBard/Entities/TB_BardSpawnPoint")
    Quest:AddEntityBinding("TB_Bard",           "TalentlessBard/Entities/TB_Bard")
    Quest:FinalizeEntityBindings()

    -- Seed quests that may already have been completed before the Bard quest became active
    local precheckIndices = { 10, 6, 7, 11 }
    for _, idx in ipairs(precheckIndices) do
        if isAnyQuestCompleted(Quest, QUEST_ENTRIES[idx]) then
            Quest:SetStateBool("SongThingAvailable_" .. idx, true)
        end
    end

    while not Quest:GetStateBool("bBard_finished") do
        local completedQuest = Quest:MsgOnAnyQuestCompleted()
        if type(completedQuest) == "string" and completedQuest ~= "" then
            for idx, names in pairs(QUEST_ENTRIES) do
                if matchesAnyName(completedQuest, names) then
                    Quest:SetStateBool("SongThingAvailable_" .. idx, true)
                    break
                end
            end

            if completedQuest == "QS_ScytheInfo" or completedQuest == "ScytheInfo" then
                Quest:SetStateBool("SongThingAvailable_4", false)
            elseif completedQuest == "Q_DragonBossFight" or completedQuest == "DragonBossFight" then
                if not Quest:GetMasterGameState("HeroWoreMask") then
                    Quest:SetStateBool("SongThingAvailable_4", true)
                end
            end
        end

        if not Quest:NewScriptFrame() then
            return
        end
    end

    local activeQuest = Quest:GetActiveQuestName()
    if activeQuest == "" then
        activeQuest = QUEST_NAME
    end
    Quest:SetQuestAsCompleted(activeQuest, true, true, false)
    Quest:DeactivateQuestLater(activeQuest, 0)
end
