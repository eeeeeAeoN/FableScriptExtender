-- MinionCamp.lua
-- Main quest script for Q_MinionCamp
-- Ported from NScript::CQ_MinionCampScript

local MC_STAGE_NONE      = 0
local MC_STAGE_INTRO     = 1
local MC_STAGE_ONE       = 2
local MC_STAGE_TWO       = 3
local MC_STAGE_OUTRO     = 4
local MC_STAGE_OUTRO_FIN = 5

local BR_STATE_NONE      = 0
local BR_STATE_RETURNING = 1
local BR_STATE_FIGHTING  = 2
local BR_STATE_CHANTING  = 3
local BR_STATE_FINISHED  = 4

local MC_NUM_HITS_BETWEEN_FORCE_PUSHES = 3
local MC_MIN_MINION_SPAWN_PERIOD       = 8.0
local MC_MAX_MINION_SPAWN_PERIOD       = 10.0
local HERO_ABILITY_HEAL_LIFE_SPELL     = 14

MinionCampState = MinionCampState or {}

function MinionCampState.Reset()
    local S = MinionCampState
    S.QuestStartScreenShown = false
    S.IntroDone             = false
    S.BriarRoseAtAltar      = false
    S.MinionsSummoned       = false
    S.PortalSealed          = false
    S.MissionFailed         = false
    S.NumberOfMinions       = 0
    S.MaxNumberOfMinions    = 3
    S.MinMinionSpawnPeriod  = MC_MIN_MINION_SPAWN_PERIOD
    S.MaxMinionSpawnPeriod  = MC_MAX_MINION_SPAWN_PERIOD
    S.ChantTimer            = nil
    S.ChantTimerBar         = -1
    S.ChantTimerPaused      = false
    S.PausedTime            = 0
    S.MinionSpawnTimer      = nil
    S.CurrentStage          = MC_STAGE_NONE
    S.HeroAttackerOne       = nil
    S.HeroAttackerTwo       = nil
    S.LeftSpawnPoints       = {}
    S.RightSpawnPoints      = {}
    S.ShouldSpawn           = false
    S.SpawnPointToSpawn     = nil
    S.BriarState            = BR_STATE_NONE
    S.MC_STAGE_NONE         = MC_STAGE_NONE
    S.MC_STAGE_INTRO        = MC_STAGE_INTRO
    S.MC_STAGE_ONE          = MC_STAGE_ONE
    S.MC_STAGE_TWO          = MC_STAGE_TWO
    S.MC_STAGE_OUTRO        = MC_STAGE_OUTRO
    S.MC_STAGE_OUTRO_FIN    = MC_STAGE_OUTRO_FIN
    S.BR_STATE_NONE         = BR_STATE_NONE
    S.BR_STATE_RETURNING    = BR_STATE_RETURNING
    S.BR_STATE_FIGHTING     = BR_STATE_FIGHTING
    S.BR_STATE_CHANTING     = BR_STATE_CHANTING
    S.BR_STATE_FINISHED     = BR_STATE_FINISHED
    S.NUM_HITS_FORCE_PUSH   = MC_NUM_HITS_BETWEEN_FORCE_PUSHES
end

function MinionCampState.GetQuestName(quest)
    local q = quest:GetActiveQuestName()
    if q and q ~= "" then return q end
    return "Q_MinionCamp"
end

function MinionCampState.HitByHero(me)
    if not me or me:IsNull() then return false end
    if me:MsgIsHitBy("SCRIPT_NAME_HERO") then return true end
    if me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
       and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO") then
        return true
    end
    return false
end

local function DistSq(p1, p2)
    local dx = p1.x - p2.x
    local dy = p1.y - p2.y
    local dz = (p1.z or 0) - (p2.z or 0)
    return dx * dx + dy * dy + dz * dz
end

function MinionCampState.StartMinionSpawnTimer(quest)
    local S = MinionCampState
    if not S.MinionSpawnTimer then return end
    local r = math.random() * (S.MaxMinionSpawnPeriod - S.MinMinionSpawnPeriod) + S.MinMinionSpawnPeriod
    quest:SetTimer(S.MinionSpawnTimer, math.floor(r))
end

function MinionCampState.AddNewHeroAttacker(quest, attacker)
    local S = MinionCampState
    local hero = quest:GetHero()
    if not S.HeroAttackerOne or S.HeroAttackerOne:IsNull() or not S.HeroAttackerOne:IsAlive() then
        S.HeroAttackerOne = attacker
        if hero and not hero:IsNull() and attacker and not attacker:IsNull() then
            quest:GiveThingBestEnemyTarget(S.HeroAttackerOne, hero)
        end
    elseif not S.HeroAttackerTwo or S.HeroAttackerTwo:IsNull() or not S.HeroAttackerTwo:IsAlive() then
        S.HeroAttackerTwo = attacker
        if hero and not hero:IsNull() and attacker and not attacker:IsNull() then
            quest:GiveThingBestEnemyTarget(S.HeroAttackerTwo, hero)
        end
    end
end

function MinionCampState.IsAssignedAsHeroAttacker(minion)
    local S = MinionCampState
    if not minion or minion:IsNull() then return false end
    if S.HeroAttackerOne and not S.HeroAttackerOne:IsNull() and S.HeroAttackerOne:IsAlive()
       and minion:IsEqualTo(S.HeroAttackerOne) then
        return true
    end
    if S.HeroAttackerTwo and not S.HeroAttackerTwo:IsNull() and S.HeroAttackerTwo:IsAlive()
       and minion:IsEqualTo(S.HeroAttackerTwo) then
        return true
    end
    return false
end

local function FindFurthestSpawnPoint(list, heroPos, currentMaxDistSq)
    local maxDistSq = currentMaxDistSq
    local improved = false
    for _, sp in ipairs(list) do
        if sp and not sp:IsNull() and sp:IsAlive() then
            local d = DistSq(sp:GetPos(), heroPos)
            if d > maxDistSq then
                maxDistSq = d
                improved = true
            end
        end
    end
    return improved, maxDistSq
end

local function GetRandomSpawnPoint(list)
    local alive = {}
    for _, sp in ipairs(list) do
        if sp and not sp:IsNull() and sp:IsAlive() then
            table.insert(alive, sp)
        end
    end
    if #alive == 0 then return nil end
    return alive[math.random(1, #alive)]
end

function Init(quest)
    MinionCampState.Reset()
    local activeQuest = MinionCampState.GetQuestName(quest)

    quest:AddQuestRegion(activeQuest, "Darkwood3")

    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NAKED",         1,  200,  400,  false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NODAMAGE",      3,  800,  4000, false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NOWEAPONS",     6,  1000, 6000, false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_BRIARNODAMAGE", 42, 400,  2000, false, "", 0)
end

function MinionCamp_CheckBriarHit(quest, person)
    if not person or person:IsNull() then return end
    local health = math.floor(quest:GetHealth(person))
    while person:IsAlive() do
        if person:MsgIsHitBy("") and quest:GetHealth(person) < health then
            break
        end
        if not quest:NewScriptFrame() then return end
    end
    quest:SetMasterGameState("MinionCampBriarNoDamage", false)
end

function MinionCamp_RunChantTimer(quest)
    local S = MinionCampState
    if not S.ChantTimer then return end
    quest:SetTimer(S.ChantTimer, 72)
    local wasPaused = false

    while (quest:GetTimer(S.ChantTimer) >= 0) or S.ChantTimerPaused do
        if not quest:NewScriptFrame() then return end

        if S.ChantTimerPaused then
            quest:SetTimer(S.ChantTimer, S.PausedTime)
            wasPaused = true
        elseif wasPaused then
            quest:SetTimer(S.ChantTimer, S.PausedTime)
            wasPaused = false
        end

        if S.ChantTimerBar and S.ChantTimerBar >= 0 then
            local progress = 72.0 - quest:GetTimer(S.ChantTimer)
            quest:UpdateQuestInfoBar(S.ChantTimerBar, progress, -1.0, -1.0)
        end
    end
end

function MinionCamp_PauseChantTimer(quest)
    local S = MinionCampState
    if not S.ChantTimer then return end
    S.PausedTime = quest:GetTimer(S.ChantTimer)
    S.ChantTimerPaused = true
    while S.BriarState == BR_STATE_RETURNING do
        if not quest:NewScriptFrame() then
            S.ChantTimerPaused = false
            return
        end
    end
    S.ChantTimerPaused = false
end

function MinionCamp_RunFirstWaveControl(quest)
    local S = MinionCampState
    while S.CurrentStage == MC_STAGE_ONE do
        if not quest:NewScriptFrame() then return end

        local oneDead = not S.HeroAttackerOne or S.HeroAttackerOne:IsNull() or not S.HeroAttackerOne:IsAlive()
        local twoDead = not S.HeroAttackerTwo or S.HeroAttackerTwo:IsNull() or not S.HeroAttackerTwo:IsAlive()
        if oneDead and twoDead then
            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                local heroPos = hero:GetPos()
                local guards = quest:GetAllThingsWithScriptName("MC_MinionGuard") or {}
                local nearest = nil
                local nearestDist = math.huge
                local secondNearest = nil
                local secondDist = math.huge

                for _, g in ipairs(guards) do
                    if g and not g:IsNull() and g:IsAlive() and not MinionCampState.IsAssignedAsHeroAttacker(g) then
                        local d = DistSq(g:GetPos(), heroPos)
                        if d < nearestDist then
                            secondNearest = nearest
                            secondDist = nearestDist
                            nearest = g
                            nearestDist = d
                        elseif d < secondDist then
                            secondNearest = g
                            secondDist = d
                        end
                    end
                end

                if nearest then
                    MinionCampState.AddNewHeroAttacker(quest, nearest)
                end
                if secondNearest then
                    MinionCampState.AddNewHeroAttacker(quest, secondNearest)
                end
            end
        end
    end
end

function MinionCamp_RunSpawnPointControl(quest)
    local S = MinionCampState
    while S.CurrentStage == MC_STAGE_TWO do
        if not quest:NewScriptFrame() then return end

        if S.NumberOfMinions < S.MaxNumberOfMinions
           and S.MinionSpawnTimer and quest:GetTimer(S.MinionSpawnTimer) <= 0 then
            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                local heroPos = hero:GetPos()
                local _, maxLeft = FindFurthestSpawnPoint(S.LeftSpawnPoints, heroPos, -1.0)
                local rightImproved = FindFurthestSpawnPoint(S.RightSpawnPoints, heroPos, maxLeft)
                if rightImproved then
                    S.SpawnPointToSpawn = GetRandomSpawnPoint(S.RightSpawnPoints)
                else
                    S.SpawnPointToSpawn = GetRandomSpawnPoint(S.LeftSpawnPoints)
                end

                if S.NumberOfMinions < (S.MaxNumberOfMinions - 1) then
                    local r = math.random(math.floor(S.MinMinionSpawnPeriod), math.floor(S.MaxMinionSpawnPeriod))
                    quest:SetTimer(S.MinionSpawnTimer, r)
                end
                S.ShouldSpawn = true
            end
        end
    end
end

local function PhaseOne(quest)
    local S = MinionCampState
    while not S.IntroDone and not S.PortalSealed and not S.MissionFailed do
        if not quest:NewScriptFrame() then return end
    end

    S.CurrentStage = MC_STAGE_ONE
    quest:CreateThread("MinionCamp_RunFirstWaveControl")

    while not S.BriarRoseAtAltar and not S.PortalSealed and not S.MissionFailed do
        if not quest:NewScriptFrame() then return end
    end

    if S.BriarRoseAtAltar then
        S.CurrentStage = MC_STAGE_TWO
        quest:CreateThread("MinionCamp_RunSpawnPointControl")
    end

    while not S.PortalSealed and not S.MissionFailed do
        if not quest:NewScriptFrame() then return end
        if S.ChantTimer then
            local t = quest:GetTimer(S.ChantTimer)
            if t == 48 or t == 24 then
                S.MaxNumberOfMinions = 3
            end
        end
    end

    if not S.MissionFailed then
        S.CurrentStage = MC_STAGE_OUTRO
    end
end

function MinionCamp_DoMission(quest)
    local S = MinionCampState
    while not quest:IsLevelLoaded("Darkwood_5") do
        if not quest:NewScriptFrame() then return end
    end

    S.CurrentStage = MC_STAGE_INTRO

    while not S.IntroDone do
        if not quest:NewScriptFrame() then return end
    end

    local activeQuest = S.GetQuestName(quest)
    if not S.QuestStartScreenShown then
        quest:KickOffQuestStartScreen(activeQuest, true, false)
        S.QuestStartScreenShown = true
    end

    quest:FadeScreenIn()
    PhaseOne(quest)

    if not quest:NewScriptFrame() then return end

    while not S.MissionFailed and S.CurrentStage ~= MC_STAGE_OUTRO_FIN do
        if not quest:NewScriptFrame() then return end
    end

    if S.MissionFailed then
        if S.CurrentStage > MC_STAGE_ONE then
            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                quest:RunCutsceneWithSetup("CS_MINIONCAMP_FAILED", { HERO = hero }, nil, false, true, true)
            end
        end
        quest:SetQuestAsFailed(activeQuest, true, "TEXT_QST_B08_QUEST_FAILED_BRIARDIED", true)
    else
        quest:SetQuestAsCompleted(activeQuest, true, true, false)
        quest:FadeScreenIn()
    end

    quest:SetCreatureGeneratorsEnabled("Darkwood3", true)
    quest:DeactivateQuestLater(activeQuest, 0)

    if S.ChantTimer then
        quest:DeregisterTimer(S.ChantTimer)
        S.ChantTimer = nil
    end
    if S.MinionSpawnTimer then
        quest:DeregisterTimer(S.MinionSpawnTimer)
        S.MinionSpawnTimer = nil
    end
end

function Main(quest)
    local S = MinionCampState
    S.Reset()

    S.ChantTimer = quest:RegisterTimer()
    quest:SetTimer(S.ChantTimer, 0)
    S.MinionSpawnTimer = quest:RegisterTimer()
    quest:SetTimer(S.MinionSpawnTimer, 0)

    quest:SetCreatureGeneratorsEnabled("Darkwood3", false)

    quest:AddEntityBinding("BriarRose",      "MinionCamp/Entities/BriarRose")
    quest:AddEntityBinding("MC_MinionGuard", "MinionCamp/Entities/MC_MinionGuard")
    quest:AddEntityBinding("MC_SpawnPoint",  "MinionCamp/Entities/MC_SpawnPoint")
    quest:AddEntityBinding("MC_Minion",      "MinionCamp/Entities/MC_Minion")
    quest:AddEntityBinding("FadeinSummoner", "MinionCamp/Entities/FadeinSummoner")
    quest:FinalizeEntityBindings()

    quest:CreateThread("MinionCamp_DoMission")
end
