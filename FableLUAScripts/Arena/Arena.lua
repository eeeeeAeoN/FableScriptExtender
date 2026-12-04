-- Arena.lua
-- Main quest script for Q_Arena
-- Ported from NScript::CQ_ArenaScript

local SCRIPT_AI_PRIORITY_HIGHEST    = 5
local CUTSCENE_BEHAVIOUR_PAUSED     = 2
local HERO_ABILITY_HEAL_LIFE_SPELL  = 14

local TITLE_NONE           = 0
local TITLE_REAPER         = 1
local TITLE_SHADOWHUNTER   = 2
local TITLE_MALEFICUS      = 3
local TITLE_DEATHBRINGER   = 4
local TITLE_ASSASSIN       = 5
local TITLE_NECROMANCER    = 6
local TITLE_AVATAR         = 7
local TITLE_PILGRIM        = 8
local TITLE_LIBERATOR      = 9
local TITLE_PALADIN        = 10
local TITLE_DRUID          = 11
local TITLE_RANGER         = 12
local TITLE_RUNEMASTER     = 13
local TITLE_HOOD           = 14
local TITLE_GLADIATOR      = 15
local TITLE_SABRE          = 16
local TITLE_ARROWDODGER    = 17
local TITLE_PIEMASTER      = 18
local TITLE_CHICKEN_CHASER = 19
local TITLE_ARSEFACE       = 20

local TITLE_SUFFIX = {
    [TITLE_ARROWDODGER]    = "01",
    [TITLE_ARSEFACE]       = "02",
    [TITLE_ASSASSIN]       = "03",
    [TITLE_AVATAR]         = "04",
    [TITLE_CHICKEN_CHASER] = "05",
    [TITLE_DEATHBRINGER]   = "06",
    [TITLE_DRUID]          = "07",
    [TITLE_GLADIATOR]      = "08",
    [TITLE_HOOD]           = "09",
    [TITLE_LIBERATOR]      = "10",
    [TITLE_MALEFICUS]      = "11",
    [TITLE_NECROMANCER]    = "12",
    [TITLE_PALADIN]        = "13",
    [TITLE_PIEMASTER]      = "14",
    [TITLE_PILGRIM]        = "15",
    [TITLE_RANGER]         = "16",
    [TITLE_REAPER]         = "17",
    [TITLE_RUNEMASTER]     = "18",
    [TITLE_SABRE]          = "19",
    [TITLE_SHADOWHUNTER]   = "20",
}

local MUSIC_SET_BOSS             = 23
local MUSIC_SET_ARENA_FANFARE_01 = 35
local MUSIC_SET_ARENA_FANFARE_02 = 36
local MUSIC_SET_ARENA_FANFARE_03 = 37
local MUSIC_SET_ARENA_FANFARE_04 = 38
local MUSIC_SET_ARENA_FANFARE_05 = 39
local MUSIC_SET_ARENA_FANFARE_06 = 40
local MUSIC_SET_ARENA_FANFARE_07 = 41
local MUSIC_SET_ARENA_FANFARE_08 = 42
local MUSIC_SET_ARENA_FANFARE_09 = 43
local MUSIC_SET_ARENA_FANFARE_10 = 44

local ARENA_CROWD_SHOUT_DELAY        = 5
local ARENA_CROWD_SHOUT_DELAY_RANDOM = 3
local ARENA_SPARE_WHISPER_MORALITY   = 0.08

local REWARD_OBJECTS = {
    "OBJECT_GOLD_20",
    "OBJECT_GOLD_50",
    "OBJECT_GOLD_100",
    "OBJECT_GOLD_10",
    "OBJECT_GOLD_10",
    "OBJECT_ROSE_RED_01",
}

ArenaState = ArenaState or {}

function ArenaState.Reset()
    local S = ArenaState
    S.ChamLeaving              = false
    S.ArenaRound               = 0
    S.ArenaRoundWave           = 0
    S.PlayerLeaving            = false
    S.PlayerWon                = false
    S.TotalCreatures           = { [0] = 0, [1] = 0, [2] = 0 }
    S.ExtraCreatures           = 0
    S.MissionSucceeded         = false
    S.MissionFailed            = false
    S.GoldMultiplier           = 0
    S.GoldTotal                = 0
    S.InHitCutsceneAlready     = false
    S.NeedBertForSpeech        = false
    S.NewCrowdHappiness        = 0
    S.NewCrowdBaseLevel        = 0
    S.NewCrowdPoints           = 200
    S.PauseCrowdChecker        = true
    S.ArenaSpawnNeeded         = {}
    for i = 0, 15 do S.ArenaSpawnNeeded[i] = false end
    S.FinalBattleCS            = false
    S.ArenaState               = 0
    S.WhisperNeededForCutscene = true
    S.GlobalCrowdTimer         = -1
    S.CellsVillage             = nil
    S.Whisper                  = nil
    S.CrowdLoopTags            = {}
    S.ArenaRounds              = {}
end

function ArenaState.GetQuestName(quest)
    local q = quest:GetActiveQuestName()
    if q and q ~= "" then return q end
    return "Q_Arena"
end

function ArenaState.TotalRemainingCreatures()
    local S = ArenaState
    return (S.TotalCreatures[0] or 0) + (S.TotalCreatures[1] or 0) + (S.TotalCreatures[2] or 0)
end

function ArenaState.HitByHero(me)
    if not me or me:IsNull() then return false end
    if me:MsgIsHitBy("SCRIPT_NAME_HERO") then return true end
    if me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
       and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO") then
        return true
    end
    return false
end

function ArenaState.SpeakCellsNPC(quest, me, hero, line, selectMode)
    if not me or me:IsNull() or not hero or hero:IsNull() then return end
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
    quest:StartMovieSequence("")
    quest:PauseAllNonScriptedEntities(true)
    if quest:GetHealth(me) > 0.0 then
        me:Speak(hero, line, selectMode or 0, false, true, false)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then break end
        end
    end
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    me:ReleaseControl()
end

function ArenaState.HandleCellsNPCHit(quest, me, hero, line, keepControl)
    local S = ArenaState
    if S.InHitCutsceneAlready then return end
    S.InHitCutsceneAlready = true

    if not keepControl then
        while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                S.InHitCutsceneAlready = false
                return
            end
        end
    end

    quest:StartMovieSequence("")
    quest:PauseAllNonScriptedEntities(true)
    if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
        me:Speak(hero, line, 0, false, true, false)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then break end
        end
    end
    quest:ModifyThingHealth(me, 10000.0, false)
    if hero and not hero:IsNull() then
        quest:EntitySetThingAsAllyOfThing(me, hero)
        quest:EntitySetThingAsAllyOfThing(hero, me)
    end
    S.InHitCutsceneAlready = false
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    if not keepControl then
        me:ReleaseControl()
    end
end

local function InitialiseVariables()
    local S = ArenaState
    S.CrowdLoopTags = {
        [0] = { [0] = "ARENA_HECKLE_SMALL_LOOP",  [1] = "ARENA_CHANT_LOOP", [2] = "ARENA_APPLAUSE_SMALL_LOOP",  [3] = "ARENA_CHEER_CROWD", [4] = "ARENA_AWWW" },
        [1] = { [0] = "ARENA_HECKLE_SMALL_LOOP",  [1] = "ARENA_CHANT_LOOP", [2] = "ARENA_APPLAUSE_MEDIUM_LOOP", [3] = "ARENA_CHEER_CROWD", [4] = "ARENA_AWWW" },
        [2] = { [0] = "ARENA_HECKLE_MEDIUM_LOOP", [1] = "ARENA_CHANT_LOOP", [2] = "ARENA_APPLAUSE_BIG_LOOP",    [3] = "ARENA_CHEER_CROWD", [4] = "ARENA_AWWW" },
        [3] = { [0] = "ARENA_HECKLE_BIG_LOOP",    [1] = "ARENA_CHANT_LOOP", [2] = "ARENA_APPLAUSE_BIG_LOOP",    [3] = "ARENA_CHEER_CROWD", [4] = "ARENA_AWWW" },
    }

    local function wave(...)
        local creatures = {}
        local args = { ... }
        for idx, c in ipairs(args) do
            creatures[idx - 1] = c
        end
        return { NumWaveCreatures = #args, ShortWave = false, Creatures = creatures }
    end
    local function cr(def, count, score, hud)
        return { CreatureType = def, NumCreatures = count, DeathScore = score, HUDType = hud }
    end

    S.ArenaRounds = {
        [0] = {
            NumWaves = 4,
            Waves = {
                [0] = wave(cr("CREATURE_HORNET_01",     5, 2, "HUD_QUEST_ICON_HORNET")),
                [1] = wave(cr("CREATURE_HORNET_01",     8, 2, "HUD_QUEST_ICON_HORNET")),
                [2] = wave(cr("CREATURE_HORNET_LEV_02", 8, 3, "HUD_QUEST_ICON_HORNET")),
                [3] = wave(cr("CREATURE_HORNET_LEV_03", 8, 4, "HUD_QUEST_ICON_HORNET")),
            },
        },
        [1] = {
            NumWaves = 4,
            Waves = {
                [0] = wave(cr("CREATURE_HOBBE_GRUNT", 3, 5, "HUD_QUEST_ICON_HOBBE"), cr("CREATURE_HOBBE_SPELLCASTER", 2, 6, "HUD_QUEST_ICON_HOBBE_02")),
                [1] = wave(cr("CREATURE_HOBBE_GRUNT", 5, 5, "HUD_QUEST_ICON_HOBBE"), cr("CREATURE_HOBBE_SPELLCASTER", 2, 6, "HUD_QUEST_ICON_HOBBE_02")),
                [2] = wave(cr("CREATURE_HOBBE_GRUNT", 4, 5, "HUD_QUEST_ICON_HOBBE"), cr("CREATURE_HOBBE_SPELLCASTER", 2, 6, "HUD_QUEST_ICON_HOBBE_02"), cr("CREATURE_HOBBE_LIEUTENANT", 1, 6, "HUD_QUEST_ICON_HOBBE_03")),
                [3] = wave(cr("CREATURE_HOBBE_GRUNT", 3, 5, "HUD_QUEST_ICON_HOBBE"), cr("CREATURE_HOBBE_SPELLCASTER", 2, 6, "HUD_QUEST_ICON_HOBBE_02"), cr("CREATURE_HOBBE_LIEUTENANT", 3, 6, "HUD_QUEST_ICON_HOBBE_03")),
            },
        },
        [2] = {
            NumWaves = 4,
            Waves = {
                [0] = wave(cr("CREATURE_BALVERINE_01", 3, 9, "HUD_ICON_BALVERINE_PELT")),
                [1] = wave(cr("CREATURE_BALVERINE_01", 5, 9, "HUD_ICON_BALVERINE_PELT")),
                [2] = wave(cr("CREATURE_BALVERINE_01", 5, 9, "HUD_ICON_BALVERINE_PELT"), cr("CREATURE_FULLMOON_BALVERINE", 1, 15, "HUD_QUEST_ICON_WHITE_BALVERINE")),
                [3] = wave(cr("CREATURE_BALVERINE_01", 6, 9, "HUD_ICON_BALVERINE_PELT"), cr("CREATURE_FULLMOON_BALVERINE", 2, 15, "HUD_QUEST_ICON_WHITE_BALVERINE")),
            },
        },
        [3] = {
            NumWaves = 4,
            Waves = {
                [0] = wave(cr("CREATURE_OK_UNDEAD_SOLDIER_SWORD_NO_FX", 8, 5, "HUD_QUEST_ICON_UNDEAD")),
                [1] = wave(cr("CREATURE_OK_UNDEAD_SOLDIER_SWORD_NO_FX", 6, 5, "HUD_QUEST_ICON_UNDEAD"), cr("CREATURE_OK_UNDEAD_LIEUTENANT_NO_FX", 2, 7, "HUD_QUEST_ICON_UNDEAD_LIEUTENANT")),
                [2] = wave(cr("CREATURE_OK_UNDEAD_SOLDIER_SWORD_NO_FX", 4, 5, "HUD_QUEST_ICON_UNDEAD"), cr("CREATURE_OK_UNDEAD_LIEUTENANT_NO_FX", 4, 7, "HUD_QUEST_ICON_UNDEAD_LIEUTENANT")),
                [3] = wave(cr("CREATURE_OK_UNDEAD_LIEUTENANT_NO_FX",    8, 5, "HUD_QUEST_ICON_UNDEAD")),
            },
        },
        [4] = {
            NumWaves = 4,
            Waves = {
                [0] = wave(cr("CREATURE_BANDIT_GRUNT_LEVEL2",  4,  9, "HUD_QUEST_ICON_BANDIT_03"), cr("CREATURE_BANDIT_ARCHER_LEVEL2", 2,  9, "HUD_QUEST_ICON_BANDIT_02")),
                [1] = wave(cr("CREATURE_BANDIT_ARCHER_LEVEL2", 4,  9, "HUD_QUEST_ICON_BANDIT_03"), cr("CREATURE_BANDIT_LEADER_LEVEL2", 4, 10, "HUD_QUEST_ICON_BANDIT_04")),
                [2] = wave(cr("CREATURE_BANDIT_GRUNT_LEVEL3",  4, 10, "HUD_QUEST_ICON_BANDIT_04"), cr("CREATURE_ASSASSIN",             4, 11, "HUD_QUEST_ICON_BANDIT_06")),
                [3] = wave(cr("CREATURE_BANDIT_ARCHER_LEVEL3", 4, 10, "HUD_QUEST_ICON_BANDIT_04"), cr("CREATURE_BANDIT_LEADER_LEVEL3", 4, 11, "HUD_QUEST_ICON_BANDIT_06")),
            },
        },
        [5] = {
            NumWaves = 1,
            Waves = {
                [0] = wave(cr("CREATURE_EARTH_TROLL_START_STANDING", 2, 40, "")),
            },
        },
        [6] = {
            NumWaves = 1,
            Waves = {
                [0] = wave(cr("CREATURE_ROCK_TROLL_START_STANDING", 2, 50, "")),
            },
        },
        [7] = {
            NumWaves = 1,
            Waves = {
                [0] = wave(cr("CREATURE_SCORPION_KING", 1, 100, "")),
            },
        },
    }
end

local function GetFanfareMusic(n)
    local fanfares = {
        [0] = MUSIC_SET_ARENA_FANFARE_01,
        [1] = MUSIC_SET_ARENA_FANFARE_02,
        [2] = MUSIC_SET_ARENA_FANFARE_03,
        [3] = MUSIC_SET_ARENA_FANFARE_04,
        [4] = MUSIC_SET_ARENA_FANFARE_05,
        [5] = MUSIC_SET_ARENA_FANFARE_06,
        [6] = MUSIC_SET_ARENA_FANFARE_07,
        [7] = MUSIC_SET_ARENA_FANFARE_08,
        [8] = MUSIC_SET_ARENA_FANFARE_09,
        [9] = MUSIC_SET_ARENA_FANFARE_10,
    }
    return fanfares[n] or MUSIC_SET_ARENA_FANFARE_01
end

local function GetEndRoundQuestion(mult)
    if mult >= 0 and mult <= 7 then
        return "TEXT_QST_005_V2_ARENA_END_ROUND_QUESTION_" .. tostring(mult + 1)
    end
    return "TEXT_QST_005_V2_ARENA_END_ROUND_QUESTION"
end

local function GivePrizeFund(quest)
    local S = ArenaState
    local prizes = {
        [0] = { 100,   "TEXT_QST_005_V2_ARENA_KEEPER_POST_ROUND1_PRIZE", "TEXT_QST_005_V2_ARENA_KEEPER_POST_ROUND1_PRIZE_LATER" },
        [1] = { 500,   "TEXT_QST_005_V2_ARENA_KEEPER_POST_ROUND2_PRIZE", "TEXT_QST_005_V2_ARENA_KEEPER_POST_ROUND2_PRIZE_LATER" },
        [2] = { 1000,  "TEXT_QST_005_V2_ARENA_KEEPER_POST_ROUND3_PRIZE", "TEXT_QST_005_V2_ARENA_KEEPER_POST_ROUND3_PRIZE_LATER" },
        [3] = { 2000,  "TEXT_QST_005_V2_ARENA_KEEPER_POST_ROUND4_PRIZE", "TEXT_QST_005_V2_ARENA_KEEPER_POST_ROUND4_PRIZE_LATER" },
        [4] = { 3000,  "TEXT_QST_005_V2_ARENA_KEEPER_POST_ROUND5_PRIZE", "TEXT_QST_005_V2_ARENA_KEEPER_POST_ROUND5_PRIZE_LATER" },
        [5] = { 4000,  "TEXT_QST_005_V2_ARENA_KEEPER_POST_ROUND6_PRIZE", "TEXT_QST_005_V2_ARENA_KEEPER_POST_ROUND6_PRIZE_LATER" },
        [6] = { 8000,  "TEXT_QST_005_V2_ARENA_KEEPER_POST_ROUND7_PRIZE", "TEXT_QST_005_V2_ARENA_KEEPER_POST_ROUND7_PRIZE_LATER" },
        [7] = { 10000, "TEXT_QST_005_V2_ARENA_KEEPER_POST_ROUND8_PRIZE", "TEXT_QST_005_V2_ARENA_KEEPER_POST_ROUND8_PRIZE_LATER" },
    }
    local entry = prizes[S.GoldMultiplier]
    local line1, line2 = "", ""
    if entry then
        S.GoldTotal = S.GoldTotal + entry[1]
        line1 = entry[2]
        line2 = entry[3]
    end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        local cid = quest:AddNewConversation(hero, true, false)
        quest:AddPersonToConversation(cid, hero)
        if line1 ~= "" then quest:AddLineToConversation(cid, line1, hero, hero, false) end
        if line2 ~= "" then quest:AddLineToConversation(cid, line2, hero, hero, false) end
        while quest:IsConversationActive(cid) do
            if not quest:NewScriptFrame() then return end
        end
    end
end

local function AnimateCrowd(quest)
    local anims = {
        "CHEER_LOOP_01", "CHEER_LOOP_02", "CLAP_LOOP_02",
        "SHOUT_LOOP_01", "THUMBS_DOWN_LOOP_01", "WAVE_LOOP_01"
    }
    local members = quest:GetAllThingsWithScriptName("AudienceMember")
    if type(members) ~= "table" then return end
    for _, member in ipairs(members) do
        if member and not member:IsNull() and member:IsAlive() then
            quest:EntityPlayObjectAnimation(member, anims[math.random(1, #anims)], true)
            quest:EntitySetCutsceneBehaviour(member, CUTSCENE_BEHAVIOUR_PAUSED)
        end
    end
end

local function SpeakAnnouncer2D(quest, line)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return end
    local cid = quest:AddNewConversation(hero, true, false)
    quest:AddPersonToConversation(cid, hero)
    quest:AddLineToConversation(cid, line, hero, hero, false)
    while quest:IsConversationActive(cid) do
        if not quest:NewScriptFrame() then return end
    end
end

local function SpeakAnnouncer2D_NoWait(quest, line)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return end
    local cid = quest:AddNewConversation(hero, false, false)
    quest:AddLineToConversation(cid, line, hero, hero, false)
end

local function PlayWave(quest)
    local S = ArenaState
    local roundDef = S.ArenaRounds[S.ArenaRound]
    if not roundDef then return end
    local waveDef = roundDef.Waves[S.ArenaRoundWave]
    if not waveDef then return end

    local bigSpawnPoint = quest:GetThingWithScriptName("BigCreatureSpawnPoint")
    S.PauseCrowdChecker = false

    -- Countdown between waves/rounds (after round 0 wave 0)
    if not waveDef.ShortWave and (S.ArenaRound > 0 or S.ArenaRoundWave > 0) then
        SpeakAnnouncer2D_NoWait(quest, "TEXT_QST_005_V2_ARENA_KEEPER_COUNTDOWN_THREE")
        quest:Pause(1.5)
        SpeakAnnouncer2D_NoWait(quest, "TEXT_QST_005_V2_ARENA_KEEPER_COUNTDOWN_TWO")
        quest:Pause(1.5)
        SpeakAnnouncer2D_NoWait(quest, "TEXT_QST_005_V2_ARENA_KEEPER_COUNTDOWN_ONE")
        quest:Pause(1.5)
        SpeakAnnouncer2D_NoWait(quest, "TEXT_QST_005_V2_ARENA_KEEPER_COUNTDOWN_GO")
    end

    local allBigMarkers = quest:GetAllThingsWithScriptName("MultipleBigCreatureSpawnPoint") or {}
    local allSpawns     = quest:GetAllThingsWithScriptName("ArenaSpawn") or {}
    local numSpawns     = #allSpawns

    local spawnByIdx = {}
    for _, sp in ipairs(allSpawns) do
        if sp and not sp:IsNull() then
            local idx = tonumber(sp:GetDataString()) or 0
            spawnByIdx[idx] = sp
        end
    end
    local bigSpawnByIdx = {}
    for _, sp in ipairs(allBigMarkers) do
        if sp and not sp:IsNull() then
            local idx = tonumber(sp:GetDataString()) or 0
            bigSpawnByIdx[idx] = sp
        end
    end

    local hero = quest:GetHero()
    local positiveSpawn = 0
    if hero and not hero:IsNull() and numSpawns > 0 then
        local furthest = quest:GetFurthestWithScriptName(hero, "ArenaSpawn")
        if furthest and not furthest:IsNull() then
            positiveSpawn = tonumber(furthest:GetDataString()) or 0
        end
    end
    local negativeSpawn = positiveSpawn - 1
    if negativeSpawn < 0 then negativeSpawn = math.max(0, numSpawns - 1) end
    local nextSpawnPositive = true

    S.TotalCreatures = { [0] = 0, [1] = 0, [2] = 0 }

    -- Round 0 Wave 0 adopts pre-existing wasps spawned by CS_ARENA_ROUND_1
    local existingEnemies = quest:GetAllThingsWithScriptName("ArenaEnemy") or {}
    if S.ArenaRound == 0 and S.ArenaRoundWave == 0 and #existingEnemies > 0 then
        S.TotalCreatures[0] = #existingEnemies
    else
        local whisperAlly = quest:GetThingWithScriptName("WhisperAlly")
        local whisperAlive = whisperAlly and not whisperAlly:IsNull() and whisperAlly:IsAlive()

        for i = 0, waveDef.NumWaveCreatures - 1 do
            local cDef = waveDef.Creatures[i]
            S.TotalCreatures[i] = 0
            for j = 0, cDef.NumCreatures - 1 do
                local creature = nil
                if S.ArenaRound > 4 then
                    quest:SetCreatureCreationDelayFrames(1)
                    local marker = (numSpawns == 1) and bigSpawnPoint or (bigSpawnByIdx[j] or bigSpawnPoint)
                    if marker and not marker:IsNull() and marker:IsAlive() then
                        creature = quest:CreateCreatureNearby(cDef.CreatureType, marker:GetPos(), 1.0, "ArenaEnemy")
                    end
                    quest:ResetCreatureCreationDelayFrames()
                    if creature and not creature:IsNull() and creature:IsAlive() then
                        quest:EntitySetCutsceneBehaviour(creature, CUTSCENE_BEHAVIOUR_PAUSED)
                        if hero and not hero:IsNull() then
                            quest:GiveThingBestEnemyTarget(creature, hero)
                        end
                    end
                else
                    local useIdx
                    if nextSpawnPositive then
                        useIdx = positiveSpawn
                        if numSpawns > 0 then
                            positiveSpawn = (positiveSpawn + 1) % numSpawns
                        end
                    else
                        useIdx = negativeSpawn
                        negativeSpawn = negativeSpawn - 1
                        if negativeSpawn < 0 and numSpawns > 0 then
                            negativeSpawn = numSpawns - 1
                        end
                    end
                    nextSpawnPositive = not nextSpawnPositive

                    local marker = spawnByIdx[useIdx] or allSpawns[1]
                    if marker and not marker:IsNull() and marker:IsAlive() then
                        quest:SetCreatureCreationDelayFrames(1)
                        if S.ArenaRound == 3 then
                            creature = quest:CreateCreature(cDef.CreatureType, marker:GetPos(), "ArenaEnemy")
                        else
                            creature = quest:CreateCreatureNearby(cDef.CreatureType, marker:GetPos(), 1.0, "ArenaEnemy")
                        end
                        quest:ResetCreatureCreationDelayFrames()
                        if creature and not creature:IsNull() and creature:IsAlive() then
                            quest:EntitySetCutsceneBehaviour(creature, CUTSCENE_BEHAVIOUR_PAUSED)
                            if whisperAlive and math.random(0, 1) == 0 then
                                quest:GiveThingBestEnemyTarget(creature, whisperAlly)
                            elseif hero and not hero:IsNull() then
                                quest:GiveThingBestEnemyTarget(creature, hero)
                            end
                        end
                        S.ArenaSpawnNeeded[useIdx] = true
                    end
                end
                S.TotalCreatures[i] = S.TotalCreatures[i] + 1
            end
        end
    end

    -- HUD counter lists
    local counterIDs = { [0] = -1, [1] = -1, [2] = -1 }
    for i = 0, 2 do
        local cDef = waveDef.Creatures[i]
        if (S.TotalCreatures[i] or 0) > 0 and cDef then
            local icon = cDef.HUDType or ""
            if icon ~= "" then
                counterIDs[i] = quest:AddQuestInfoCounterList(icon, S.TotalCreatures[i], 1.0)
                quest:UpdateQuestInfoCounterList(counterIDs[i], S.TotalCreatures[i], -1)
            end
        end
    end
    quest:DisplayQuestInfo(true)

    -- Wave combat loop
    while S.TotalRemainingCreatures() > 0 do
        for i = 0, 2 do
            if counterIDs[i] >= 0 then
                quest:UpdateQuestInfoCounterList(counterIDs[i], S.TotalCreatures[i], -1)
            end
        end

        if S.ExtraCreatures > 0 then
            local cDef0 = waveDef.Creatures[0]
            if counterIDs[0] >= 0 then
                quest:RemoveQuestInfoElement(counterIDs[0])
            end
            if cDef0 and cDef0.HUDType and cDef0.HUDType ~= "" then
                counterIDs[0] = quest:AddQuestInfoCounterList(cDef0.HUDType, S.TotalCreatures[0], 1.0)
                quest:UpdateQuestInfoCounterList(counterIDs[0], S.TotalCreatures[0], -1)
            end
            S.ExtraCreatures = 0
        end

        if not quest:IsLevelLoaded("Arena") then
            S.PlayerLeaving = true
            S.TotalCreatures = { [0] = 0, [1] = 0, [2] = 0 }
        end

        if not quest:NewScriptFrame() then
            for i = 0, 2 do
                if counterIDs[i] >= 0 then quest:RemoveQuestInfoElement(counterIDs[i]) end
            end
            return
        end
    end

    for i = 0, 2 do
        if counterIDs[i] >= 0 then
            quest:RemoveQuestInfoElement(counterIDs[i])
        end
    end
    quest:DisplayQuestInfo(false)
    S.ArenaRoundWave = S.ArenaRoundWave + 1
    S.PauseCrowdChecker = true

    -- Check end of round
    if S.ArenaRoundWave >= roundDef.NumWaves then
        S.ArenaRound     = S.ArenaRound + 1
        S.ArenaRoundWave = 0

        if math.floor(S.NewCrowdPoints / 100) > 0 then
            local centre = quest:GetThingWithScriptName("ARENA_CentrePoint")
            if centre and not centre:IsNull() and centre:IsAlive() then
                local cPos = centre:GetPos()
                local theta = (math.random(0, 359) / 360.0) * 2.0 * math.pi
                local spawnPos = {
                    x = cPos.x + 14.0 * math.cos(theta),
                    y = cPos.y + 14.0 * math.sin(theta),
                    z = cPos.z + 5.0,
                }
                local item = REWARD_OBJECTS[math.random(1, #REWARD_OBJECTS)]
                quest:CreateObject(item, spawnPos, "")
            end
        end

        quest:Pause(1.0)
        quest:OverrideMusic(GetFanfareMusic(math.random(0, 9)), false, false)
        quest:Pause(5.0)
        quest:StopOverrideMusic(false)

        GivePrizeFund(quest)

        while not quest:IsHeroControlledByPlayer() do
            if not quest:NewScriptFrame() then return end
        end

        hero = quest:GetHero()
        quest:StartMovieSequence("")
        quest:PauseAllNonScriptedEntities(true)
        if hero and not hero:IsNull() then
            while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame() then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    return
                end
            end
        end

        if S.ArenaRound < 8 then
            local ans = quest:GiveHeroYesNoQuestion(
                GetEndRoundQuestion(S.GoldMultiplier),
                "TEXT_QST_005_V2_ARENA_END_ROUND_QUESTION_YES",
                "TEXT_QST_005_V2_ARENA_END_ROUND_QUESTION_NO",
                ""
            )

            if ans == 1 then
                S.GoldMultiplier = S.GoldMultiplier + 1
            elseif ans == 0 then
                S.PlayerLeaving = true
                quest:GiveHeroGold(S.GoldTotal)
                S.GoldTotal = 0
                SpeakAnnouncer2D(quest, "TEXT_QST_005_V2_ARENA_KEEPER_RETURN")
            end
        end

        quest:FadeScreenOut(0.5, 0.5)
        quest:Pause(0.5)

        if hero and not hero:IsNull() then hero:ReleaseControl() end
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
    end
end

function Init(quest)
    ArenaState.Reset()
    local activeQuest = ArenaState.GetQuestName(quest)

    quest:AddQuestRegion(activeQuest, "ArenaExterior")
    quest:AddQuestRegion(activeQuest, "ArenaHallOfHeroes")
    quest:AddQuestRegion(activeQuest, "ArenaCells")
    quest:AddQuestRegion(activeQuest, "Arena")

    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NAKED",               1,  500,  4000,  false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NODAMAGE",            3,  400,  10000, false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_KILLARENAOPPONENTS",  30, 1000, 2000,  true,  "", 1)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_SPAREARENAOPPONENTS", 31, 1000, 2000,  false, "", 1)
end

function OnPersist(quest, context)
    local S = ArenaState
    S.ArenaState     = quest:PersistTransferInt(context,  "ArenaState",     S.ArenaState)
    S.ArenaRound     = quest:PersistTransferInt(context,  "ArenaRound",     S.ArenaRound)
    S.GoldMultiplier = quest:PersistTransferInt(context,  "GoldMultiplier", S.GoldMultiplier)
    S.GoldTotal      = quest:PersistTransferInt(context,  "GoldTotal",      S.GoldTotal)
    S.NewCrowdPoints = quest:PersistTransferInt(context,  "NewCrowdPoints", S.NewCrowdPoints)
    S.ChamLeaving    = quest:PersistTransferBool(context, "ChamLeaving",    S.ChamLeaving)
    S.PlayerLeaving  = quest:PersistTransferBool(context, "PlayerLeaving",  S.PlayerLeaving)
end

function WatchForTermination(quest)
    local S = ArenaState
    while not S.MissionFailed and not S.MissionSucceeded do
        if not quest:NewScriptFrame() then return end
    end

    quest:SetTimeAsStopped(false)

    local activeQuest = S.GetQuestName(quest)
    if S.MissionSucceeded then
        quest:GiveHeroGold(S.GoldTotal)
        if not quest:GetMasterGameState("WhisperKilledByHero") then
            quest:GiveHeroMorality(ARENA_SPARE_WHISPER_MORALITY)
        end

        quest:SetAllowScreenFadingOnNextRegionChange(false)
        local hero    = quest:GetHero()
        local extExit = quest:GetThingWithScriptName("ArenaExtEntrance")
        if hero and not hero:IsNull() and extExit and not extExit:IsNull() and extExit:IsAlive() then
            quest:EntityTeleportToThing(hero, extExit)
        end
        while not quest:IsRegionLoaded("ArenaExterior") do
            if not quest:NewScriptFrame() then return end
        end

        quest:SetQuestAsCompleted(activeQuest, true, false, false)
        quest:FadeScreenIn()
        quest:SetAllowScreenFadingOnNextRegionChange(true)
        quest:SetMasterGameState("ArenaFinished", true)
    end

    quest:SetTeleportingAsActive(true)
    quest:DeactivateQuestLater(activeQuest, 0)
end

local CHEER_ROUND_TAGS = {
    [0] = "TEXT_QST_005_ARENA_CROWD_CHEER_WASPS",
    [1] = "TEXT_QST_005_ARENA_CROWD_CHEER_HOBBES",
    [2] = "TEXT_QST_005_ARENA_CROWD_CHEER_BALVERINES",
    [3] = "TEXT_QST_005_ARENA_CROWD_CHEER_UNDEAD",
    [4] = "TEXT_QST_005_ARENA_CROWD_CHEER_BANDITS",
    [5] = "TEXT_QST_005_ARENA_CROWD_CHEER_EARTH_TROLL",
    [6] = "TEXT_QST_005_ARENA_CROWD_CHEER_ROCK_TROLL",
    [7] = "TEXT_QST_005_ARENA_CROWD_CHEER_SCORPION",
    [8] = "TEXT_QST_005_ARENA_CROWD_CHEER_WASPS",
}

local BOO_ROUND_TAGS = {
    [0] = "TEXT_QST_005_ARENA_CROWD_BOO_WASPS",
    [1] = "TEXT_QST_005_ARENA_CROWD_BOO_HOBBES",
    [2] = "TEXT_QST_005_ARENA_CROWD_BOO_BALVERINES",
    [3] = "TEXT_QST_005_ARENA_CROWD_BOO_UNDEAD",
    [4] = "TEXT_QST_005_ARENA_CROWD_BOO_BANDITS",
    [5] = "TEXT_QST_005_ARENA_CROWD_BOO_EARTH_TROLL",
    [6] = "TEXT_QST_005_ARENA_CROWD_BOO_ROCK_TROLL",
    [7] = "TEXT_QST_005_ARENA_CROWD_BOO_SCORPION",
}

function CrowdChecker(quest)
    local S = ArenaState
    local happinessLevels    = { [0] = 0, [1] = 200, [2] = 400 }
    local crowdCheckTimer    = quest:RegisterTimer()
    local singleShouterTimer = quest:RegisterTimer()
    quest:SetTimer(crowdCheckTimer, 0)
    quest:SetTimer(singleShouterTimer, 15)

    local singleShouterID      = 0
    local singleShouterPlayed  = false
    local curHappiness         = -1
    local curBaseLevel         = -1

    while true do
        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(crowdCheckTimer)
            quest:DeregisterTimer(singleShouterTimer)
            return
        end

        -- ArenaCells: play muffled crowd audio on door
        if quest:IsLevelLoaded("ArenaCells") then
            local door = quest:GetThingWithScriptName("CellsExitToArena")
            while quest:IsLevelLoaded("ArenaCells") do
                local r = math.random(0, 2)
                local tag = (r == 0 and "ARENA_HECKLE_BIG_MUFFLED_LOOP")
                    or (r == 1 and "ARENA_APPLAUSE_MEDIUM_MUFFLED_LOOP")
                    or "ARENA_CHANT_MUFFLED_LOOP"
                local snd = 0
                if door and not door:IsNull() and door:IsAlive() then
                    snd = quest:PlayCriteriaSoundOnThing(door, tag)
                end
                quest:Pause(2.0 + math.random(0, 9))
                if snd ~= 0 then
                    quest:StopSound(snd)
                end
                if not quest:NewScriptFrame() then
                    quest:DeregisterTimer(crowdCheckTimer)
                    quest:DeregisterTimer(singleShouterTimer)
                    return
                end
            end
        end

        -- Arena: active crowd meter, loop ambience, reactions & shouter
        if quest:IsLevelLoaded("Arena") then
            local barID = quest:AddQuestInfoBar(
                400.0,
                0.0,
                { R = 255, G = 255, B = 0, A = 255 },
                { R = 255, G = 255, B = 0, A = 255 },
                "HUD_EXPR_CLAP",
                "",
                1.0
            )
            quest:DisplayQuestInfo(true)

            local soundSources = quest:GetAllThingsWithScriptName("CrowdSoundSource") or {}
            local soundIDs     = {}
            for i = 1, #soundSources do soundIDs[i] = 0 end
            local audienceVec  = quest:GetAllThingsWithDefName("OBJECT_ARENA_AUDIENCE_01") or {}
            singleShouterPlayed = false

            while quest:IsLevelLoaded("Arena") do
                while S.PauseCrowdChecker and quest:IsLevelLoaded("Arena") do
                    if not quest:NewScriptFrame() then
                        quest:RemoveQuestInfoElement(barID)
                        quest:DisplayQuestInfo(false)
                        quest:DeregisterTimer(crowdCheckTimer)
                        quest:DeregisterTimer(singleShouterTimer)
                        return
                    end
                end
                if not quest:IsLevelLoaded("Arena") then break end

                quest:UpdateQuestInfoBar(barID, S.NewCrowdPoints, 400.0, 1.0)

                if quest:GetTimer(crowdCheckTimer) <= 0 then
                    quest:SetTimer(crowdCheckTimer, 5)
                    local h = 2
                    while h > 0 and S.NewCrowdPoints < happinessLevels[h] do
                        h = h - 1
                    end
                    curHappiness = h

                    S.NewCrowdPoints = S.NewCrowdPoints - 4
                    if S.NewCrowdPoints > 400 then
                        S.NewCrowdPoints = 400
                    end

                    if curHappiness ~= S.NewCrowdHappiness or curBaseLevel ~= S.NewCrowdBaseLevel then
                        S.NewCrowdHappiness = curHappiness
                        curBaseLevel        = S.NewCrowdBaseLevel
                        for i, src in ipairs(soundSources) do
                            if not quest:IsLevelLoaded("Arena") then break end
                            if soundIDs[i] ~= 0 then
                                quest:StopSound(soundIDs[i])
                            end
                            quest:Pause(0.2)
                            if src and not src:IsNull() and src:IsAlive() then
                                local tag = S.CrowdLoopTags[curBaseLevel] and S.CrowdLoopTags[curBaseLevel][curHappiness]
                                if tag then
                                    soundIDs[i] = quest:PlayCriteriaSoundOnThing(src, tag)
                                end
                            end
                            quest:Pause(0.3)
                            singleShouterPlayed = false
                        end
                    end

                    for _, member in ipairs(audienceVec) do
                        if member and not member:IsNull() and member:IsAlive() and quest:IsCameraPosOnScreen(member:GetPos()) then
                            local anim
                            if curHappiness == 0 then
                                anim = (math.random(0, 1) == 0) and "CLAP_LOOP_02" or "IDLE_BREATHE_01"
                            elseif curHappiness == 1 then
                                anim = (math.random(0, 1) == 0) and "CLAP_LOOP_02" or "CHEER_LOOP_01"
                            else
                                anim = "CHEER_LOOP_01"
                            end
                            quest:EntityPlayObjectAnimation(member, anim, true)
                        end
                    end
                end

                if quest:GetTimer(singleShouterTimer) <= 0 and not (singleShouterPlayed and quest:IsSoundPlaying(singleShouterID)) then
                    singleShouterPlayed = true
                    local shouter = quest:GetThingWithScriptName("SingleShouter")
                    local hero    = quest:GetHero()
                    if shouter and not shouter:IsNull() and shouter:IsAlive() then
                        local lvl = math.max(0, math.min(3, curBaseLevel))
                        local hap = math.max(0, math.min(2, curHappiness))
                        local tag = S.CrowdLoopTags[lvl] and S.CrowdLoopTags[lvl][hap]
                        if tag then
                            singleShouterID = quest:PlayCriteriaSoundOnThing(shouter, tag)
                        end
                        quest:SetTimer(singleShouterTimer, ARENA_CROWD_SHOUT_DELAY + math.random(0, ARENA_CROWD_SHOUT_DELAY_RANDOM - 1))

                        if hero and not hero:IsNull() then
                            local cid = quest:AddNewConversation(shouter, false, false)
                            quest:AddPersonToConversation(cid, hero)
                            local line = nil
                            if S.NewCrowdHappiness <= 0 then
                                line = CHEER_ROUND_TAGS[S.ArenaRound]
                            elseif math.random(0, 1) == 0 then
                                line = BOO_ROUND_TAGS[S.ArenaRound]
                            else
                                local suffix = TITLE_SUFFIX[quest:GetHeroTitle()]
                                if suffix then
                                    line = "TEXT_QST_005_ARENA_CROWD_CHANT_NAME_" .. suffix
                                end
                            end
                            if line then
                                quest:AddLineToConversation(cid, line, shouter, hero, false)
                            end
                        end
                    else
                        quest:SetTimer(singleShouterTimer, ARENA_CROWD_SHOUT_DELAY)
                    end
                end

                local hero = quest:GetHero()
                if hero and not hero:IsNull() and hero:MsgIsHitBy("") then
                    S.NewCrowdPoints = S.NewCrowdPoints - 5
                end

                if not quest:NewScriptFrame() then
                    quest:RemoveQuestInfoElement(barID)
                    quest:DisplayQuestInfo(false)
                    quest:DeregisterTimer(crowdCheckTimer)
                    quest:DeregisterTimer(singleShouterTimer)
                    return
                end
            end

            for _, sid in ipairs(soundIDs) do
                if sid ~= 0 then quest:StopSound(sid) end
            end
            quest:RemoveQuestInfoElement(barID)
            quest:DisplayQuestInfo(false)
        end
    end
end

local function SyncCellWhisper(quest)
    local S = ArenaState
    local cw = quest:GetThingWithScriptName("CellWhisper")
    local cwAlive = cw and not cw:IsNull() and cw:IsAlive()
    if S.ArenaRound <= 2 then
        if cwAlive then
            quest:RemoveThing(cw, false, true)
        end
    else
        if not cwAlive then
            local flickPt = quest:GetThingWithScriptName("FlickPoint")
            if flickPt and not flickPt:IsNull() and flickPt:IsAlive() then
                quest:CreateCreature("CREATURE_RIVAL_HERO_WHISPER_ARENA", flickPt:GetPos(), "CellWhisper")
            end
        end
    end
end

function Main(quest)
    local S = ArenaState
    InitialiseVariables()
    S.GlobalCrowdTimer = quest:RegisterTimer()
    quest:SetTimer(S.GlobalCrowdTimer, 0)

    local activeQuest = S.GetQuestName(quest)
    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_ARENA_OBJECTIVE_01", "Arena", "KnotholeGlade")

    quest:AddEntityBinding("Cham",                "Arena/Entities/Cham")
    quest:AddEntityBinding("Flick",               "Arena/Entities/Flick")
    quest:AddEntityBinding("Shadow",              "Arena/Entities/Shadow")
    quest:AddEntityBinding("Needle",              "Arena/Entities/Needle")
    quest:AddEntityBinding("Roth",                "Arena/Entities/Roth")
    quest:AddEntityBinding("CellWhisper",         "Arena/Entities/CellWhisper")
    quest:AddEntityBinding("ArenaCellDoorGuard",  "Arena/Entities/ArenaCellDoorGuard")
    quest:AddEntityBinding("ArenaCellDoorGuard2", "Arena/Entities/ArenaCellDoorGuard2")
    quest:AddEntityBinding("ArenaCellExitGuard",  "Arena/Entities/ArenaCellExitGuard")
    quest:AddEntityBinding("WhisperAlly",         "Arena/Entities/WhisperAlly")
    quest:AddEntityBinding("SUMMONED_CREATURE",   "Arena/Entities/SUMMONED_CREATURE")
    quest:AddEntityBinding("ArenaEnemy",          "Arena/Entities/ArenaEnemy")
    quest:AddEntityBinding("ArenaSpawn",          "Arena/Entities/ArenaSpawn")
    quest:AddEntityBinding("CagedBalverine",      "Arena/Entities/CagedBalverine")
    quest:FinalizeEntityBindings()

    if not quest:IsQuestActive("Q_ArenaHoldingScript") then
        quest:ActivateQuest("Q_ArenaHoldingScript")
    end

    quest:CreateThread("WatchForTermination")
    quest:CreateThread("CrowdChecker")

    if quest:GetHeroTitle() == TITLE_NONE then
        quest:GiveHeroTitle("OBJECT_HERO_TITLE_CHICKEN_CHASER")
    end

    -- State 0: Wait for ArenaHallOfHeroes
    if S.ArenaState == 0 then
        while not quest:IsLevelLoaded("ArenaHallOfHeroes") do
            if not quest:NewScriptFrame() then return end
        end
        S.ArenaState = 1
    end

    quest:SetTimeOfDay(12.0)
    quest:SetTimeAsStopped(true)
    quest:SetTeleportingAsActive(false)

    -- State 1: HOH Intro -> ArenaCells
    if S.ArenaState == 1 then
        local hero = quest:GetHero()
        local nav1 = quest:GetThingWithScriptName("Q_Nav1")
        if hero and not hero:IsNull() then
            while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame() then return end
            end
            if nav1 and not nav1:IsNull() and nav1:IsAlive() then
                quest:EntityTeleportToThing(hero, nav1)
            end
            quest:StartMovieSequence("")
            quest:PlayCutscene("CS_ARENA_HOH_INTRO", { Hero = hero }, nil, nil, true)
            quest:EndMovieSequence()
            hero:ReleaseControl()

            local cellEntrance = quest:GetThingWithScriptName("ArenaCellEntrance")
            if cellEntrance and not cellEntrance:IsNull() and cellEntrance:IsAlive() then
                quest:EntityTeleportToThing(hero, cellEntrance)
            end
        end

        while not quest:IsLevelLoaded("ArenaCells") do
            if not quest:NewScriptFrame() then return end
        end

        local exitArena = quest:GetThingWithScriptName("CellsExitToArena")
        if exitArena and not exitArena:IsNull() and exitArena:IsAlive() then
            quest:SetThingAsUsable(exitArena, false)
            quest:SetThingPersistent(exitArena, true)
        end
        local exitHOH = quest:GetThingWithScriptName("CellsExitToHOH")
        if exitHOH and not exitHOH:IsNull() and exitHOH:IsAlive() then
            quest:SetThingAsUsable(exitHOH, false)
            quest:SetThingPersistent(exitHOH, true)
        end

        quest:FadeScreenIn()
        S.ArenaState = 2
    end

    -- State 2: Cells Intro Cutscene
    if S.ArenaState == 2 then
        local hero   = quest:GetHero()
        local roth   = quest:GetThingWithScriptName("Roth")
        local flick  = quest:GetThingWithScriptName("Flick")
        local needle = quest:GetThingWithScriptName("Needle")
        local cham   = quest:GetThingWithScriptName("Cham")
        local shadow = quest:GetThingWithScriptName("Shadow")
        local guard2 = quest:GetThingWithScriptName("ArenaCellDoorGuard2")

        local freezeList = { roth, flick, needle, cham, shadow, guard2, hero }
        for _, t in ipairs(freezeList) do
            if t and not t:IsNull() and t:IsAlive() then
                while not t:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not quest:NewScriptFrame() then break end
                end
            end
        end

        quest:StartMovieSequence("")
        quest:PauseAllNonScriptedEntities(true)
        quest:PlayCutscene("CS_ARENA_CELLS_INTRO", {
            Hero  = hero,
            Roth  = roth,
            Flick = flick,
            Cham  = cham,
            Guard = guard2,
        }, nil, nil, true)
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()

        for _, t in ipairs(freezeList) do
            if t and not t:IsNull() and t:IsAlive() then t:ReleaseControl() end
        end

        S.ChamLeaving = true
        S.ArenaState  = 3
    end

    -- State 3: Waiting for Cham's match (60s)
    if S.ArenaState == 3 then
        quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_ARENA_OBJECTIVE_02", "ArenaCells", "KnotholeGlade")
        local chamTimer = quest:RegisterTimer()
        quest:SetTimer(chamTimer, 60)
        while quest:GetTimer(chamTimer) > 0 do
            if not quest:NewScriptFrame() then
                quest:DeregisterTimer(chamTimer)
                return
            end
        end
        quest:DeregisterTimer(chamTimer)
        while not quest:IsHeroControlledByPlayer() do
            if not quest:NewScriptFrame() then return end
        end
        S.ArenaState = 4
    end

    -- State 4: Cham Dead Cutscene
    if S.ArenaState == 4 then
        quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_ARENA_OBJECTIVE_03", "Arena", "KnotholeGlade")
        local hero   = quest:GetHero()
        local roth   = quest:GetThingWithScriptName("Roth")
        local flick  = quest:GetThingWithScriptName("Flick")
        local needle = quest:GetThingWithScriptName("Needle")
        local shadow = quest:GetThingWithScriptName("Shadow")
        local guard2 = quest:GetThingWithScriptName("ArenaCellDoorGuard2")

        local freezeList = { roth, flick, needle, shadow, guard2, hero }
        for _, t in ipairs(freezeList) do
            if t and not t:IsNull() and t:IsAlive() then
                while not t:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not quest:NewScriptFrame() then break end
                end
            end
        end

        quest:StartMovieSequence("")
        quest:PauseAllNonScriptedEntities(true)
        quest:PlayCutscene("CS_ARENA_CELLS_INTRO_CHAMDEAD", {
            Hero  = hero,
            Roth  = roth,
            Flick = flick,
            Guard = guard2,
        }, nil, nil, true)
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()

        for _, t in ipairs(freezeList) do
            if t and not t:IsNull() and t:IsAlive() then t:ReleaseControl() end
        end

        S.ArenaState = 5
    end

    -- State 5: Waiting in Cells before entering Arena
    if S.ArenaState == 5 then
        SyncCellWhisper(quest)
        while S.ArenaState ~= 6 do
            if not quest:NewScriptFrame() then return end
        end
        local hero      = quest:GetHero()
        local insideHSP = quest:GetThingWithScriptName("ArenaInsideHSP")
        if hero and not hero:IsNull() and insideHSP and not insideHSP:IsNull() and insideHSP:IsAlive() then
            quest:EntityTeleportToThing(hero, insideHSP)
        end
        while not quest:IsLevelLoaded("Arena") do
            if not quest:NewScriptFrame() then return end
        end
        quest:MiniMapSetAsEnabled(false)
        S.PlayerLeaving = false
        local heroGate = quest:GetThingWithScriptName("ArenaHeroGate")
        if heroGate and not heroGate:IsNull() and heroGate:IsAlive() then
            quest:OpenDoor(heroGate)
            quest:SetThingPersistent(heroGate, true)
        end
    end

    -- State 7: Save/Load recovery in Cells between rounds
    if S.ArenaState == 7 then
        SyncCellWhisper(quest)
        while S.ArenaState ~= 6 do
            if not quest:NewScriptFrame() then return end
        end
        quest:FadeScreenOut(0.5, 0.5)
        local hero      = quest:GetHero()
        local insideHSP = quest:GetThingWithScriptName("ArenaInsideHSP")
        if hero and not hero:IsNull() and insideHSP and not insideHSP:IsNull() and insideHSP:IsAlive() then
            quest:EntityTeleportToThing(hero, insideHSP)
        end
        while not quest:IsLevelLoaded("Arena") do
            if not quest:NewScriptFrame() then return end
        end
        quest:MiniMapSetAsEnabled(false)
        S.GoldMultiplier = 0
        S.PlayerLeaving  = false
    elseif S.ArenaState ~= 5 and S.ArenaState ~= 6 and S.ArenaState ~= 8 then
        quest:FadeScreenOut(0.5, 0.5)
    end

    -- Main Arena Round Loop
    while not S.PlayerWon do
        AnimateCrowd(quest)

        while not S.PlayerLeaving and not S.PlayerWon do
            if S.ArenaRoundWave == 0 then
                quest:AutoSaveCheckPoint()
                S.WhisperNeededForCutscene = true

                local mainExit = quest:GetThingWithScriptName("ArenaMainExit")
                if mainExit and not mainExit:IsNull() and mainExit:IsAlive() then
                    quest:SetThingAsUsable(mainExit, false)
                end

                local hero   = quest:GetHero()
                local centre = quest:GetThingWithScriptName("ARENA_CentrePoint")
                if hero and not hero:IsNull() and centre and not centre:IsNull() and centre:IsAlive() then
                    quest:EntityTeleportToThing(hero, centre)
                end

                quest:StartMovieSequence("")
                quest:PauseAllNonScriptedEntities(true)
                if hero and not hero:IsNull() then
                    while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                        if not quest:NewScriptFrame() then break end
                    end
                end

                local r = math.random(0, 3)
                local cutscenename = (r == 1 and "CS_ARENA_ROUND_BEGIN_WHISPER_GENERIC2")
                    or (r == 2 and "CS_ARENA_ROUND_BEGIN_WHISPER_GENERIC3")
                    or "CS_ARENA_ROUND_BEGIN_WHISPER_GENERIC"

                local csargs = { ["$THEME"] = "NULL" }

                if S.ArenaRound > 2 then
                    local w = quest:GetThingWithScriptName("WhisperAlly")
                    if not w or w:IsNull() or not w:IsAlive() then
                        local wPt = quest:GetThingWithScriptName("ARENA_WhisperStartPoint")
                        if wPt and not wPt:IsNull() and wPt:IsAlive() then
                            w = quest:CreateCreature("CREATURE_RIVAL_HERO_WHISPER_ARENA", wPt:GetPos(), "WhisperAlly")
                        end
                    end
                    S.Whisper = w
                end

                if S.ArenaRound == 0 then
                    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_ARENA_OBJECTIVE_04_ROUND_01", "Arena", "KnotholeGlade")
                    S.NewCrowdBaseLevel = 0
                    local suffix = TITLE_SUFFIX[quest:GetHeroTitle()]
                    if suffix then
                        csargs["$HEROTITLE"] = "TEXT_QST_005_V2_ARENA_KEEPER_ANNOUNCEMENT_NAME_" .. suffix
                    end
                    cutscenename = "CS_ARENA_ROUND_1"
                    quest:OverrideMusic(GetFanfareMusic(math.random(0, 9)), false, false)
                elseif S.ArenaRound == 1 then
                    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_ARENA_OBJECTIVE_04_ROUND_02", "Arena", "KnotholeGlade")
                    S.NewCrowdBaseLevel = 0
                    csargs["$SAY1"] = "TEXT_QST_005_V2_ARENA_KEEPER_ROUND2_10"
                    csargs["$SAY2"] = "TEXT_QST_005_V2_ARENA_KEEPER_ROUND2_20"
                    cutscenename    = "CS_ARENA_ROUND_BEGIN_GENERIC"
                elseif S.ArenaRound == 2 then
                    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_ARENA_OBJECTIVE_04_ROUND_03", "Arena", "KnotholeGlade")
                    S.NewCrowdBaseLevel = 1
                    cutscenename        = "CS_ARENA_ROUND_WHISPER_INTRO"
                    csargs["$THEME"]    = "ENVIRONMENT_WITCHWOOD"
                elseif S.ArenaRound == 3 then
                    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_ARENA_OBJECTIVE_04_ROUND_04", "Arena", "KnotholeGlade")
                    S.NewCrowdBaseLevel = 1
                    csargs["$SAY1"]     = "TEXT_QST_005_V2_ARENA_KEEPER_ROUND3_10"
                    csargs["$SAY2"]     = "TEXT_QST_005_V2_ARENA_KEEPER_ROUND3_20"
                    csargs["$THEME"]    = "ENVIRONMENT_HAUNTED"
                elseif S.ArenaRound == 4 then
                    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_ARENA_OBJECTIVE_04_ROUND_05", "Arena", "KnotholeGlade")
                    S.NewCrowdBaseLevel = 2
                    csargs["$SAY1"]     = "TEXT_QST_005_V2_ARENA_KEEPER_ROUND4_10"
                    csargs["$SAY2"]     = "TEXT_QST_005_V2_ARENA_KEEPER_ROUND4_20"
                    csargs["$THEME"]    = "RESET"
                elseif S.ArenaRound == 5 then
                    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_ARENA_OBJECTIVE_04_ROUND_06", "Arena", "KnotholeGlade")
                    S.NewCrowdBaseLevel = 2
                    csargs["$SAY1"]     = "TEXT_QST_005_V2_ARENA_KEEPER_ROUND5_10"
                    csargs["$SAY2"]     = "TEXT_QST_005_V2_ARENA_KEEPER_ROUND5_20"
                elseif S.ArenaRound == 6 then
                    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_ARENA_OBJECTIVE_04_ROUND_07", "Arena", "KnotholeGlade")
                    S.NewCrowdBaseLevel = 3
                    csargs["$SAY1"]     = "TEXT_QST_005_V2_ARENA_KEEPER_ROUND6_10"
                    csargs["$SAY2"]     = "TEXT_QST_005_V2_ARENA_KEEPER_ROUND6_20"
                elseif S.ArenaRound == 7 then
                    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_ARENA_OBJECTIVE_04_ROUND_08", "Arena", "KnotholeGlade")
                    S.NewCrowdBaseLevel = 3
                    csargs["$SAY1"]     = "TEXT_QST_005_V2_ARENA_KEEPER_ROUND7_10"
                    csargs["$SAY2"]     = "TEXT_QST_005_V2_ARENA_KEEPER_ROUND7_20"
                    csargs["$THEME"]    = "ENVIRONMENT_EOW_04"
                    quest:OverrideMusic(MUSIC_SET_BOSS, false, false)
                else
                    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_ARENA_OBJECTIVE_04_ROUND_09", "Arena", "KnotholeGlade")
                    S.NewCrowdBaseLevel = 3
                    S.ArenaState        = 8
                    cutscenename        = "CS_ARENA_ROUND_BOTH_WINNERS"
                    csargs["$THEME"]    = "RESET"
                end

                local actors = { Hero = hero }
                local whisper = quest:GetThingWithScriptName("WhisperAlly")
                local acquiredWhisper = false
                if whisper and not whisper:IsNull() and whisper:IsAlive() then
                    while not whisper:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                        if not whisper:IsAlive() or not quest:NewScriptFrame() then break end
                    end
                    if whisper:IsAlive() then
                        actors.Whisper  = whisper
                        acquiredWhisper = true
                    end
                end

                quest:PlayCutscene(cutscenename, actors, nil, csargs, true)
                quest:StopOverrideMusic(false)

                if cutscenename == "CS_ARENA_ROUND_BOTH_WINNERS" then
                    S.FinalBattleCS = true
                end

                S.WhisperNeededForCutscene = false

                if acquiredWhisper and whisper and not whisper:IsNull() and whisper:IsAlive() then
                    whisper:ReleaseControl()
                end
                if hero and not hero:IsNull() then hero:ReleaseControl() end
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            end

            if S.ArenaState == 8 then
                while not quest:IsLevelLoaded("ArenaCells") do
                    if not quest:NewScriptFrame() then return end
                end
                local cw = quest:GetThingWithScriptName("CellWhisper")
                if cw and not cw:IsNull() and cw:IsAlive() then
                    quest:RemoveThing(cw, false, true)
                end
                S.PlayerWon = true
            else
                PlayWave(quest)
            end
        end

        if S.PlayerLeaving then
            local hero = quest:GetHero()
            quest:StartMovieSequence("")
            quest:PauseAllNonScriptedEntities(true)
            quest:FadeScreenOut(0.5, 0.5)
            quest:Pause(0.5)
            quest:ResetToDefaultTheme(0.0)

            local cellEntrance2 = quest:GetThingWithScriptName("ArenaCellEntrance2")
            if hero and not hero:IsNull() and cellEntrance2 and not cellEntrance2:IsNull() and cellEntrance2:IsAlive() then
                quest:EntityTeleportToThing(hero, cellEntrance2)
            end
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

            while not quest:IsLevelLoaded("ArenaCells") do
                if not quest:NewScriptFrame() then return end
            end

            quest:FadeScreenIn()
            quest:MiniMapSetAsEnabled(true)
            S.ArenaState = 7

            SyncCellWhisper(quest)
            quest:AutoSaveCheckPoint()

            while S.ArenaState ~= 6 do
                if not quest:NewScriptFrame() then return end
            end

            local insideHSP = quest:GetThingWithScriptName("ArenaInsideHSP")
            hero = quest:GetHero()
            if hero and not hero:IsNull() and insideHSP and not insideHSP:IsNull() and insideHSP:IsAlive() then
                quest:EntityTeleportToThing(hero, insideHSP)
            end
            quest:FadeScreenOut(0.5, 0.5)
            while not quest:IsLevelLoaded("Arena") do
                if not quest:NewScriptFrame() then return end
            end

            AnimateCrowd(quest)
            quest:MiniMapSetAsEnabled(false)
            S.GoldMultiplier = 0
            S.PlayerLeaving  = false
        end
    end

    -- Victory! Hero returned to ArenaCells after defeating/sparing Whisper
    local hero = quest:GetHero()
    local roth = quest:GetThingWithScriptName("Roth")
    quest:StartMovieSequence("")
    quest:PauseAllNonScriptedEntities(true)
    if hero and not hero:IsNull() then
        while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not quest:NewScriptFrame() then break end
        end
    end
    if roth and not roth:IsNull() and roth:IsAlive() then
        while not roth:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not quest:NewScriptFrame() then break end
        end
    end

    local ladyGreyCS = quest:GetMasterGameState("WhisperKilledByHero")
        and "CS_ARENA_CELLS_LADYGREY_TWO"
        or "CS_ARENA_CELLS_LADYGREY_ONE"
    quest:PlayCutscene(ladyGreyCS, { Hero = hero, Roth = roth }, nil, nil, true)

    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    if roth and not roth:IsNull() and roth:IsAlive() then roth:ReleaseControl() end
    if hero and not hero:IsNull() then
        local hohExit = quest:GetThingWithScriptName("CellsToHallOfHeroesEntrance")
        if hohExit and not hohExit:IsNull() and hohExit:IsAlive() then
            quest:EntityTeleportToThing(hero, hohExit)
            quest:EntitySetFacingAngle(hero, hohExit:GetAngleXY())
        end
        hero:ReleaseControl()
    end

    while not quest:IsLevelLoaded("ArenaHallOfHeroes") do
        if not quest:NewScriptFrame() then return end
    end

    hero = quest:GetHero()
    if hero and not hero:IsNull() then
        while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not quest:NewScriptFrame() then break end
        end
    end
    quest:StartMovieSequence("")
    quest:PlayCutscene("CS_ARENA_HOH_OUTRO", { Hero = hero }, nil, nil, true)
    quest:EndMovieSequence()
    if hero and not hero:IsNull() then hero:ReleaseControl() end

    quest:FadeScreenOut(0.5, 0.0)
    quest:ReturnAllConfiscatedItemsToHero()
    quest:MiniMapSetAsEnabled(true)
    S.MissionSucceeded = true
end
