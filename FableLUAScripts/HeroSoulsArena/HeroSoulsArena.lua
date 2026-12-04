-- HeroSoulsArena.lua
-- Main quest script for Q_HeroSoulsArena
-- Ported from NScript::CQ_HeroSoulsArenaScript

local MUSIC_SET_ARENA_FIGHT = 34

local HERO_SOULS_ROUNDS = {
    [0] = {
        {
            { count = 1, creature = "CREATURE_MINION_WARDOG",   location = "HSSouthEast" },
            { count = 1, creature = "CREATURE_EARTH_TROLL",     location = "HSSouth" },
        },
        {
            { count = 2, creature = "CREATURE_ROCK_TROLL_START_STANDING", location = "HSTroll" },
            { count = 2, creature = "CREATURE_MINION_WARDOG",             location = "HSBalverine" },
            { count = 2, creature = "CREATURE_MINION_DREADWINGS",         location = "HSMinion" },
        },
    },
    [1] = {
        {
            { count = 2, creature = "CREATURE_BALVERINE_01",   location = "HSBalverine" },
            { count = 2, creature = "CREATURE_MINION_WARDOG",  location = "HSMinion" },
        },
        {
            { count = 3, creature = "CREATURE_BALVERINE_01",       location = "HSBalverine" },
            { count = 3, creature = "CREATURE_MINION_DREADWINGS",   location = "HSMinion" },
        },
    },
    [2] = {
        {
            { count = 3, creature = "CREATURE_MINION_DREADWINGS", location = "HSMinion" },
        },
        {
            { count = 2, creature = "CREATURE_SUMMONER_01",       location = "HSTroll" },
            { count = 4, creature = "CREATURE_MINION_DREADWINGS", location = "HSMinion" },
        },
    },
}

local JACK_WAVE_SPEECHES = {
    [1] = "TEXT_QST_B04_JACK_WAVE_ONE",
    [2] = "TEXT_QST_B04_JACK_WAVE_TWO",
    [3] = "TEXT_QST_B04_JACK_WAVE_THREE",
    [4] = "TEXT_QST_B04_JACK_WAVE_FOUR",
    [5] = "TEXT_QST_B04_JACK_WAVE_FIVE",
    [6] = "TEXT_QST_B04_JACK_WAVE_SIX",
    [7] = "TEXT_QST_B04_JACK_WAVE_SEVEN",
    [8] = "TEXT_QST_B04_JACK_ARENA_VICTORY",
}

HeroSoulsArenaState = HeroSoulsArenaState or {}

function HeroSoulsArenaState.Reset()
    local S = HeroSoulsArenaState
    S.CreatureCount      = 0
    S.PlayedArenaCS      = false
    S.PlayerHitSummoner1 = false
    S.PlayerHitSummoner2 = false
    S.PlayerAttacksGuard = false
    S.JackTauntNearHOH   = false
    S.FirstWaveAttack    = false
    S.PlayedHoHCS        = false
    S.ArenaLevelReached  = 0
    S.GuardChatTimer     = nil
end

function HeroSoulsArenaState.GetQuestName(quest)
    local q = quest:GetActiveQuestName()
    if q and q ~= "" then return q end
    return "Q_HeroSoulsArena"
end

function HeroSoulsArenaState.PlayCutscene(quest, cutsceneDef)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return end
    quest:RunCutsceneWithSetup(cutsceneDef, { HERO = hero }, nil, false, true, true)
end

local function SpeakJackLine(quest, tag)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return end
    local cid = quest:AddNewConversation(hero, false, false)
    quest:AddLineToConversation(cid, tag, hero, hero, false)
end

function Init(quest)
    HeroSoulsArenaState.Reset()
    local activeQuest = HeroSoulsArenaState.GetQuestName(quest)
    quest:AddQuestRegion(activeQuest, "Arena")
end

function OnPersist(quest, context)
    local S = HeroSoulsArenaState
    S.CreatureCount     = quest:PersistTransferInt (context, "CreatureCount",     S.CreatureCount)
    S.PlayedArenaCS     = quest:PersistTransferBool(context, "PlayedArenaCS",     S.PlayedArenaCS)
    S.PlayedHoHCS       = quest:PersistTransferBool(context, "PlayedHoHCS",       S.PlayedHoHCS)
    S.JackTauntNearHOH  = quest:PersistTransferBool(context, "JackTauntNearHOH",  S.JackTauntNearHOH)
    S.ArenaLevelReached = quest:PersistTransferInt (context, "ArenaLevelReached", S.ArenaLevelReached)
end

function HSA_WatchForAudioInArena(quest)
    local musicOn = false
    while quest:NewScriptFrame() do
        local inArenaSide = quest:IsRegionLoaded("ArenaCells") or quest:IsRegionLoaded("ArenaHallOfHeroes")
        if not musicOn and inArenaSide then
            musicOn = true
            quest:OverrideMusic(MUSIC_SET_ARENA_FIGHT, false, false)
        elseif musicOn and not inArenaSide then
            musicOn = false
            quest:StopOverrideMusic(false)
        end
    end
end

function HSA_WatchArenaCellsToTurnOffVillage(quest)
    while true do
        while not quest:IsRegionLoaded("ArenaCells") do
            if not quest:NewScriptFrame() then return end
        end
        local village = quest:GetThingWithScriptName("VILLAGE_ARENACELLS")
        if village and not village:IsNull() then
            quest:SetVillageLimbo(village, true)
        end
        while quest:IsRegionLoaded("ArenaCells") do
            if not quest:NewScriptFrame() then return end
        end
        if not quest:NewScriptFrame() then return end
    end
end

function HSA_WatchForRoundsInArena(quest)
    local S = HeroSoulsArenaState
    local jackTauntsTimer = quest:RegisterTimer()
    local waveNumber = 1
    local nonSpecificTauntsSaid = 0

    for roundIdx = 0, 2 do
        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(jackTauntsTimer)
            return
        end

        local round = HERO_SOULS_ROUNDS[roundIdx]
        for waveIdx, wave in ipairs(round) do
            if waveIdx > 1 then
                SpeakJackLine(quest, JACK_WAVE_SPEECHES[waveNumber] or "TEXT_QST_B04_JACK_WAVE_ONE")
                quest:Pause(3.0)
            end

            quest:SetTimer(jackTauntsTimer, 20)

            for _, entry in ipairs(wave) do
                local spawnMarkers = nil
                if entry.count > 1 then
                    spawnMarkers = quest:GetAllThingsWithScriptName(entry.location) or {}
                end
                for k = 1, entry.count do
                    quest:SetCreatureCreationDelayFrames(1)
                    if entry.count <= 1 then
                        local marker = quest:GetThingWithScriptName(entry.location)
                        if marker and not marker:IsNull() then
                            quest:CreateCreature(entry.creature, marker:GetPos(), "HeroSoulsEnemy", true)
                        end
                    else
                        local marker = spawnMarkers and spawnMarkers[k]
                        if marker and not marker:IsNull() then
                            quest:CreateCreature(entry.creature, marker:GetPos(), "HeroSoulsEnemy", true)
                        end
                    end
                    quest:ResetCreatureCreationDelayFrames()
                end
            end

            while S.CreatureCount > 0 do
                if not quest:NewScriptFrame() then
                    quest:DeregisterTimer(jackTauntsTimer)
                    return
                end

                local t = quest:GetTimer(jackTauntsTimer)
                if nonSpecificTauntsSaid > 2 and t == 0 then
                    if math.random(0, 3) == 0 then
                        nonSpecificTauntsSaid = 0
                    end
                end

                if t == 0 then
                    local tauntTag = ""
                    if quest:GetHeroHealth() < 60.0 and math.random(0, 1) == 0 then
                        tauntTag = "TEXT_QST_B04_JACK_HEALTH_TAUNT"
                    elseif quest:GetPlayerCreatureCombatMultiplier() < 8 and math.random(0, 3) == 0 then
                        tauntTag = "TEXT_QST_B04_JACK_MULTIPLIER_TAUNT"
                    elseif nonSpecificTauntsSaid == 0 then
                        tauntTag = "TEXT_QST_B04_JACK_CARD_TAUNT"
                    end

                    if tauntTag ~= "" then
                        SpeakJackLine(quest, tauntTag)
                    end
                    quest:SetTimer(jackTauntsTimer, 20)
                    nonSpecificTauntsSaid = nonSpecificTauntsSaid + 1
                end
            end

            waveNumber = waveNumber + 1
        end

        if roundIdx == 0 then
            HeroSoulsArenaState.PlayCutscene(quest, "CS_HEROSOULS_SOUL1_ARENA_WAVE_THREE")
        elseif roundIdx == 1 then
            HeroSoulsArenaState.PlayCutscene(quest, "CS_HEROSOULS_SOUL1_ARENA_WAVE_FIVE")
        end
    end

    quest:SetMasterGameState("CollectedSoulFromArena", true)
    quest:DeregisterTimer(jackTauntsTimer)
end

function Main(quest)
    local S = HeroSoulsArenaState
    S.GuardChatTimer = quest:RegisterTimer()
    quest:SetTimer(S.GuardChatTimer, 0)

    quest:AddEntityBinding("NotForODG",             "HeroSoulsArena/Entities/NotForODG")
    quest:AddEntityBinding("SummonerToKill",        "HeroSoulsArena/Entities/SummonerToKill")
    quest:AddEntityBinding("ArenaHeroGate",         "HeroSoulsArena/Entities/ArenaHeroGate")
    quest:AddEntityBinding("HOHGuard",              "HeroSoulsArena/Entities/HOHGuard")
    quest:AddEntityBinding("Summoner1",             "HeroSoulsArena/Entities/Summoner1")
    quest:AddEntityBinding("Summoner2",             "HeroSoulsArena/Entities/Summoner2")
    quest:AddEntityBinding("HeroSoulsEnemy",        "HeroSoulsArena/Entities/HeroSoulsEnemy")
    quest:AddEntityBinding("BlockedEntrance",       "HeroSoulsArena/Entities/BlockedEntrance")
    quest:AddEntityBinding("DyingVillager",         "HeroSoulsArena/Entities/DyingVillager")
    quest:AddEntityBinding("HSA_ScreamingVillager", "HeroSoulsArena/Entities/HSA_ScreamingVillager")
    quest:FinalizeEntityBindings()

    if S.ArenaLevelReached == 0 then
        while not quest:IsRegionLoaded("ArenaExterior") do
            if not quest:NewScriptFrame() then return end
        end
        local arenaDoor = quest:GetThingWithScriptName("ArenaExtToHallOfHeroes")
        if arenaDoor and not arenaDoor:IsNull() then
            quest:SetThingAsUsable(arenaDoor, true)
            quest:SetThingPersistent(arenaDoor, true)
        end
        S.ArenaLevelReached = 1
    end

    quest:CreateThread("HSA_WatchForAudioInArena")

    if not S.PlayedHoHCS then
        while not quest:IsRegionLoaded("ArenaHallOfHeroes") do
            if not quest:NewScriptFrame() then return end
        end
        HeroSoulsArenaState.PlayCutscene(quest, "CS_HEROSOULS_SOUL1_ARENA_GUARDS")
        S.PlayedHoHCS = true
        S.ArenaLevelReached = 2
    end

    quest:CreateThread("HSA_WatchArenaCellsToTurnOffVillage")

    if not S.JackTauntNearHOH then
        quest:Pause(3.0)
        SpeakJackLine(quest, "TEXT_QST_B04_JACK_MSG_PRE_ARENA")
        S.JackTauntNearHOH = true
    end

    if S.ArenaLevelReached == 2 then
        while not quest:IsRegionLoaded("ArenaCells") do
            if not quest:NewScriptFrame() then return end
        end
        local cellsToArena = quest:GetThingWithScriptName("CellsExitToArena")
        local cellsToHOH   = quest:GetThingWithScriptName("CellsExitToHOH")
        if cellsToArena and not cellsToArena:IsNull() then
            quest:SetThingAsUsable(cellsToArena, true)
            quest:SetThingPersistent(cellsToArena, true)
        end
        if cellsToHOH and not cellsToHOH:IsNull() then
            quest:SetThingAsUsable(cellsToHOH, true)
            quest:SetThingPersistent(cellsToHOH, true)
        end
        S.ArenaLevelReached = 3
    end

    local activeQuest = S.GetQuestName(quest)

    while not quest:GetMasterGameState("KilledThunder") do
        if not quest:NewScriptFrame() then break end

        if not S.PlayedArenaCS and quest:IsRegionLoaded("Arena") then
            HeroSoulsArenaState.PlayCutscene(quest, "CS_HEROSOULS_SOUL1_ARENA_START")
            S.PlayedArenaCS = true
            quest:GiveHeroQuestCardDirectly("OBJECT_QUEST_CARD_HERO_SOULS_ARENA", activeQuest, true)
            quest:KickOffQuestStartScreen(activeQuest, true, false)
            quest:SetQuestCardObjective("Q_HeroSouls", "TEXT_QUEST_HERO_SOULS_OBJECTIVE_04", "Arena", "KnotholeGlade")
            quest:TransitionToTheme("ENVIRONMENT_WITCHWOOD", 0.5)

            local bodyguards = quest:GetAllThingsWithScriptName("BodyGuard") or {}
            local bg1 = quest:GetThingWithScriptName("Bodyguard1")
            local bg2 = quest:GetThingWithScriptName("Bodyguard2")
            if #bodyguards >= 1 and bg1 and not bg1:IsNull() then
                quest:EntityTeleportToThing(bodyguards[1], bg1, false)
            end
            if #bodyguards >= 2 and bg2 and not bg2:IsNull() then
                quest:EntityTeleportToThing(bodyguards[2], bg2, false)
            end

            quest:FadeScreenIn()
            quest:Pause(0.5)
            S.FirstWaveAttack = true
            quest:CreateThread("HSA_WatchForRoundsInArena")
        end

        if quest:GetMasterGameState("CollectedSoulFromArena") then
            HeroSoulsArenaState.PlayCutscene(quest, "CS_HEROSOULS_SOUL1_ARENA_SUCCESS")
            quest:ResetToDefaultTheme(0.2)
            break
        end
    end

    if quest:GetMasterGameState("CollectedSoulFromArena") then
        quest:AddLogbookStoryEntryString("TEXT_QST_LOG_STORY_PLATINUM_350")
        quest:SetQuestAsCompleted(activeQuest, true, true, true)
    end

    if S.GuardChatTimer then
        quest:DeregisterTimer(S.GuardChatTimer)
        S.GuardChatTimer = nil
    end
end
