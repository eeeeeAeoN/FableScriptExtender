-- BreakSiege.lua
-- Main quest script for Q_BreakSiege
-- Ported from NScript::CQ_BreakSiegeScript

local HERO_ABILITY_HEAL_LIFE        = 14
local BS_NO_OF_WAVES_IN_FIRST_ATTACK = 5
local BS_NO_OF_BANDITS_IN_WAVE       = 3
local BS_BANDIT_TYPE_FIRST_ATTACK    = "CREATURE_BANDIT_GRUNT_LEVEL3_A"
local BS_ENV_THEME                   = "ENVIRONMENT_HAUNTED"

BreakSiegeState = BreakSiegeState or {}

function BreakSiegeState.Reset()
    local S = BreakSiegeState
    S.MissionSucceeded      = false
    S.MissionFailed         = false
    S.BanditDemandsKnown    = false
    S.ChiefRefusesDemands   = false
    S.BanditLeaderFree      = false
    S.BanditSiegeStart      = false
    S.BanditsAttackHero     = false
    S.HasFirstWaveAttacked  = false
    S.StartSecondWave       = false
    S.HeroLetInTown         = false
    S.GuardFollowingHero    = false
    S.EndCutsceneStarts     = false
    S.EndCutsceneDone       = false
    S.AttackedBanditLeader  = false
    S.QuestStartScreenShown = false
    S.ReasonForFailure      = 0
end

function BreakSiegeState.GetQuestName(quest)
    local q = quest:GetActiveQuestName()
    if q and q ~= "" then return q end
    return "Q_BreakSiege"
end

function BreakSiegeState.AnyAlive(list)
    if type(list) ~= "table" then return false end
    for _, t in ipairs(list) do
        if t and not t:IsNull() and t:IsAlive() then
            return true
        end
    end
    return false
end

function BreakSiegeState.HitByHero(me)
    if not me or me:IsNull() then return false end
    if me:MsgIsHitBy("SCRIPT_NAME_HERO") then return true end
    if me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
       and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE, "SCRIPT_NAME_HERO") then
        return true
    end
    return false
end

function BreakSiegeState.SendBodyguardsToTheRightPlace(quest, tp1Name, tp2Name)
    local bodyguards = quest:GetAllThingsWithScriptName("BodyGuard") or {}
    local m1 = quest:GetThingWithScriptName(tp1Name)
    local m2 = quest:GetThingWithScriptName(tp2Name)
    if #bodyguards >= 1 and bodyguards[1] and not bodyguards[1]:IsNull() and m1 and not m1:IsNull() and m1:IsAlive() then
        quest:EntityTeleportToThing(bodyguards[1], m1)
    end
    if #bodyguards >= 2 and bodyguards[2] and not bodyguards[2]:IsNull() and m2 and not m2:IsNull() and m2:IsAlive() then
        quest:EntityTeleportToThing(bodyguards[2], m2)
    end
end

function Init(quest)
    BreakSiegeState.Reset()
    local activeQuest = BreakSiegeState.GetQuestName(quest)

    quest:AddQuestRegion(activeQuest, "KnotholeGlade")
    quest:AddQuestRegion(activeQuest, "DemonDoor_KnotholeGlade")

    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NAKED",            1,  500, 1300, false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NODAMAGE",         3,  400, 1800, false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NOWEAPONS",        6,  400, 1900, false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_HIRENOGUARDS",     25, 800, 1600, false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_KILLBANDITLEADER", 26, 500, 1200, false, "", 0)

    quest:SetMasterGameState("BreakSiegeNoAssistance", true)
    quest:SetMasterGameState("BreakSiegeKilledLeader", false)
end

function OnPersist(quest, context)
    local S = BreakSiegeState
    S.BanditDemandsKnown    = quest:PersistTransferBool(context, "BanditDemandsKnown",    S.BanditDemandsKnown)
    S.ChiefRefusesDemands   = quest:PersistTransferBool(context, "ChiefRefusesDemands",   S.ChiefRefusesDemands)
    S.BanditLeaderFree      = quest:PersistTransferBool(context, "BanditLeaderFree",      S.BanditLeaderFree)
    S.BanditSiegeStart      = quest:PersistTransferBool(context, "BanditSiegeStart",      S.BanditSiegeStart)
    S.BanditsAttackHero     = quest:PersistTransferBool(context, "BanditsAttackHero",     S.BanditsAttackHero)
    S.HasFirstWaveAttacked  = quest:PersistTransferBool(context, "HasFirstWaveAttacked",  S.HasFirstWaveAttacked)
    S.StartSecondWave       = quest:PersistTransferBool(context, "StartSecondWave",       S.StartSecondWave)
    S.HeroLetInTown         = quest:PersistTransferBool(context, "HeroLetInTown",         S.HeroLetInTown)
    S.GuardFollowingHero    = quest:PersistTransferBool(context, "GuardFollowingHero",    S.GuardFollowingHero)
    S.EndCutsceneStarts     = quest:PersistTransferBool(context, "EndCutsceneStarts",     S.EndCutsceneStarts)
    S.EndCutsceneDone       = quest:PersistTransferBool(context, "EndCutsceneDone",       S.EndCutsceneDone)
    S.QuestStartScreenShown = quest:PersistTransferBool(context, "QuestStartScreenShown", S.QuestStartScreenShown)
end

function BS_WatchForOpenGates(quest)
    local S = BreakSiegeState
    while not S.BanditSiegeStart do
        if not quest:NewScriptFrame() then return end
    end

    local activeQuest = S.GetQuestName(quest)
    local spawnPoints = quest:GetAllThingsWithScriptName("MB_BanditSpawn") or {}
    local campMarker  = quest:GetThingWithScriptName("MK_BS_INTRO_LEADER")

    if not S.HasFirstWaveAttacked then
        local streamDelay = quest:RegisterTimer()
        quest:SetTimer(streamDelay, 0)
        local heroEnteredCamp = false

        for _ = 1, BS_NO_OF_WAVES_IN_FIRST_ATTACK do
            local spawned = 0
            while spawned < BS_NO_OF_BANDITS_IN_WAVE do
                if not quest:NewScriptFrame() then
                    quest:DeregisterTimer(streamDelay)
                    return
                end
                if quest:GetTimer(streamDelay) == 0 and #spawnPoints > 0 then
                    local sp = spawnPoints[math.random(1, #spawnPoints)]
                    if sp and not sp:IsNull() and sp:IsAlive() then
                        local b = quest:CreateCreatureNearby(BS_BANDIT_TYPE_FIRST_ATTACK, sp:GetPos(), 5.0, "BanditFirstWave")
                        if b and not b:IsNull() and b:IsAlive() then
                            quest:EntityAttachToScript(b, activeQuest)
                        end
                    end
                    quest:SetTimer(streamDelay, 2)
                    spawned = spawned + 1
                end
                local hero = quest:GetHero()
                if hero and not hero:IsNull() and campMarker and not campMarker:IsNull() and campMarker:IsAlive()
                   and quest:IsDistanceBetweenThingsUnder(campMarker, hero, 20.0) then
                    heroEnteredCamp = true
                    break
                end
            end

            local bandits = quest:GetAllThingsWithScriptName("BanditFirstWave") or {}
            if not heroEnteredCamp then
                while S.AnyAlive(bandits) do
                    if not quest:NewScriptFrame() then
                        quest:DeregisterTimer(streamDelay)
                        return
                    end
                    local hero = quest:GetHero()
                    if hero and not hero:IsNull() and campMarker and not campMarker:IsNull() and campMarker:IsAlive()
                       and quest:IsDistanceBetweenThingsUnder(campMarker, hero, 20.0) then
                        heroEnteredCamp = true
                        break
                    end
                end
            end

            if heroEnteredCamp then break end
        end

        S.HasFirstWaveAttacked = true
        quest:DeregisterTimer(streamDelay)
    end

    local firstWaveBandits = quest:GetAllThingsWithScriptName("BanditFirstWave") or {}
    while true do
        if not S.AnyAlive(firstWaveBandits) and quest:IsRegionLoaded("KnotholeGlade") then
            S.StartSecondWave = true
        end
        if not quest:NewScriptFrame() then return end
    end
end

function BS_WatchForWinLoseConditions(quest)
    local S = BreakSiegeState
    local bandits     = quest:GetAllThingsWithScriptName("BanditAttacker") or {}
    local addedLeader = false

    while S.AnyAlive(bandits) or not quest:IsRegionLoaded("KnotholeGlade") do
        if not addedLeader and S.AttackedBanditLeader then
            local leaders = quest:GetAllThingsWithScriptName("BanditSiegeLeader") or {}
            for _, l in ipairs(leaders) do
                table.insert(bandits, l)
            end
            addedLeader = true
        end
        if not quest:NewScriptFrame() then return end
    end

    if not S.StartSecondWave and S.BanditSiegeStart then
        while not S.StartSecondWave do
            if not quest:NewScriptFrame() then return end
        end
    end

    if not S.MissionFailed then
        local prisoner = quest:GetThingWithScriptName("ImprisonedBanditLeader")
        if prisoner and not prisoner:IsNull() and prisoner:IsAlive() then
            quest:EntitySetAsKillable(prisoner, false, false)
        end
        S.MissionSucceeded = true
    end
end

local FAILURE_REASONS = {
    [1] = "TEXT_QST_018_QUEST_FAILED_PRISONER_DIED",
    [2] = "TEXT_QST_018_QUEST_FAILED_CHIEF_DIED",
    [3] = "TEXT_QST_018_QUEST_FAILED_PRISONER_ESCAPED",
}

function BS_WatchForTermination(quest)
    local S          = BreakSiegeState
    local khgVillage = quest:GetThingWithScriptName("VILLAGE_KNOTHOLEGLADE")
    local function ApplySiegeAtmosphere()
        if khgVillage and not khgVillage:IsNull() then
            quest:SetVillageLimbo(khgVillage, true)
        end
        quest:TransitionToTheme(BS_ENV_THEME, 0.5)
        quest:EnableDecals(false)
    end

    ApplySiegeAtmosphere()

    while not S.MissionFailed and not S.MissionSucceeded do
        local loaded = quest:MsgOnRegionLoaded()
        if loaded == "KnotholeGlade" then
            ApplySiegeAtmosphere()
        end
        if not quest:NewScriptFrame() then return end
    end

    if khgVillage and not khgVillage:IsNull() then
        quest:SetVillageLimbo(khgVillage, false)
    end

    local blockage = quest:GetThingWithScriptName("Blockage")
    if blockage and not blockage:IsNull() then
        quest:RemoveThing(blockage, false, true)
    end
    local gate = quest:GetThingWithScriptName("KG_Gate")
    if gate and not gate:IsNull() and gate:IsAlive() then
        quest:OpenDoor(gate)
    end

    S.EndCutsceneStarts = true
    while not S.EndCutsceneDone do
        if not quest:NewScriptFrame() then return end
    end

    quest:SetWeaponOutCrimeEnabled(true)

    local activeQuest = S.GetQuestName(quest)
    if not S.MissionFailed then
        quest:SetQuestAsCompleted(activeQuest, true, true, false)
        quest:SetMasterGameState("BreakSiegeFinished", true)
    else
        local reason = FAILURE_REASONS[S.ReasonForFailure] or "There is no reason"
        quest:SetQuestAsFailed(activeQuest, true, reason, true)
    end

    quest:ResetToDefaultTheme(0.2)
    quest:EnableDecals(true)
    quest:Pause(0.1)
    quest:FadeScreenIn()

    while quest:IsRegionLoaded("KnotholeGlade") do
        if not quest:NewScriptFrame() then return end
    end
    quest:DeactivateQuestLater(activeQuest, 0)
end

function Main(quest)
    local S = BreakSiegeState
    local activeQuest = S.GetQuestName(quest)

    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_BREAK_SIEGE_OBJECTIVE_01", "KnotholeGlade", "KnotholeGlade")

    quest:AddEntityBinding("ImprisonedBanditLeader", "BreakSiege/Entities/ImprisonedBanditLeader")
    quest:AddEntityBinding("KG_ChiefBreakSiege",     "BreakSiege/Entities/KG_ChiefBreakSiege")
    quest:AddEntityBinding("GuardToHelpDefend",      "BreakSiege/Entities/GuardToHelpDefend")
    quest:AddEntityBinding("BanditAttacker",         "BreakSiege/Entities/BanditAttacker")
    quest:AddEntityBinding("BanditSiegeLeader",      "BreakSiege/Entities/BanditSiegeLeader")
    quest:AddEntityBinding("KG_Sheriff",             "BreakSiege/Entities/KG_Sheriff")
    quest:AddEntityBinding("GuardHoldingBandit",     "BreakSiege/Entities/GuardHoldingBandit")
    quest:AddEntityBinding("BanditFirstWave",        "BreakSiege/Entities/BanditFirstWave")
    quest:AddEntityBinding("DisplacedTrader",        "BreakSiege/Entities/DisplacedTrader")
    quest:FinalizeEntityBindings()

    while not quest:IsRegionLoaded("KnotholeGlade") do
        if not quest:NewScriptFrame() then return end
    end

    quest:CreateThread("BS_WatchForOpenGates",        { region = "KnotholeGlade" })
    quest:CreateThread("BS_WatchForWinLoseConditions", { region = "KnotholeGlade" })
    quest:CreateThread("BS_WatchForTermination")

    if not S.BanditSiegeStart then
        local gate = quest:GetThingWithScriptName("KG_Gate")
        if gate and not gate:IsNull() and gate:IsAlive() then
            quest:CloseDoor(gate)
            quest:SetThingPersistent(gate, true)
        end
    end
end
