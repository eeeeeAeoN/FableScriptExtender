-- HeroSoulsThunder.lua
-- Main quest script for Q_HeroSoulsThunder
-- Ported from NScript::CQ_HeroSoulsThunderScript

local HS_GOOD_SOUL_TAKEN               = -0.09
local EPIHS_1ST_SOUL_VISIT_THE_ARENA   = 2

HeroSoulsThunderState = HeroSoulsThunderState or {}

function HeroSoulsThunderState.Reset()
    local S = HeroSoulsThunderState
    S.PlayedThunderCS    = false
    S.QuestStartScreened = false
    S.JackSpoken         = false
end

function HeroSoulsThunderState.GetQuestName(quest)
    local q = quest:GetActiveQuestName()
    if q and q ~= "" then return q end
    return "Q_HeroSoulsThunder"
end

function HeroSoulsThunderState.PlayCutscene(quest, cutsceneDef, args)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return end
    quest:RunCutsceneWithSetup(cutsceneDef, { HERO = hero }, nil, false, true, true, args)
end

function Init(quest)
    HeroSoulsThunderState.Reset()
    local activeQuest = HeroSoulsThunderState.GetQuestName(quest)
    quest:AddQuestRegion(activeQuest, "KnotholeGlade")
end

function OnPersist(quest, context)
    local S = HeroSoulsThunderState
    S.PlayedThunderCS = quest:PersistTransferBool(context, "PlayedThunderCS", S.PlayedThunderCS)
    S.JackSpoken      = quest:PersistTransferBool(context, "JackSpoken",      S.JackSpoken)
end

function Main(quest)
    local S = HeroSoulsThunderState
    local activeQuest = S.GetQuestName(quest)

    quest:AddEntityBinding("HeroThunder", "HeroSoulsThunder/Entities/HeroThunder")
    quest:FinalizeEntityBindings()

    while not quest:IsRegionLoaded("KnotholeGlade") do
        if not quest:NewScriptFrame() then return end
    end

    if not S.PlayedThunderCS and not S.QuestStartScreened then
        local kgGate = quest:GetThingWithScriptName("KG_Gate")
        if kgGate and not kgGate:IsNull() then
            quest:OpenDoor(kgGate)
        end

        local line1
        if quest:GetMasterGameState("WhisperKilledByHero") then
            line1 = "TEXT_CS_B04_SOUL1_THUNDER_START_40_A"
        elseif quest:GetMasterGameState("HeroMarriedLadyGrey") then
            line1 = "TEXT_CS_B04_SOUL1_THUNDER_START_40_B"
        else
            line1 = "TEXT_CS_B04_SOUL1_THUNDER_START_40_C"
        end

        HeroSoulsThunderState.PlayCutscene(quest, "CS_HEROSOULS_SOUL1_THUNDER_START", { ["$LINE1"] = line1 })
        S.PlayedThunderCS = true

        quest:ActivateQuest("Q_HeroSoulsArena")
        quest:ActivateQuest("Q_HeroSoulsPermanentArena")
        quest:DeactivateQuest("Q_ArenaHoldingScript", 0)
        quest:SetSoundThemesAsEnabledForRegion("ArenaExterior", false)
        quest:SetSoundThemesAsEnabledForRegion("ArenaCells", false)
        quest:SetSoundThemesAsEnabledForRegion("Arena", false)
        quest:SetMasterGameState("CurrentHeroSoulsPosition", EPIHS_1ST_SOUL_VISIT_THE_ARENA)
        quest:SetQuestCardObjective("Q_HeroSouls", "TEXT_QUEST_HERO_SOULS_OBJECTIVE_03", "Arena", "KnotholeGlade")
        quest:FadeScreenIn()
    end

    if not S.JackSpoken then
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            local cid = quest:AddNewConversation(hero, false, false)
            quest:AddLineToConversation(cid, "TEXT_QST_B04_JACK_MSG_PRE_THUNDER_10", hero, hero, false)
            if quest:GetMasterGameState("WhisperKilledByHero") then
                quest:AddLineToConversation(cid, "TEXT_QST_B04_JACK_MSG_PRE_THUNDER_20", hero, hero, false)
            end
        end
        S.JackSpoken = true
    end

    while not quest:GetMasterGameState("KilledThunder") do
        if S.QuestStartScreened then
            local thunder = quest:GetThingWithScriptName("HeroThunder")
            if not thunder or thunder:IsNull() or thunder:IsDead() or not thunder:IsAlive() then
                quest:SetMasterGameState("KilledThunder", true)
                break
            end
        end
        if not quest:NewScriptFrame() then return end
    end

    HeroSoulsThunderState.PlayCutscene(quest, "CS_HEROSOULS_SOUL1_THUNDER_SUCCESS")
    quest:GiveHeroMorality(HS_GOOD_SOUL_TAKEN)
    quest:AddLogbookStoryEntryString("TEXT_QST_LOG_STORY_PLATINUM_355")
    quest:SetQuestAsCompleted(activeQuest, true, true, true)
end
