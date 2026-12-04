-- EscortTrader quest script (ported from NScript::CQR_EscortTraderScript)

local SCRIPT_AI_PRIORITY_HIGHEST = 5

EscortTraderQuestStage = {
    QUEST_STAGE_NONE            = 0,
    QUEST_STAGE_SETUP           = 1,
    QUEST_STAGE_HIRED_FOLLOWING = 2,
    QUEST_STAGE_HIRED_WAITING   = 3,
    QUEST_STAGE_MAX             = 4,
}

EscortTraderSuccessType = {
    ET_SUCCESS_TYPE_LOW     = 0,
    ET_SUCCESS_TYPE_MEDIUM  = 1,
    ET_SUCCESS_TYPE_HIGH    = 2,
    ET_SUCCESS_TYPE_PERFECT = 3,
}

EscortTraderConstants = {
    EscortTraderRewardDownpayment    = 125,
    EscortTraderAttackComplaintTime  = 30,
    EscortTraderRewardObjectPerfect  = {
        "OBJECT_MANA_POTION",
        "OBJECT_GEMSTONE_JET",
        "OBJECT_GEMSTONE_RUBY",
        "OBJECT_GEMSTONE_EMERALD",
        "OBJECT_GEMSTONE_DIAMOND",
        "OBJECT_LIGHTNING_AUGMENTATION",
    },
    EscortTraderRegionExitWait       = 10.0,
    EscortTraderRegionExitStop       = 2.5,
    EscortTraderRegionExitDist       = 12.5,
    EscortTraderHitCountHigh         = 3,
    EscortTraderHitCountMedium       = 7,
    EscortTraderHealthHigh           = 0.90,
    EscortTraderHealthMedium         = 0.50,
    EscortTraderFollowProximity1     = 15.0,
    EscortTraderFollowProximity2     = 30.0,
    EscortTraderProximityTimer       = 10,
    EscortTraderHitDetectTimer       = 10,
    EscortTraderExpressionDetectTimer = 30,
    EscortTraderSpawnedBanditType    = {
        "CREATURE_BANDIT_GRUNT",
        "CREATURE_BANDIT_LIEUTENANT",
        "CREATURE_BANDIT_ARCHER",
        "CREATURE_BANDIT_FIRE_ARCHER",
    },
    EscortTraderExperience           = 100,
    EscortTraderRenown               = 100,
    EscortTraderFailureRenown        = -100,
    TraderRandomSpeechTimerMax       = 40,
    TraderRandomSpeechTimerVar       = 15,
    EscortTraderWanderDistance       = 20.0,

    RouteStatic = { "LookoutPoint", "GreatwoodEntrance", "GreatwoodLake", "OrchardFarm" },
    RandomSpeechFollow = {
        "TEXT_QST_053_RANDOM_FOLLOW_00",
        "TEXT_QST_053_RANDOM_FOLLOW_10",
        "TEXT_QST_053_RANDOM_FOLLOW_20",
        "TEXT_QST_053_RANDOM_FOLLOW_30",
        "TEXT_QST_053_RANDOM_FOLLOW_40",
        "TEXT_QST_053_RANDOM_FOLLOW_50",
        "TEXT_QST_053_RANDOM_FOLLOW_60",
        "TEXT_QST_053_RANDOM_FOLLOW_70",
        "TEXT_QST_053_RANDOM_FOLLOW_80",
        "TEXT_QST_053_RANDOM_FOLLOW_90",
    },
    RandomSpeechWait = {
        "TEXT_QST_053_RANDOM_WAIT_00",
        "TEXT_QST_053_RANDOM_WAIT_10",
        "TEXT_QST_053_RANDOM_WAIT_20",
        "TEXT_QST_053_RANDOM_WAIT_30",
        "TEXT_QST_053_RANDOM_WAIT_40",
    },
}

EscortTraderState = EscortTraderState or {
    TraderInitialHealth      = 0.0,
    QuestStage               = 0,
    BanditSpawnCount         = 0,
    BanditKillCount          = 0,
    TraderHitCount           = 0,
    TraderHealthBarID        = -1,
    MissionSucceeded         = false,
    MissionFailed            = false,
    RegionChangeDetected     = false,
    GreetedHero              = false,
    TraderKilled             = false,
    TraderHit                = false,
    TraderFollowing          = false,
    TraderDepartedLost       = false,
    TraderDeparted           = false,
    AddedQuestInfo           = false,
    GoneWrongWay             = false,
    TotallyLost              = false,
    TraderIntroDone          = false,
    DoneExpressions          = false,
    TraderCreated            = false,
    WrongTurnDetected        = false,
    TheBlackGateIsClosed     = false,
    ExpressionDetectedFollow = false,
    ExpressionDetectedWait   = false,
    HiredByTrader            = false,
    TraderAtDestination      = false,
    AddedBonusObject         = false,
    BonusObject              = "OBJECT_MANA_POTION",

    RouteDynamic             = { "LookoutPoint", "GreatwoodEntrance", "GreatwoodLake", "OrchardFarm" },
    CurrentLoadedRegion      = "LookoutPoint",
    PreviousLoadedRegion     = "LookoutPoint",

    TraderComplainTimer         = nil,
    TraderExpressionDetectTimer = nil,
    TraderHitDetectTimer        = nil,
    TraderRandomSpeechTimer     = nil,
    ActiveTrader                = nil,
}

function EscortTraderState.GetQuestName(quest)
    local name = quest:GetActiveQuestName()
    if not name or name == "" then
        return "QR_EscortTrader"
    end
    return name
end

function EscortTraderState.EnsureTimers(quest)
    local S = EscortTraderState
    if not S.TraderComplainTimer then
        S.TraderComplainTimer = quest:RegisterTimer()
        quest:SetTimer(S.TraderComplainTimer, 0)
    end
    if not S.TraderExpressionDetectTimer then
        S.TraderExpressionDetectTimer = quest:RegisterTimer()
        quest:SetTimer(S.TraderExpressionDetectTimer, 0)
    end
    if not S.TraderHitDetectTimer then
        S.TraderHitDetectTimer = quest:RegisterTimer()
        quest:SetTimer(S.TraderHitDetectTimer, 0)
    end
    if not S.TraderRandomSpeechTimer then
        S.TraderRandomSpeechTimer = quest:RegisterTimer()
        quest:SetTimer(S.TraderRandomSpeechTimer, 0)
    end
end

function EscortTraderState.ReleaseTimers(quest)
    local S = EscortTraderState
    if S.TraderComplainTimer then quest:DeregisterTimer(S.TraderComplainTimer); S.TraderComplainTimer = nil end
    if S.TraderExpressionDetectTimer then quest:DeregisterTimer(S.TraderExpressionDetectTimer); S.TraderExpressionDetectTimer = nil end
    if S.TraderHitDetectTimer then quest:DeregisterTimer(S.TraderHitDetectTimer); S.TraderHitDetectTimer = nil end
    if S.TraderRandomSpeechTimer then quest:DeregisterTimer(S.TraderRandomSpeechTimer); S.TraderRandomSpeechTimer = nil end
end

function EscortTraderState.ResetTraderRandomSpeechTime(quest)
    local S = EscortTraderState
    local C = EscortTraderConstants
    S.EnsureTimers(quest)
    local delay = C.TraderRandomSpeechTimerMax - math.random(0, C.TraderRandomSpeechTimerVar - 1)
    quest:SetTimer(S.TraderRandomSpeechTimer, delay)
end

function EscortTraderState.InFinalRegion()
    local route = EscortTraderConstants.RouteStatic
    return EscortTraderState.CurrentLoadedRegion == route[#route]
end

function EscortTraderState.GetTraderRandomSpeechEnabled()
    local S  = EscortTraderState
    local QS = EscortTraderQuestStage
    return (not S.InFinalRegion())
       and (S.QuestStage == QS.QUEST_STAGE_HIRED_FOLLOWING or S.QuestStage == QS.QUEST_STAGE_HIRED_WAITING)
       and (not S.TraderAtDestination)
end

function EscortTraderState.TravellingWrongPath()
    local S = EscortTraderState
    local foundDynamic = nil
    for i, r in ipairs(S.RouteDynamic) do
        if r == S.CurrentLoadedRegion then
            foundDynamic = i
            break
        end
    end

    if foundDynamic then
        for i, r in ipairs(S.RouteDynamic) do
            if r == S.PreviousLoadedRegion then
                table.remove(S.RouteDynamic, i)
                break
            end
        end
        S.WrongTurnDetected = false
        return false
    end

    if S.WrongTurnDetected then
        for _, r in ipairs(EscortTraderConstants.RouteStatic) do
            if r == S.CurrentLoadedRegion then
                S.WrongTurnDetected = false
                return false
            end
        end
    end

    S.WrongTurnDetected = true
    return true
end

function EscortTraderState.GetSuccessType(quest, moi)
    local S = EscortTraderState
    local C = EscortTraderConstants
    local ST = EscortTraderSuccessType
    local health = quest:GetHealth(moi)

    if S.TraderHitCount == 0 and S.TraderInitialHealth == health then
        return ST.ET_SUCCESS_TYPE_PERFECT
    end
    local ratio = (S.TraderInitialHealth > 0.0) and (health / S.TraderInitialHealth) or 0.0
    if S.TraderHitCount <= C.EscortTraderHitCountHigh and ratio >= C.EscortTraderHealthHigh then
        return ST.ET_SUCCESS_TYPE_HIGH
    end
    if S.TraderHitCount <= C.EscortTraderHitCountMedium and ratio >= C.EscortTraderHealthMedium then
        return ST.ET_SUCCESS_TYPE_MEDIUM
    end
    return ST.ET_SUCCESS_TYPE_LOW
end

local function StopFollowerFollow(quest, follower, hasControl)
    local hero = quest:GetHero()
    if hasControl and follower and not follower:IsNull() and hero and not hero:IsNull()
       and follower:IsFollowActionRunning(hero) then
        follower:ReleaseControl()
        while not follower:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not follower:IsAlive() or not quest:NewScriptFrame() then return false end
        end
        follower:StopFollowingThing(hero)
        follower:ReleaseControl()
        hasControl = false
    end
    if not quest:NewScriptFrame() then return hasControl end
    if not quest:NewScriptFrame() then return hasControl end
    return hasControl
end

function EscortTraderState.ExpressionEnableFollow(quest, follower, hasControl)
    local S = EscortTraderState
    hasControl = StopFollowerFollow(quest, follower, hasControl)

    S.ExpressionDetectedFollow = false
    S.ExpressionDetectedWait   = false
    S.TraderFollowing          = true
    S.RegionChangeDetected     = false
    S.QuestStage               = EscortTraderQuestStage.QUEST_STAGE_HIRED_FOLLOWING

    local hero = quest:GetHero()
    quest:MiniMapRemoveMarker(follower)
    quest:SetThingHasInformation(follower, false, false, false)
    if hero and not hero:IsNull() then
        quest:EntityFollowThing(follower, hero, 1.0, true)
        quest:SetEntityAsRegionFollowing(follower, hero, true)
    end
    quest:EntitySetAsDisplayingEmoteIcon(follower, true)
    return hasControl
end

function EscortTraderState.ExpressionEnableWait(quest, follower, hasControl)
    local S = EscortTraderState
    hasControl = StopFollowerFollow(quest, follower, hasControl)

    S.ExpressionDetectedFollow = false
    S.ExpressionDetectedWait   = false
    S.TraderFollowing          = false
    S.QuestStage               = EscortTraderQuestStage.QUEST_STAGE_HIRED_WAITING

    local hero = quest:GetHero()
    quest:SetThingHasInformation(follower, true, false, false)
    quest:EntityStopFollowing(follower)
    quest:EntitySetAsDisplayingEmoteIcon(follower, false)
    if hero and not hero:IsNull() then
        quest:SetEntityAsRegionFollowing(follower, hero, false)
    end
    return hasControl
end

function EscortTraderState.ForceDisableFollow(quest, follower)
    local S = EscortTraderState
    local C = EscortTraderConstants
    S.EnsureTimers(quest)
    S.ExpressionDetectedFollow = false
    quest:SetTimer(S.TraderExpressionDetectTimer, C.EscortTraderExpressionDetectTimer)

    local hero = quest:GetHero()
    quest:MiniMapRemoveMarker(follower)
    quest:EntityStopFollowing(follower)
    quest:EntitySetAsDisplayingEmoteIcon(follower, false)
    if hero and not hero:IsNull() then
        quest:SetEntityAsRegionFollowing(follower, hero, false)
    end
end

function EscortTraderState.ForceEnableWait(quest, follower)
    local S = EscortTraderState
    S.TraderFollowing = false
    S.QuestStage      = EscortTraderQuestStage.QUEST_STAGE_HIRED_WAITING

    local hero = quest:GetHero()
    quest:EntityStopFollowing(follower)
    quest:EntitySetAsDisplayingEmoteIcon(follower, false)
    if hero and not hero:IsNull() then
        quest:SetEntityAsRegionFollowing(follower, hero, false)
    end
end

function Init(quest)
    local S = EscortTraderState
    S.TraderInitialHealth      = 0.0
    S.QuestStage               = 0
    S.BanditSpawnCount         = 0
    S.BanditKillCount          = 0
    S.TraderHitCount           = 0
    S.TraderHealthBarID        = -1
    S.MissionSucceeded         = false
    S.MissionFailed            = false
    S.RegionChangeDetected     = false
    S.GreetedHero              = false
    S.TraderKilled             = false
    S.TraderHit                = false
    S.TraderFollowing          = false
    S.TraderDepartedLost       = false
    S.TraderDeparted           = false
    S.AddedQuestInfo           = false
    S.GoneWrongWay             = false
    S.TotallyLost              = false
    S.TraderIntroDone          = false
    S.DoneExpressions          = false
    S.TraderCreated            = false
    S.WrongTurnDetected        = false
    S.TheBlackGateIsClosed     = false
    S.ExpressionDetectedFollow = false
    S.ExpressionDetectedWait   = false
    S.HiredByTrader            = false
    S.TraderAtDestination      = false
    S.AddedBonusObject         = false
    S.BonusObject              = EscortTraderConstants.EscortTraderRewardObjectPerfect[1]

    S.RouteDynamic         = { "LookoutPoint", "GreatwoodEntrance", "GreatwoodLake", "OrchardFarm" }
    S.CurrentLoadedRegion  = "LookoutPoint"
    S.PreviousLoadedRegion = "LookoutPoint"
    S.ActiveTrader         = nil
end

function OnPersist(quest, context)
    local S = EscortTraderState
    S.QuestStage               = quest:PersistTransferInt(context, "QuestStage", S.QuestStage)
    S.GreetedHero              = quest:PersistTransferBool(context, "GreetedHero", S.GreetedHero)
    S.PreviousLoadedRegion     = quest:PersistTransferString(context, "PreviousLoadedRegion", S.PreviousLoadedRegion)
    S.CurrentLoadedRegion      = quest:PersistTransferString(context, "CurrentLoadedRegion", S.CurrentLoadedRegion)
    S.HiredByTrader            = quest:PersistTransferBool(context, "HiredByTrader", S.HiredByTrader)
    S.TraderDeparted           = quest:PersistTransferBool(context, "TraderDeparted", S.TraderDeparted)
    S.TraderIntroDone          = quest:PersistTransferBool(context, "TraderIntroDone", S.TraderIntroDone)
    S.TraderDepartedLost       = quest:PersistTransferBool(context, "TraderDepartedLost", S.TraderDepartedLost)
    S.DoneExpressions          = quest:PersistTransferBool(context, "DoneExpressions", S.DoneExpressions)
    S.TraderHit                = quest:PersistTransferBool(context, "TraderHit", S.TraderHit)
    S.TraderHitCount           = quest:PersistTransferInt(context, "TraderHitCount", S.TraderHitCount)
    S.TraderCreated            = quest:PersistTransferBool(context, "TraderCreated", S.TraderCreated)
    S.WrongTurnDetected        = quest:PersistTransferBool(context, "WrongTurnDetected", S.WrongTurnDetected)
    S.TraderInitialHealth      = quest:PersistTransferFloat(context, "TraderInitialHealth", S.TraderInitialHealth)
    S.TraderHealthBarID        = quest:PersistTransferInt(context, "TraderHealthBarID", S.TraderHealthBarID)
    S.TheBlackGateIsClosed     = quest:PersistTransferBool(context, "TheBlackGateIsClosed", S.TheBlackGateIsClosed)
    S.ExpressionDetectedFollow = quest:PersistTransferBool(context, "ExpressionDetectedFollow", S.ExpressionDetectedFollow)
    S.ExpressionDetectedWait   = quest:PersistTransferBool(context, "ExpressionDetectedWait", S.ExpressionDetectedWait)
    S.AddedQuestInfo           = quest:PersistTransferBool(context, "AddedQuestInfo", S.AddedQuestInfo)
    S.GoneWrongWay             = quest:PersistTransferBool(context, "GoneWrongWay", S.GoneWrongWay)
    S.TotallyLost              = quest:PersistTransferBool(context, "TotallyLost", S.TotallyLost)
    S.AddedBonusObject         = quest:PersistTransferBool(context, "AddedBonusObject", S.AddedBonusObject)
end

function EndMission(quest)
    local S = EscortTraderState
    local C = EscortTraderConstants
    local activeQuest = S.GetQuestName(quest)

    quest:MiniMapAllowRouteBetweenRegions("GreatwoodEntrance", "OrchardFarm", true)
    quest:RemoveQuestCardFromHero(activeQuest)

    if S.MissionFailed then
        quest:SetQuestAsFailed(activeQuest, false, "", false)
    else
        quest:GiveHeroRenownPoints(C.EscortTraderRenown)
        S.MissionSucceeded = true
        quest:SetQuestAsCompleted(activeQuest, false, false, false)
    end
end

function WatchForFailure(quest)
    local S = EscortTraderState
    if not quest:NewScriptFrame() then return end

    while true do
        local hero = quest:GetHero()
        local heroKilled = hero and not hero:IsNull() and hero:MsgIsKilledBy("")
        if heroKilled or S.MissionFailed or S.MissionSucceeded or S.TraderKilled or S.TraderDepartedLost then
            break
        end
        if not quest:NewScriptFrame() then return end
    end

    if not S.MissionSucceeded then
        S.MissionFailed = true
    end
end

function DoMission(quest)
    local S = EscortTraderState
    if not S.TraderCreated then
        while not quest:IsRegionLoaded("LookoutPoint") do
            if not quest:NewScriptFrame() then return end
        end
        if not quest:NewScriptFrame() then return end
        local spawnMkr = quest:GetThingWithScriptName("M_ET_TraderSpawnPoint")
        if spawnMkr and not spawnMkr:IsNull() then
            quest:CreateCreature("CREATURE_TRADER_01", spawnMkr:GetPos(), "TraderToEscort")
        end
        S.TraderCreated = true
    end

    quest:CreateThread("WatchForFailure")

    while not S.TraderDeparted do
        if not quest:NewScriptFrame() then return end
    end
end

function WatchForRegionLoads(quest)
    local S = EscortTraderState
    while true do
        local newRegion = quest:MsgOnRegionLoaded()
        if newRegion and newRegion ~= "" then
            S.PreviousLoadedRegion = S.CurrentLoadedRegion
            S.CurrentLoadedRegion  = newRegion
            S.RegionChangeDetected = true
        end
        if not quest:NewScriptFrame() then return end
    end
end

function WatchForTermination(quest)
    local S = EscortTraderState
    while not S.MissionFailed and not S.MissionSucceeded do
        if not quest:NewScriptFrame() then return end
    end

    EndMission(quest)
    quest:DisplayQuestInfo(false)

    local trader = S.ActiveTrader or quest:GetThingWithScriptName("TraderToEscort")
    while not S.TraderAtDestination and trader and not trader:IsNull() and trader:IsAlive()
          and not quest:MsgOnRegionLoaded() do
        if not quest:NewScriptFrame() then break end
    end

    S.ReleaseTimers(quest)
    quest:DeactivateQuestLater(S.GetQuestName(quest), 0)
end

function WatchForTraderDead(quest)
    local S = EscortTraderState
    local trader = S.ActiveTrader or quest:GetThingWithScriptName("TraderToEscort")
    if not trader or trader:IsNull() then return end

    while true do
        if trader:MsgIsKilledBy("") then
            if S.TraderHealthBarID >= 0 then
                quest:RemoveQuestInfoElement(S.TraderHealthBarID)
            end
            S.TraderKilled = true
            return
        end
        if not trader:IsAlive() then
            return
        end
        if not quest:NewScriptFrame() then return end
    end
end

function WatchForTraderHit(quest)
    local S = EscortTraderState
    local C = EscortTraderConstants
    S.EnsureTimers(quest)
    local trader = S.ActiveTrader or quest:GetThingWithScriptName("TraderToEscort")
    if not trader or trader:IsNull() then return end

    while trader:IsAlive() do
        if trader:MsgIsHitBy("SCRIPT_NAME_HERO")
           or trader:MsgIsHitByAnyAggressiveSpecialAbilityFrom("SCRIPT_NAME_HERO") then
            if quest:GetHealth(trader) > 0.0001 then
                S.TraderHit = true
            end
        end

        if trader:MsgIsHitBy("") and quest:GetHealth(trader) > 0.0001 then
            local attacker = trader:MsgWhoHitMe()
            local hero     = quest:GetHero()
            if attacker and not attacker:IsNull() and hero and not hero:IsNull()
               and attacker:GetDefName() ~= hero:GetDefName() then
                S.TraderHitCount = S.TraderHitCount + 1
                if quest:GetTimer(S.TraderComplainTimer) == 0 then
                    local cid = quest:AddNewConversation(trader, false, false)
                    quest:AddPersonToConversation(cid, hero)
                    quest:AddLineToConversation(cid, "TEXT_QST_053_COMPLAIN", trader, hero, false)
                    quest:SetTimer(S.TraderComplainTimer, C.EscortTraderAttackComplaintTime)
                end
            end
        end

        if not quest:NewScriptFrame() then return end
    end
end

function WatchForExpressions(quest)
    local S = EscortTraderState
    local trader = S.ActiveTrader or quest:GetThingWithScriptName("TraderToEscort")
    if not trader or trader:IsNull() then return end

    while trader:IsAlive() do
        local expr = trader:MsgExpressionPerformedTo()
        if expr == "EXPRESSION_FOLLOW" then
            S.ResetTraderRandomSpeechTime(quest)
            S.ExpressionDetectedFollow = true
        elseif expr == "EXPRESSION_WAIT" then
            S.ResetTraderRandomSpeechTime(quest)
            S.ExpressionDetectedWait = true
        end
        if not quest:NewScriptFrame() then return end
    end
end

function Main(quest)
    local S = EscortTraderState
    S.EnsureTimers(quest)

    quest:AddEntityBinding("M_BanditTrigger", "EscortTrader/Entities/M_BanditTrigger")
    quest:AddEntityBinding("AttackingBandit", "EscortTrader/Entities/AttackingBandit")
    quest:AddEntityBinding("TraderToEscort",  "EscortTrader/Entities/TraderToEscort")
    quest:FinalizeEntityBindings()

    quest:SetQuestCardObjective(
        S.GetQuestName(quest),
        "TEXT_QUEST_ORCHARD_FARM_ESCORT_OBJECTIVE_01",
        "LookoutPoint",
        "HeroGuildComplexInside"
    )

    quest:CreateThread("WatchForTermination")
    quest:CreateThread("DoMission")
    quest:CreateThread("WatchForRegionLoads")
end
