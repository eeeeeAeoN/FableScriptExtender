-- HeroSouls.lua
-- Main quest script for Q_HeroSouls
-- Ported from NScript::CQ_HeroSoulsScript

local EPIHS_1ST_SOUL_TALK_TO_BRIAR               = 0
local EPIHS_1ST_SOUL_TALK_TO_THUNDER             = 1
local EPIHS_1ST_SOUL_VISIT_THE_ARENA             = 2
local EPIHS_2ND_SOUL_TALK_TO_BRIAR_KILLED_THUNDER = 3
local EPIHS_2ND_SOUL_TALK_TO_BRIAR_GOT_ARENA_SOUL = 4
local EPIHS_2ND_SOUL_VISIT_YOUR_MOTHER           = 5
local EPIHS_3RD_SOUL_TALK_TO_BRIAR               = 6
local EPIHS_3RD_SOUL_TALK_TO_SCYTHE              = 7

HeroSoulsState = HeroSoulsState or {}

function HeroSoulsState.Reset()
    local S = HeroSoulsState
    S.HeardFirstBriarRoseMessage  = false
    S.HeardSecondBriarRoseMessage = false
    S.HeardGMMessage              = false
    S.HeardJackMessage            = false
    S.PlayedOpeningCS             = false
    S.AmLoadingGame               = false
end

function HeroSoulsState.GetQuestName(quest)
    local q = quest:GetActiveQuestName()
    if q and q ~= "" then return q end
    return "Q_HeroSouls"
end

local function PlayCutscene(quest, cutsceneDef)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return end
    quest:RunCutsceneWithSetup(cutsceneDef, { HERO = hero }, nil, false, true, true)
end

local function SpeakJackLines(quest, lines)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return end
    local cid = quest:AddNewConversation(hero, false, false)
    for _, line in ipairs(lines) do
        quest:AddLineToConversation(cid, line, hero, hero, false)
    end
end

function Init(quest)
    HeroSoulsState.Reset()
end

function OnPersist(quest, context)
    local S = HeroSoulsState
    S.HeardFirstBriarRoseMessage  = quest:PersistTransferBool(context, "HeardFirstBriarRoseMessage",  S.HeardFirstBriarRoseMessage)
    S.HeardSecondBriarRoseMessage = quest:PersistTransferBool(context, "HeardSecondBriarRoseMessage", S.HeardSecondBriarRoseMessage)
    S.HeardGMMessage              = quest:PersistTransferBool(context, "HeardGMMessage",              S.HeardGMMessage)
    S.HeardJackMessage            = quest:PersistTransferBool(context, "HeardJackMessage",            S.HeardJackMessage)
    S.PlayedOpeningCS             = quest:PersistTransferBool(context, "PlayedOpeningCS",             S.PlayedOpeningCS)
end

function Main(quest)
    local S = HeroSoulsState
    local activeQuest = S.GetQuestName(quest)

    quest:AddEntityBinding("NotForODG",    "HeroSouls/Entities/NotForODG")
    quest:AddEntityBinding("EndScythe",    "HeroSouls/Entities/EndScythe")
    quest:AddEntityBinding("EndBriarRose", "HeroSouls/Entities/EndBriarRose")
    quest:FinalizeEntityBindings()

    if not S.AmLoadingGame then
        S.AmLoadingGame = true
        quest:AutoSaveQuestStart()
    end

    if not S.HeardFirstBriarRoseMessage then
        quest:HeroReceiveMessageFromGuildMaster("TEXT_QST_B04_BRIAR_MSG1_10", "", true, true)
    end

    quest:SetCreatureGeneratorsEnabled("NorthernWastes3", false)

    -- Opening cutscene
    if not S.PlayedOpeningCS then
        quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_HERO_SOULS_OBJECTIVE_01", "NorthernWastes3", "NorthernWastes3")
        while not quest:IsRegionLoaded("NorthernWastes3") do
            if not quest:NewScriptFrame() then return end
        end

        S.HeardFirstBriarRoseMessage = true
        PlayCutscene(quest, "CS_HEROSOULS_SOUL1_INTRO")
        S.PlayedOpeningCS = true
        quest:KickOffQuestStartScreen(activeQuest, false, false)
        quest:AddLogbookStoryEntryString("TEXT_QST_LOG_STORY_PLATINUM_340")
        quest:AutoSaveQuestStart()
        quest:FadeScreenIn()
        quest:Pause(1.0)

        local secondLine = (quest:GetMasterGameState("JackBossBattleResult") == 1)
            and "TEXT_QST_B04_JACK_MSG_FIRST_SOUL_20_A"
            or  "TEXT_QST_B04_JACK_MSG_FIRST_SOUL_20_B"
        SpeakJackLines(quest, {
            "TEXT_QST_B04_JACK_MSG_FIRST_SOUL_10",
            secondLine,
            "TEXT_QST_B04_JACK_MSG_FIRST_SOUL_30",
        })
    end

    -- Soul 1: Thunder vs. Arena
    quest:SetMasterGameState("CurrentHeroSoulsPosition", EPIHS_1ST_SOUL_TALK_TO_THUNDER)
    if not quest:IsQuestActive("Q_HeroSoulsArena")
       and not quest:GetMasterGameState("KilledThunder")
       and not quest:GetMasterGameState("CollectedSoulFromArena") then
        quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_HERO_SOULS_OBJECTIVE_02", "KnotholeGlade", "KnotholeGlade")
    end

    if not quest:GetMasterGameState("KilledThunder")
       and not quest:GetMasterGameState("CollectedSoulFromArena") then
        quest:ActivateQuest("Q_HeroSoulsThunder")
        while not quest:MsgOnQuestCompleted("Q_HeroSoulsThunder")
              and not quest:MsgOnQuestCompleted("Q_HeroSoulsArena") do
            if not quest:NewScriptFrame() then return end
        end
        quest:DeactivateQuest("Q_HeroSoulsArena", 0)
        quest:DeactivateQuest("Q_HeroSoulsThunder", 0)
        quest:FadeScreenIn()
        if quest:IsRegionLoaded("KnotholeGlade") then
            local kgGate = quest:GetThingWithScriptName("KG_Gate")
            if kgGate and not kgGate:IsNull() then
                quest:OpenDoor(kgGate)
            end
        end
    end

    -- Soul 2: Briar Rose vs. Mother
    local pos2 = quest:GetMasterGameState("KilledThunder")
        and EPIHS_2ND_SOUL_TALK_TO_BRIAR_KILLED_THUNDER
        or  EPIHS_2ND_SOUL_TALK_TO_BRIAR_GOT_ARENA_SOUL
    quest:SetMasterGameState("CurrentHeroSoulsPosition", pos2)

    if not S.HeardSecondBriarRoseMessage then
        quest:HeroReceiveMessageFromGuildMaster("TEXT_QST_B04_BRIAR_MSG2_10", "", true, true)
    end
    S.HeardSecondBriarRoseMessage = true

    if not quest:GetMasterGameState("KilledBriar")
       and not quest:GetMasterGameState("CollectedSoulFromMother") then
        if not quest:IsQuestActive("Q_HeroSoulsMother") then
            quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_HERO_SOULS_OBJECTIVE_06", "NorthernWastes3", "NorthernWastes3")
        else
            quest:SetQuestCardObjective("Q_HeroSouls", "TEXT_QUEST_HERO_SOULS_OBJECTIVE_07", "OakvaleMemorialGarden", "OakBay")
        end

        quest:ActivateQuest("Q_HeroSoulsBriar")
        while not quest:MsgOnQuestCompleted("Q_HeroSoulsBriar")
              and not quest:MsgOnQuestCompleted("Q_HeroSoulsMother") do
            if not quest:NewScriptFrame() then return end
        end
        quest:DeactivateQuest("Q_HeroSoulsBriar", 0)
        quest:DeactivateQuest("Q_HeroSoulsMother", 0)
    end

    -- Soul 3: Guildmaster vs. Nostro
    if quest:GetMasterGameState("KilledBriar") then
        if not S.HeardGMMessage then
            quest:HeroReceiveMessageFromGuildMaster("TEXT_QST_B04_SCYTHE_MSG_BRIAR_DEAD", "", true, true)
            S.HeardGMMessage = true
        end
        quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_HERO_SOULS_OBJECTIVE_11", "HeroGuildComplexInside", "HeroGuildComplexInside")
    else
        if not S.HeardGMMessage then
            quest:HeroReceiveMessageFromGuildMaster("TEXT_QST_B04_BRIAR_MSG3_10", "", true, true)
            S.HeardGMMessage = true
        end
        quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_HERO_SOULS_OBJECTIVE_10", "NorthernWastes3", "NorthernWastes3")

        if (quest:GetMasterGameState("DeliveredSoul") or 0) == 1 then
            while not quest:IsRegionLoaded("NorthernWastes3") do
                if not quest:NewScriptFrame() then return end
            end
            quest:SetGuildSealRecallLocation({ x = 0.0, y = 0.0, z = 0.0 }, 0.0)
            PlayCutscene(quest, "CS_HEROSOULS_SOUL3_INTRO_BRIAR")
            quest:SetMasterGameState("DeliveredSoul", (quest:GetMasterGameState("DeliveredSoul") or 0) + 1)
            quest:FadeScreenIn()
        end
    end

    if not quest:GetMasterGameState("KilledGM")
       and not quest:GetMasterGameState("CollectedSoulFromNostro") then
        if not quest:IsQuestFailed("Q_HeroSoulsGuildmaster") then
            quest:ActivateQuest("Q_HeroSoulsGuildmaster")
            quest:DeactivateQuest("V_GuildMaster", 0)
            quest:SetGuildMasterMessages(false)
        end

        while not quest:MsgOnQuestCompleted("Q_HeroSoulsGuildmaster")
              and not quest:MsgOnQuestCompleted("Q_HeroSoulsNostro") do
            if not quest:NewScriptFrame() then return end
        end

        quest:DeactivateQuest("Q_HeroSoulsGuildmaster", 0)
        quest:DeactivateQuest("Q_HeroSoulsNostro", 0)

        if not quest:GetMasterGameState("KilledGM") then
            quest:ActivateQuest("V_GuildMaster")
            quest:SetGuildMasterMessages(true)
            local pos3 = quest:GetMasterGameState("KilledBriar")
                and EPIHS_3RD_SOUL_TALK_TO_SCYTHE
                or  EPIHS_3RD_SOUL_TALK_TO_BRIAR
            quest:SetMasterGameState("CurrentHeroSoulsPosition", pos3)
        end
    end

    -- Finale & Bronze Gate Outro
    if quest:GetMasterGameState("KilledGM") and not S.HeardJackMessage then
        SpeakJackLines(quest, { "TEXT_QST_B04_GM_DEAD_SCYTHE_MSG" })
    end

    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_HERO_SOULS_OBJECTIVE_15", "NorthernWastes3", "NorthernWastes3")
    while not quest:IsRegionLoaded("NorthernWastes3") do
        if not quest:NewScriptFrame() then return end
    end

    local outroCS = quest:GetMasterGameState("KilledBriar")
        and "CS_HEROSOULS_SOUL3_OUTRO_SCYTHE"
        or  "CS_HEROSOULS_SOUL3_OUTRO_BRIAR"
    PlayCutscene(quest, outroCS)

    if not S.HeardJackMessage then
        quest:Pause(1.0)
        SpeakJackLines(quest, { "TEXT_QST_B04_JACK_MSG1_10" })
    end
    S.HeardJackMessage = true
    quest:SetMasterGameState("DeliveredSoul", (quest:GetMasterGameState("DeliveredSoul") or 0) + 1)

    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_HERO_SOULS_OBJECTIVE_16", "NorthernWastes3", "NorthernWastes3")
    quest:SetCreatureGeneratorsEnabled("NorthernWastes3", true)

    local logEntry = quest:GetMasterGameState("KilledGM")
        and "TEXT_QST_LOG_STORY_PLATINUM_375"
        or  "TEXT_QST_LOG_STORY_PLATINUM_370"
    quest:AddLogbookStoryEntryString(logEntry)

    local dragonGate = quest:GetThingWithScriptName("DragonGate")
    if dragonGate and not dragonGate:IsNull() then
        quest:SetThingPersistent(dragonGate, true)
    end

    quest:SetQuestAsCompleted(activeQuest, true, false, false)

    while not quest:MsgOnQuestCompleted("Q_DragonBossFight") do
        if not quest:NewScriptFrame() then return end
    end
    quest:DeactivateQuestLater(activeQuest, 0)
end
