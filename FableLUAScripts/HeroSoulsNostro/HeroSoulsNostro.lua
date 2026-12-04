-- HeroSoulsNostro.lua
-- Main quest script for Q_HeroSoulsNostro
-- Ported from NScript::CQ_HeroSoulsNostroScript

local HS_TIME_PER_UNDEAD_KILLED  = 3
local HS_MAX_TIME_NOSTRO_EXPOSED = 5

HeroSoulsNostroState = HeroSoulsNostroState or {}

function HeroSoulsNostroState.Reset()
    local S = HeroSoulsNostroState
    S.SummonerCount             = 0
    S.PlayedNostroCS            = false
    S.KickedOffQuestStartScreen = false
    S.UndeadAlive               = 0
    S.NostroVulnerableTimer     = nil
    S.HS_TIME_PER_UNDEAD_KILLED = HS_TIME_PER_UNDEAD_KILLED
    S.HS_MAX_TIME_NOSTRO_EXPOSED = HS_MAX_TIME_NOSTRO_EXPOSED
end

function HeroSoulsNostroState.GetQuestName(quest)
    local q = quest:GetActiveQuestName()
    if q and q ~= "" then return q end
    return "Q_HeroSoulsNostro"
end

local function PlayCutscene(quest, cutsceneDef)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return end
    quest:RunCutsceneWithSetup(cutsceneDef, { HERO = hero }, nil, false, true, true)
end

function Init(quest)
    HeroSoulsNostroState.Reset()
    local activeQuest = HeroSoulsNostroState.GetQuestName(quest)
    quest:AddQuestRegion(activeQuest, "GraveyardCircle")
end

function OnPersist(quest, context)
    local S = HeroSoulsNostroState
    S.SummonerCount  = quest:PersistTransferInt (context, "SummonerCount",  S.SummonerCount)
    S.PlayedNostroCS = quest:PersistTransferBool(context, "PlayedNostroCS", S.PlayedNostroCS)
end

function HSN_DealWithCreatureGeneration(quest)
    local S = HeroSoulsNostroState
    while not S.KickedOffQuestStartScreen do
        if not quest:NewScriptFrame() then return end
    end

    local generator = quest:GetThingWithScriptName("HS_UndeadGenerator")
    local nostro = nil
    if generator and not generator:IsNull() then
        nostro = quest:CreateCreature("CREATURE_NOSTRO_01", generator:GetPos(), "Nostro", true)
    end

    if nostro and not nostro:IsNull() then
        quest:AddQuestInfoBarHealth(nostro, { R = 0, G = 255, B = 0, A = 255 }, "HUD_QUEST_ICON_UNDEAD_GENERAL", 1.0)
        quest:DisplayQuestInfo(true)
    end

    local graves = quest:GetAllThingsWithScriptName("HSUndeadHere") or {}
    if #graves > 0 then
        for _ = 1, 8 do
            local g = graves[math.random(1, #graves)]
            if g and not g:IsNull() then
                quest:CreateCreature("CREATURE_UNDEAD_NOSTRO_MINION", g:GetPos(), "SUMMONED_CREATURE", true)
            end
        end
    end

    local spawnDelay = quest:RegisterTimer()
    quest:SetTimer(spawnDelay, 1)

    while nostro and not nostro:IsNull() and nostro:IsAlive() do
        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(spawnDelay)
            return
        end
        if quest:GetTimer(spawnDelay) == 0 and S.UndeadAlive < 8 and #graves > 0 then
            local g = graves[math.random(1, #graves)]
            if g and not g:IsNull() then
                quest:CreateCreature("CREATURE_UNDEAD_NOSTRO_MINION", g:GetPos(), "SUMMONED_CREATURE", true)
            end
            quest:SetTimer(spawnDelay, 3)
        end
    end

    quest:DeregisterTimer(spawnDelay)
end

function HSN_WatchForNostroHit(quest)
    local nostro = quest:GetThingWithScriptName("Nostro")
    while (not nostro or nostro:IsNull() or not nostro:IsAlive())
          and not quest:GetMasterGameState("CollectedSoulFromNostro") do
        if not quest:NewScriptFrame() then return end
        nostro = quest:GetThingWithScriptName("Nostro")
    end
    if not nostro or nostro:IsNull() or not nostro:IsAlive() then return end

    local thresholdHealth = quest:GetHealth(nostro) - 100.0
    local hintTimer = quest:RegisterTimer()
    quest:SetTimer(hintTimer, 80)

    while nostro:IsAlive() and quest:GetHealth(nostro) > thresholdHealth do
        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(hintTimer)
            return
        end
        if quest:GetTimer(hintTimer) == 0 then
            local hero = quest:GetHero()
            local cid = quest:AddNewConversation(nostro, false, false)
            if hero and not hero:IsNull() then
                quest:AddPersonToConversation(cid, hero)
            end
            quest:AddLineToConversation(cid, "TEXT_QST_B04_GM_MSG_NOSTRO", nostro, hero, false)
            break
        end
    end

    quest:DeregisterTimer(hintTimer)
end

function Main(quest)
    local S = HeroSoulsNostroState
    local activeQuest = S.GetQuestName(quest)

    S.NostroVulnerableTimer = quest:RegisterTimer()
    quest:SetTimer(S.NostroVulnerableTimer, 0)

    quest:AddEntityBinding("SummonerToKill",         "HeroSoulsNostro/Entities/SummonerToKill")
    quest:AddEntityBinding("GuardNearGraveyardPath", "HeroSoulsNostro/Entities/GuardNearGraveyardPath")
    quest:AddEntityBinding("UndeadSoldier",          "HeroSoulsNostro/Entities/UndeadSoldier")
    quest:AddEntityBinding("Nostro",                 "HeroSoulsNostro/Entities/Nostro")
    quest:AddEntityBinding("SUMMONED_CREATURE",      "HeroSoulsNostro/Entities/SUMMONED_CREATURE")
    quest:FinalizeEntityBindings()

    while not quest:IsRegionLoaded("GraveyardCircle") do
        if not quest:NewScriptFrame() then return end
    end

    PlayCutscene(quest, "CS_HEROSOULS_SOUL3_NOSTRO_START")
    quest:GiveHeroQuestCardDirectly("OBJECT_QUEST_CARD_HERO_SOULS_NOSTRO", activeQuest, true)
    quest:KickOffQuestStartScreen(activeQuest, true, false)
    S.KickedOffQuestStartScreen = true
    quest:SetQuestCardObjective("Q_HeroSouls", "TEXT_QUEST_HERO_SOULS_OBJECTIVE_13", "GraveyardCircle", "Graveyard")

    quest:CreateThread("HSN_DealWithCreatureGeneration")
    quest:CreateThread("HSN_WatchForNostroHit")
    quest:FadeScreenIn()

    while not quest:GetMasterGameState("CollectedSoulFromNostro") do
        if not quest:NewScriptFrame() then return end
    end

    quest:Pause(1.0)
    PlayCutscene(quest, "CS_HEROSOULS_SOUL3_NOSTRO_SUCCESS")
    quest:AddLogbookStoryEntryString("TEXT_QST_LOG_STORY_PLATINUM_370")
    quest:SetQuestAsCompleted(activeQuest, true, true, true)
    quest:FadeScreenIn()

    if S.NostroVulnerableTimer then
        quest:DeregisterTimer(S.NostroVulnerableTimer)
        S.NostroVulnerableTimer = nil
    end
end
