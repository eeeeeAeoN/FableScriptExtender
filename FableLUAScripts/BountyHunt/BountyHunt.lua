-- BountyHunt quest script (ported from NScript::CQ_BountyHuntScript)

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local CREATURE_GROUP_BANDIT      = 4
local CREATURE_GROUP_EARTH_TROLL = 32768

BountyHuntConstants = {
    NakedBoastCost         = 600,
    NakedBoastReward       = 1500,
    NoDamageBoastCost      = 500,
    NoDamageBoastReward    = 2500,
    BoastTimeLimit         = 300,
    BoastCostTimeLimit     = 1000,
    BoastRewardTimeLimit   = 2200,
    BoastCostDecapitation  = 600,
    BoastRewardDecapitation = 2000,
    GoldReward             = 100,
    RewardObject           = "OBJECT_TREASURE_CLUE_1",
    RenownHostage1         = 100,
    RenownHostage2         = 100,
    CompletionMorality     = 0.02,
    GruntWanderDist        = 10.0,
    Hostage2WanderDist     = 2.0,
    Deputy1WanderDist      = 6.0,
    Deputy1AttackProx      = 15.0,
    Deputy2WanderDist      = 8.0,
    Deputy2AttackProx      = 7.0,
}

BountyHuntState = BountyHuntState or {
    QuestFailed                   = false,
    QuestSucceeded                = false,
    QuestOver                     = false,
    QuestStarted                  = false,
    FishermanDeactivated          = false,
    VillagerKilled                = false,
    VillagerIntroDone             = false,
    LeaderKilled                  = false,
    Deputy1Killed                 = false,
    Deputy2Killed                 = false,
    Hostage1Killed                = false,
    Hostage2Killed                = false,
    Hostage1Safe                  = false,
    Hostage2Safe                  = false,
    Deputy1Escaped                = false,
    LeaderEscaped                 = false,
    Deputy1IntroComplete          = false,
    Deputy2IntroComplete          = false,
    LeaderIntro1Complete          = false,
    LeaderIntro2Complete          = false,
    LeaderAttackingHostage        = false,
    LeaderAttackingHero           = false,
    LeaderRansomPaid              = false,
    LeaderRansomDenied            = false,
    LeaderLeftHostage             = false,
    LeaderReachedMoney            = false,
    LeaderAttackedAfterRansomPaid = false,
    LeaderChargeComplete          = false,
    LeaderCutsceneComplete        = false,
    LeaderCutsceneStarted         = false,
    SpawnDeputy1Grunts            = false,
    SpawnDeputy2Grunts            = false,
    SpawnLeaderGrunts             = false,
    AllDeputy1GruntsKilled        = false,
    AllDeputy2GruntsKilled        = false,
    AllLeaderGruntsKilled         = false,
    AllLeaderChargeGruntsKilled   = false,
    AllGruntsKilled               = false,
    BanditCutsceneDone            = false,
    FishComplete                  = false,
    LakeComplete                  = false,
    BountyHuntIntroComplete       = false,
    BanditGruntTextCounter        = 0,
    BoastQuestInfoDisplayed       = false,

    BoastActiveTimeLimit          = false,
    BoastActiveDecapitation       = false,
    BoastTimerID                  = -1,
    BoastTime                     = nil,
    TeleportInfo                  = {},

    ActiveDeputy1                 = nil,
    ActiveDeputy2                 = nil,
    ActiveHostage1                = nil,
    ActiveHostage2                = nil,
    ActiveLeader                  = nil,
}

function BountyHuntState.GetQuestName(quest)
    local name = quest:GetActiveQuestName()
    if not name or name == "" then
        return "Q_BountyHunt"
    end
    return name
end

function BountyHuntState.EnsureBoastTimer(quest)
    local S = BountyHuntState
    if not S.BoastTime then
        S.BoastTime = quest:RegisterTimer()
        quest:SetTimer(S.BoastTime, BountyHuntConstants.BoastTimeLimit)
    end
end

function BountyHuntState.AddTeleportInfo(entry)
    local S = BountyHuntState
    for i, t in ipairs(S.TeleportInfo) do
        if t.scriptName == entry.scriptName then
            S.TeleportInfo[i] = entry
            return
        end
    end
    table.insert(S.TeleportInfo, entry)
end

local function Acquire(quest, thing)
    if not thing or thing:IsNull() then return false end
    while not thing:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() then return false end
    end
    return true
end

local function AreAllDead(list)
    if not list then return true end
    for _, t in ipairs(list) do
        if t and not t:IsNull() and t:IsAlive() then
            return false
        end
    end
    return true
end

function BountyHuntState.SpawnBanditGangGrunts(quest, spawnName)
    local spawnPoints = quest:GetAllThingsWithScriptName(spawnName) or {}
    local gruntDefs = {
        "CREATURE_BANDIT_GRUNT_LEVEL3_A",
        "CREATURE_BANDIT_GRUNT_LEVEL3_B",
        "CREATURE_BANDIT_GRUNT_LEVEL3_C",
        "CREATURE_BANDIT_GRUNT_LEVEL3_D",
    }
    local activeQuest = BountyHuntState.GetQuestName(quest)

    for _, spawnMkr in ipairs(spawnPoints) do
        if spawnMkr and not spawnMkr:IsNull() and spawnMkr:IsAlive() then
            local def   = gruntDefs[math.random(1, #gruntDefs)]
            local grunt = quest:CreateCreature(def, spawnMkr:GetPos(), "BH_GangGruntSpawn")
            if grunt and not grunt:IsNull() then
                while not grunt:IsAlive() do
                    if not quest:NewScriptFrame() then return end
                end
                grunt:SetDataString(spawnMkr:GetDataString())
                quest:EntityAttachToScript(grunt, activeQuest)
            end
        end
    end
end

local function AddBoastQuestInfo(quest)
    local S = BountyHuntState
    S.EnsureBoastTimer(quest)
    quest:SetTimer(S.BoastTime, BountyHuntConstants.BoastTimeLimit)
    S.BoastTimerID            = quest:AddQuestInfoTimer(S.BoastTime, "HUD_CLOCK_ICON", 1.0)
    S.BoastQuestInfoDisplayed = true
    quest:DisplayQuestInfo(true)
end

function Init(quest)
    local S = BountyHuntState
    local C = BountyHuntConstants
    local qName = S.GetQuestName(quest)

    quest:AddQuestRegion(qName, "LookoutPoint")
    quest:AddQuestRegion(qName, "GreatwoodEntrance")
    quest:AddQuestRegion(qName, "GreatwoodLake")
    quest:AddQuestRegion(qName, "Fisherman")

    S.QuestFailed                   = false
    S.QuestSucceeded                = false
    S.QuestOver                     = false
    S.QuestStarted                  = false
    S.FishermanDeactivated          = false
    S.VillagerKilled                = false
    S.VillagerIntroDone             = false
    S.LeaderKilled                  = false
    S.Deputy1Killed                 = false
    S.Deputy2Killed                 = false
    S.Hostage1Killed                = false
    S.Hostage2Killed                = false
    S.Hostage1Safe                  = false
    S.Hostage2Safe                  = false
    S.Deputy1Escaped                = false
    S.LeaderEscaped                 = false
    S.Deputy1IntroComplete          = false
    S.Deputy2IntroComplete          = false
    S.LeaderIntro1Complete          = false
    S.LeaderIntro2Complete          = false
    S.LeaderAttackingHostage        = false
    S.LeaderAttackingHero           = false
    S.LeaderRansomPaid              = false
    S.LeaderRansomDenied            = false
    S.LeaderLeftHostage             = false
    S.LeaderReachedMoney            = false
    S.LeaderAttackedAfterRansomPaid = false
    S.LeaderChargeComplete          = false
    S.LeaderCutsceneComplete        = false
    S.LeaderCutsceneStarted         = false
    S.SpawnDeputy1Grunts            = false
    S.SpawnDeputy2Grunts            = false
    S.SpawnLeaderGrunts             = false
    S.AllDeputy1GruntsKilled        = false
    S.AllDeputy2GruntsKilled        = false
    S.AllLeaderGruntsKilled         = false
    S.AllLeaderChargeGruntsKilled   = false
    S.AllGruntsKilled               = false
    S.BanditCutsceneDone            = false
    S.FishComplete                  = false
    S.LakeComplete                  = false
    S.BountyHuntIntroComplete       = false
    S.BanditGruntTextCounter        = 0
    S.BoastQuestInfoDisplayed       = false
    S.BoastActiveTimeLimit          = false
    S.BoastActiveDecapitation       = false
    S.BoastTimerID                  = -1
    S.TeleportInfo                  = {}

    S.ActiveDeputy1                 = nil
    S.ActiveDeputy2                 = nil
    S.ActiveHostage1                = nil
    S.ActiveHostage2                = nil
    S.ActiveLeader                  = nil

    S.EnsureBoastTimer(quest)
    quest:SetTimer(S.BoastTime, C.BoastTimeLimit)

    quest:SetMasterGameState("BountyHuntWithinTimeLimit", false)
    quest:SetMasterGameState("BountyHuntTimeLimitExceeded", false)
    quest:SetMasterGameState("BountyHuntDecapitation", false)

    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NAKED",            1,  C.NakedBoastCost,        C.NakedBoastReward,        false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NODAMAGE",         3,  C.NoDamageBoastCost,     C.NoDamageBoastReward,     false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_TIMELIMIT",        15, C.BoastCostTimeLimit,    C.BoastRewardTimeLimit,    false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_DECAPITATELEADER", 16, C.BoastCostDecapitation, C.BoastRewardDecapitation, false, "", 0)
end

function OnPersist(quest, context)
    local S = BountyHuntState
    S.QuestFailed                   = quest:PersistTransferBool(context, "QuestFailed", S.QuestFailed)
    S.QuestSucceeded                = quest:PersistTransferBool(context, "QuestSucceeded", S.QuestSucceeded)
    S.QuestOver                     = quest:PersistTransferBool(context, "QuestOver", S.QuestOver)
    S.QuestStarted                  = quest:PersistTransferBool(context, "QuestStarted", S.QuestStarted)
    S.FishermanDeactivated          = quest:PersistTransferBool(context, "FishermanDeactivated", S.FishermanDeactivated)
    S.VillagerKilled                = quest:PersistTransferBool(context, "VillagerKilled", S.VillagerKilled)
    S.VillagerIntroDone             = quest:PersistTransferBool(context, "VillagerIntroDone", S.VillagerIntroDone)
    S.LeaderKilled                  = quest:PersistTransferBool(context, "LeaderKilled", S.LeaderKilled)
    S.Deputy1Killed                 = quest:PersistTransferBool(context, "Deputy1Killed", S.Deputy1Killed)
    S.Deputy2Killed                 = quest:PersistTransferBool(context, "Deputy2Killed", S.Deputy2Killed)
    S.Hostage1Killed                = quest:PersistTransferBool(context, "Hostage1Killed", S.Hostage1Killed)
    S.Hostage2Killed                = quest:PersistTransferBool(context, "Hostage2Killed", S.Hostage2Killed)
    S.Hostage1Safe                  = quest:PersistTransferBool(context, "Hostage1Safe", S.Hostage1Safe)
    S.Hostage2Safe                  = quest:PersistTransferBool(context, "Hostage2Safe", S.Hostage2Safe)
    S.Deputy1Escaped                = quest:PersistTransferBool(context, "Deputy1Escaped", S.Deputy1Escaped)
    S.LeaderEscaped                 = quest:PersistTransferBool(context, "LeaderEscaped", S.LeaderEscaped)
    S.Deputy1IntroComplete          = quest:PersistTransferBool(context, "Deputy1IntroComplete", S.Deputy1IntroComplete)
    S.Deputy2IntroComplete          = quest:PersistTransferBool(context, "Deputy2IntroComplete", S.Deputy2IntroComplete)
    S.LeaderIntro1Complete          = quest:PersistTransferBool(context, "LeaderIntro1Complete", S.LeaderIntro1Complete)
    S.LeaderIntro2Complete          = quest:PersistTransferBool(context, "LeaderIntro2Complete", S.LeaderIntro2Complete)
    S.LeaderAttackingHostage        = quest:PersistTransferBool(context, "LeaderAttackingHostage", S.LeaderAttackingHostage)
    S.LeaderAttackingHero           = quest:PersistTransferBool(context, "LeaderAttackingHero", S.LeaderAttackingHero)
    S.LeaderRansomPaid              = quest:PersistTransferBool(context, "LeaderRansomPaid", S.LeaderRansomPaid)
    S.LeaderRansomDenied            = quest:PersistTransferBool(context, "LeaderRansomDenied", S.LeaderRansomDenied)
    S.LeaderLeftHostage             = quest:PersistTransferBool(context, "LeaderLeftHostage", S.LeaderLeftHostage)
    S.LeaderReachedMoney            = quest:PersistTransferBool(context, "LeaderReachedMoney", S.LeaderReachedMoney)
    S.LeaderAttackedAfterRansomPaid = quest:PersistTransferBool(context, "LeaderAttackedAfterRansomPaid", S.LeaderAttackedAfterRansomPaid)
    S.LeaderChargeComplete          = quest:PersistTransferBool(context, "LeaderChargeComplete", S.LeaderChargeComplete)
    S.LeaderCutsceneComplete        = quest:PersistTransferBool(context, "LeaderCutsceneComplete", S.LeaderCutsceneComplete)
    S.SpawnDeputy1Grunts            = quest:PersistTransferBool(context, "SpawnDeputy1Grunts", S.SpawnDeputy1Grunts)
    S.SpawnDeputy2Grunts            = quest:PersistTransferBool(context, "SpawnDeputy2Grunts", S.SpawnDeputy2Grunts)
    S.SpawnLeaderGrunts             = quest:PersistTransferBool(context, "SpawnLeaderGrunts", S.SpawnLeaderGrunts)
    S.AllDeputy1GruntsKilled        = quest:PersistTransferBool(context, "AllDeputy1GruntsKilled", S.AllDeputy1GruntsKilled)
    S.AllDeputy2GruntsKilled        = quest:PersistTransferBool(context, "AllDeputy2GruntsKilled", S.AllDeputy2GruntsKilled)
    S.AllLeaderGruntsKilled         = quest:PersistTransferBool(context, "AllLeaderGruntsKilled", S.AllLeaderGruntsKilled)
    S.AllLeaderChargeGruntsKilled   = quest:PersistTransferBool(context, "AllLeaderChargeGruntsKilled", S.AllLeaderChargeGruntsKilled)
    S.AllGruntsKilled               = quest:PersistTransferBool(context, "AllGruntsKilled", S.AllGruntsKilled)
    S.BanditCutsceneDone            = quest:PersistTransferBool(context, "BanditCutsceneDone", S.BanditCutsceneDone)
    S.FishComplete                  = quest:PersistTransferBool(context, "FishComplete", S.FishComplete)
    S.LakeComplete                  = quest:PersistTransferBool(context, "LakeComplete", S.LakeComplete)
    S.BountyHuntIntroComplete       = quest:PersistTransferBool(context, "BountyHuntIntroComplete", S.BountyHuntIntroComplete)
    S.BanditGruntTextCounter        = quest:PersistTransferInt(context, "BanditGruntTextCounter", S.BanditGruntTextCounter)
    S.BoastQuestInfoDisplayed       = quest:PersistTransferBool(context, "BoastQuestInfoDisplayed", S.BoastQuestInfoDisplayed)
end

function WatchForQuestInfoDisplayConditions(quest)
    local S = BountyHuntState
    if not S.BoastActiveTimeLimit then return end

    while true do
        if S.BoastQuestInfoDisplayed then
            if S.QuestSucceeded or S.QuestFailed or quest:GetMasterGameState("BountyHuntTimeLimitExceeded") then
                quest:DisplayQuestInfo(false)
                S.BoastQuestInfoDisplayed = false
                if S.BoastTimerID >= 0 then
                    quest:RemoveQuestInfoElement(S.BoastTimerID)
                    S.BoastTimerID = -1
                end
                return
            end
        elseif S.BoastActiveTimeLimit and not S.QuestSucceeded and not S.QuestFailed then
            while not S.QuestStarted do
                if not quest:NewScriptFrame() then return end
            end
            AddBoastQuestInfo(quest)
        end
        if not quest:NewScriptFrame() then return end
    end
end

function WatchForBoasts(quest)
    local S = BountyHuntState
    S.EnsureBoastTimer(quest)

    while true do
        local boasts = quest:MsgOnBoastsMade()
        if boasts then
            for _, info in ipairs(boasts) do
                if info and info.id == 15 and not S.BoastActiveTimeLimit then
                    S.BoastActiveTimeLimit = true
                    quest:CreateThread("WatchForQuestInfoDisplayConditions")
                elseif info and info.id == 16 and not S.BoastActiveDecapitation then
                    S.BoastActiveDecapitation = true
                end
            end
        end

        if S.BoastActiveTimeLimit and quest:GetTimer(S.BoastTime) <= 0
           and not quest:GetMasterGameState("BountyHuntTimeLimitExceeded") then
            quest:SetMasterGameState("BountyHuntTimeLimitExceeded", true)
        end

        if not quest:NewScriptFrame() then return end
    end
end

function WatchForEnableFisherCreekHutDoor(quest)
    while true do
        local reg = quest:MsgOnRegionLoaded()
        if reg == "Fisherman" then
            local door = quest:GetThingWithScriptName("FishermanHutDoor")
            if door and not door:IsNull() and door:IsAlive() then
                quest:OpenDoor(door)
            end
            return
        end
        if not quest:NewScriptFrame() then return end
    end
end

function WatchForQuestFailure(quest)
    local S = BountyHuntState
    while not ((S.VillagerKilled and not S.VillagerIntroDone) or S.Hostage1Killed or S.Hostage2Killed) do
        if not quest:NewScriptFrame() then return end
    end
    S.QuestFailed = true
end

function WatchForQuestSuccess(quest)
    local S = BountyHuntState
    while not (S.Hostage1Safe and S.Hostage2Safe) do
        if not quest:NewScriptFrame() then return end
    end
    S.QuestSucceeded = true
end

function WatchForAllGruntsKilled(quest)
    local allGrunts = quest:GetAllThingsWithScriptName("BH_GangGruntSpawn") or {}
    while not AreAllDead(allGrunts) do
        if not quest:NewScriptFrame() then return end
    end
    BountyHuntState.AllGruntsKilled = true
end

function WatchForDeputy1GruntsKilled(quest)
    local allGrunts = quest:GetAllThingsWithScriptName("BH_GangGruntSpawn") or {}
    while not AreAllDead(allGrunts) do
        if not quest:NewScriptFrame() then return end
    end
    BountyHuntState.AllDeputy1GruntsKilled = true
end

function WatchForDeputy2GruntsKilled(quest)
    local allGrunts = quest:GetAllThingsWithScriptName("BH_GangGruntSpawn") or {}
    while not AreAllDead(allGrunts) do
        if not quest:NewScriptFrame() then return end
    end
    BountyHuntState.AllDeputy2GruntsKilled = true
end

function WatchForLeaderGruntsKilled(quest)
    local allGrunts = quest:GetAllThingsWithScriptName("BH_GangGruntSpawn") or {}
    while not AreAllDead(allGrunts) do
        if not quest:NewScriptFrame() then return end
    end
    BountyHuntState.AllLeaderGruntsKilled = true
end

function WatchForLeaderChargeGruntsKilled(quest)
    local allGrunts = quest:GetAllThingsWithScriptName("BH_GangGruntSpawn") or {}
    while not AreAllDead(allGrunts) do
        if not quest:NewScriptFrame() then return end
    end
    BountyHuntState.AllLeaderChargeGruntsKilled = true
end

function WatchForDeputy1Killed(quest)
    local d1 = BountyHuntState.ActiveDeputy1
    while d1 and not d1:IsNull() do
        if d1:MsgIsKilledBy("") then
            BountyHuntState.Deputy1Killed = true
            return
        end
        if (d1:MsgIsHitBy("SCRIPT_NAME_HERO") or d1:MsgIsHitByAnyAggressiveSpecialAbilityFrom("SCRIPT_NAME_HERO"))
           and quest:GetHealth(d1) < 0.0001 then
            BountyHuntState.Deputy1Killed = true
            return
        end
        if not quest:NewScriptFrame() then return end
    end
end

function WatchForDeputy2Killed(quest)
    local d2 = BountyHuntState.ActiveDeputy2
    while d2 and not d2:IsNull() do
        if d2:MsgIsKilledBy("") then
            BountyHuntState.Deputy2Killed = true
            return
        end
        if not quest:NewScriptFrame() then return end
    end
end

function WatchForHostage1Killed(quest)
    local h1 = BountyHuntState.ActiveHostage1
    while h1 and not h1:IsNull() do
        if h1:MsgIsKilledBy("") then
            BountyHuntState.Hostage1Killed = true
            return
        end
        if not quest:NewScriptFrame() then return end
    end
end

function WatchForHostage2Killed(quest)
    local h2 = BountyHuntState.ActiveHostage2
    while h2 and not h2:IsNull() do
        if h2:MsgIsKilledBy("") then
            BountyHuntState.Hostage2Killed = true
            return
        end
        if not quest:NewScriptFrame() then return end
    end
end

function WatchForLeaderKilled(quest)
    local leader = BountyHuntState.ActiveLeader
    while leader and not leader:IsNull() do
        if leader:MsgIsKilledBy("") or quest:GetMasterGameState("BountyHuntDecapitation") then
            BountyHuntState.LeaderKilled = true
            return
        end
        if not quest:NewScriptFrame() then return end
    end
end

function WatchForDecapitation(quest)
    local leader = BountyHuntState.ActiveLeader
    while leader and not leader:IsNull() and leader:IsAlive() do
        if leader:MsgIsHitByHeroWithDecapitate() then
            quest:SetMasterGameState("BountyHuntDecapitation", true)
            return
        end
        if not quest:NewScriptFrame() then return end
    end
end

function Main(quest)
    local S = BountyHuntState
    local C = BountyHuntConstants
    local activeQuest = S.GetQuestName(quest)

    quest:AddEntityBinding("BH_Hostage1",       "BountyHunt/Entities/BH_Hostage1")
    quest:AddEntityBinding("BH_Hostage2",       "BountyHunt/Entities/BH_Hostage2")
    quest:AddEntityBinding("BH_GangLeader",     "BountyHunt/Entities/BH_GangLeader")
    quest:AddEntityBinding("BH_GangDeputy1",    "BountyHunt/Entities/BH_GangDeputy1")
    quest:AddEntityBinding("BH_GangDeputy2",    "BountyHunt/Entities/BH_GangDeputy2")
    quest:AddEntityBinding("BH_GangGrunt",      "BountyHunt/Entities/BH_GangGrunt")
    quest:AddEntityBinding("BH_GangGruntSpawn", "BountyHunt/Entities/BH_GangGruntSpawn")
    quest:FinalizeEntityBindings()

    quest:CreateThread("WatchForBoasts")

    if quest:IsQuestActive("V_Fisherman") and not quest:IsRegionLoaded("Fisherman") then
        quest:DeactivateQuest("V_Fisherman", 0)
        S.FishermanDeactivated = true
    end

    quest:CreateThread("WatchForEnableFisherCreekHutDoor")
    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_BOUNTY_HUNT_OBJECTIVE_01", "GreatwoodEntrance", "HeroGuildComplexInside")

    quest:SetCreatureGeneratorsCreatureGroupAsEnabled(CREATURE_GROUP_BANDIT, false)
    quest:SetCreatureGeneratorsCreatureGroupAsEnabled(CREATURE_GROUP_EARTH_TROLL, false)

    while not quest:IsRegionLoaded("LookoutPoint") do
        if not quest:NewScriptFrame() then return end
    end

    while true do
        local hero = quest:GetHero()
        local mkr  = quest:GetThingWithScriptName("P_BHHERO2")
        if hero and not hero:IsNull() and mkr and not mkr:IsNull()
           and quest:IsDistanceBetweenThingsUnder(hero, mkr, 10.0) then
            break
        end
        if not quest:NewScriptFrame() then return end
    end

    -- Intro cutscene 1 (LookoutPoint)
    local hero    = quest:GetHero()
    local hasHero = Acquire(quest, hero)
    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    local actors1 = {}
    if hero and not hero:IsNull() then actors1.Hero = hero end
    quest:PlayCutscene("CS_BOUNTYHUNT_INTRO", actors1, {}, {}, true)
    if hasHero and hero and not hero:IsNull() then hero:ReleaseControl() end
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()

    -- Wait for GreatwoodEntrance arrival from LookoutPoint
    while true do
        local reg = quest:MsgOnRegionLoaded()
        if reg == "GreatwoodEntrance" then
            hero = quest:GetHero()
            local ent = hero and not hero:IsNull() and quest:GetNearestWithDefName(hero, "REGION_ENTRANCE_POINT") or nil
            if ent and not ent:IsNull() and ent:IsAlive() and ent:GetDataString() == "FromLookoutPoint" then
                break
            end
        end
        if not quest:NewScriptFrame() then return end
    end

    S.BountyHuntIntroComplete = true
    while not quest:IsRegionLoaded("GreatwoodEntrance") do
        if not quest:NewScriptFrame() then return end
    end

    quest:CreateThread("WatchForQuestFailure")
    quest:CreateThread("WatchForQuestSuccess")

    -- Intro cutscene 2 (GreatwoodEntrance)
    local leader  = quest:GetThingWithScriptName("BH_GangLeader")
    local deputy1 = quest:GetThingWithScriptName("BH_GangDeputy1")
    local deputy2 = quest:GetThingWithScriptName("BH_GangDeputy2")
    local male    = quest:GetThingWithScriptName("BH_Hostage1")
    local female  = quest:GetThingWithScriptName("BH_Hostage2")
    hero          = quest:GetHero()

    local hasLeader  = Acquire(quest, leader)
    local hasDeputy1 = Acquire(quest, deputy1)
    local hasDeputy2 = Acquire(quest, deputy2)
    local hasMale    = Acquire(quest, male)
    local hasFemale  = Acquire(quest, female)
    hasHero          = Acquire(quest, hero)

    local actors2 = {}
    if leader  and not leader:IsNull()  then actors2.LEADER  = leader  end
    if deputy1 and not deputy1:IsNull() then actors2.DEPUTY  = deputy1 end
    if deputy2 and not deputy2:IsNull() then actors2.DEPUTY2 = deputy2 end
    if hero    and not hero:IsNull()    then actors2.HERO    = hero    end
    if female  and not female:IsNull()  then actors2.FEMALE  = female  end
    if male    and not male:IsNull()    then actors2.MALE    = male    end

    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    quest:PlayCutscene("CS_BOUNTYHUNT_INTRO_TWO", actors2, {}, {}, true)
    if hasHero   and hero   and not hero:IsNull()   then hero:ReleaseControl()   end
    if hasFemale and female and not female:IsNull() then female:ReleaseControl() end
    if hasMale   and male   and not male:IsNull()   then male:ReleaseControl()   end
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    if hasLeader  and leader  and not leader:IsNull()  then leader:ReleaseControl()  end
    if hasDeputy1 and deputy1 and not deputy1:IsNull() then deputy1:ReleaseControl() end
    if hasDeputy2 and deputy2 and not deputy2:IsNull() then deputy2:ReleaseControl() end

    S.BanditCutsceneDone = true
    S.SpawnBanditGangGrunts(quest, "M_BH_GruntSpawnEntrance1")
    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_BOUNTY_HUNT_OBJECTIVE_02", "Fisherman", "HeroGuildComplexInside")
    quest:KickOffQuestStartScreen(activeQuest, true, false)
    S.QuestStarted = true

    -- Teleport respawn loop across regions
    while not S.QuestSucceeded and not S.QuestFailed do
        local reg = quest:MsgOnRegionLoaded()
        if reg and reg ~= "" then
            for _, t in ipairs(S.TeleportInfo) do
                if t.teleportTo ~= "" then
                    local match = (reg == "GreatwoodEntrance" and t.teleportTo == "GreatwoodEntrance" and S.FishComplete)
                        or (reg == "GreatwoodLake" and t.teleportTo == "GreatwoodLake" and S.FishComplete and S.Deputy1Killed)
                        or (reg == "Fisherman" and t.teleportTo == "Fisherman")
                    if match then
                        local existing = quest:GetThingWithScriptName(t.scriptName)
                        if not (existing and not existing:IsNull() and existing:IsAlive()) then
                            local mkr = quest:GetThingWithScriptName(t.teleportMkr)
                            if mkr and not mkr:IsNull() then
                                local c = quest:CreateCreature(t.defName, mkr:GetPos(), t.scriptName)
                                if c and not c:IsNull() then
                                    quest:EntitySetAppearanceSeed(c, t.appearanceSeed)
                                    quest:ModifyThingHealth(c, t.health - quest:GetHealth(c), false)
                                    quest:SetThingHasInformation(c, false, false, false)
                                    quest:EntityAttachToScript(c, activeQuest)
                                end
                            end
                        end
                        t.defName        = ""
                        t.appearanceSeed = 0
                        t.health         = 0.0
                        t.scriptName     = ""
                        t.teleportTo     = ""
                        t.teleportMkr    = ""
                    end
                end
            end
        end
        if not quest:NewScriptFrame() then return end
    end

    if S.FishermanDeactivated then
        quest:ActivateQuest("V_Fisherman")
    end

    if S.QuestFailed then
        if S.VillagerKilled and not S.VillagerIntroDone then
            quest:SetQuestAsFailed(activeQuest, true, "TEXT_QST_017_QUEST_FAILED_INTRO", true)
        elseif S.Hostage1Killed then
            quest:SetQuestAsFailed(activeQuest, true, "TEXT_QST_017_QUEST_FAILED_HOSTAGE1", true)
        elseif S.Hostage2Killed then
            quest:SetQuestAsFailed(activeQuest, true, "TEXT_QST_017_QUEST_FAILED_HOSTAGE2", true)
        end
    elseif S.QuestSucceeded then
        if S.BoastActiveTimeLimit and S.BoastTime and quest:GetTimer(S.BoastTime) > 0 then
            quest:SetMasterGameState("BountyHuntWithinTimeLimit", true)
        end
        quest:GiveHeroMorality(C.CompletionMorality)
        quest:SetQuestAsCompleted(activeQuest, true, true, false)
    end

    quest:CreateThread("WatchForAllGruntsKilled")

    if S.QuestFailed then
        if quest:IsRegionLoaded("Fisherman") then
            while not quest:MsgOnRegionLoaded()
                  and (((not S.Deputy1Escaped and not S.Deputy1Killed)) or not S.AllGruntsKilled) do
                if not quest:NewScriptFrame() then break end
            end
        elseif quest:IsRegionLoaded("GreatwoodLake") then
            while not quest:MsgOnRegionLoaded()
                  and (((not S.LeaderEscaped and not S.LeaderKilled)) or not S.AllGruntsKilled) do
                if not quest:NewScriptFrame() then break end
            end
        end
    elseif S.QuestSucceeded then
        if quest:IsRegionLoaded("GreatwoodLake") then
            while (not S.LakeComplete or not S.AllGruntsKilled) and not quest:MsgOnRegionLoaded() do
                if not quest:NewScriptFrame() then break end
            end
        end
    end

    if S.BoastTime then
        quest:DeregisterTimer(S.BoastTime)
        S.BoastTime = nil
    end

    quest:SetCreatureGeneratorsCreatureGroupAsEnabled(CREATURE_GROUP_BANDIT, true)
    quest:SetCreatureGeneratorsCreatureGroupAsEnabled(CREATURE_GROUP_EARTH_TROLL, true)
    quest:DeactivateQuestLater(activeQuest, 0)
end
