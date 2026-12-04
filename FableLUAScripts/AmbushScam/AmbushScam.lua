-- V_AmbushScam quest script (ported from NScript::CV_AmbushScamScript)

local APPROACH_PROXIMITY_HIGH = 7.0
local AMBUSH_TRIGGER_PROX     = 4.0
local GOLD_REWARD             = 100
local BONUS_OBJECT            = "OBJECT_RESURRECTION_PHIAL"
local EXPERIENCE_REWARD       = 100
local RENOWN_REWARD           = 100
local MORALITY_EVIL           = -0.03
local MORALITY_GOOD           = 0.03
local RANDOM_SPEECH_TIMER_MAX = 15
local RANDOM_SPEECH_TIMER_VAR = 5

local MORALITY_SUPER_EVIL = 0
local MORALITY_VERY_EVIL  = 1
local MORALITY_EVIL_CAT   = 2

AmbushScamState = AmbushScamState or {
    QuestFinished = false,
    QuestComplete = false,
    QuestActivated = false,
    LeftRegion = false,
    MoralitySwitch = false,
    AllAmbushersDead = false,
    BuddyHelped = false,
    HeroAttackOnBuddy = false,
    HeroAttackOnTricksterAfterAmbush = false,
    HeroAttackOnTricksterBeforeAmbush = false,
    HeroAttackOnTricksterKillingBlow = false,
    HeroAttachOnTricksterWarning = false,
    HeroTalkToTrickster = false,
    BuddyIntroComplete = false,
    TricksterApproachComplete = false,
    TricksterSpeechComplete = false,
    TricksterRetreatComplete = false,
    TricksterQuestComplete = false,
    TricksterDeadOrLeft = false,
    TricksterWhiningComplete = false,
    TricksterComplete = false,
    TricksterKilledBeforeAmbush = false,
    TricksterKilledAfterAmbush = false,
    TricksterKilledAfterBeingSpared = false,
    TricksterResetAllegience = false,
    TricksterWaitHere = false,
    TricksterApproachProximity = 0.0,
    AmbushSpringComplete = false,
    DoTricksterIntro = false,
    DoAmbush = false,
    HitCount = 0,
    BuddyCounter = 1,

    ExpressionDetectedFollow = false,
    ExpressionDetectedWait = false,
    RandomSpeechTimer = -1,
    RandomSpeech = {
        [0] = "TEXT_QST_002_RANDOM_00",
        [1] = "TEXT_QST_002_RANDOM_10",
        [2] = "TEXT_QST_002_RANDOM_20",
        [3] = "TEXT_QST_002_RANDOM_30",
        [4] = "TEXT_QST_002_RANDOM_40",
    },

    WatchExpressionsQueue = {},
    WatchHeroAttackQueue = {},
    WatchTricksterCompleteQueue = {},
    WatchTricksterKilledQueue = {},
}

local function EnsureTimer(quest)
    if AmbushScamState.RandomSpeechTimer == -1 then
        AmbushScamState.RandomSpeechTimer = quest:RegisterTimer()
    end
end

function AmbushScamState.GetTrickster(quest)
    local tricksters = quest:GetAllThingsWithScriptName("AS_Trickster")
    for _, t in ipairs(tricksters) do
        if t and not t:IsNull() and t:IsAlive() then
            local data = t:GetDataString()
            if (AmbushScamState.MoralitySwitch and data == "Good")
               or (not AmbushScamState.MoralitySwitch and data == "Evil") then
                return t
            end
        end
    end
    return nil
end

function AmbushScamState.GetRandomSpeechEnabled()
    return AmbushScamState.DoAmbush
       and not AmbushScamState.HeroAttackOnTricksterAfterAmbush
       and not AmbushScamState.HeroTalkToTrickster
end

function AmbushScamState.ResetRandomSpeechTime(quest)
    EnsureTimer(quest)
    local dur = RANDOM_SPEECH_TIMER_MAX - math.random(0, RANDOM_SPEECH_TIMER_VAR - 1)
    quest:SetTimer(AmbushScamState.RandomSpeechTimer, dur)
end

local function AssignMoralityEtcForGoodEnding(quest)
    quest:GiveHeroMorality(MORALITY_GOOD)
    quest:GiveHeroRenownPoints(RENOWN_REWARD)
    quest:GiveHeroExperience(EXPERIENCE_REWARD)
end

local function AssignMoralityEtcForEvilEnding(quest)
    quest:GiveHeroMorality(MORALITY_EVIL)
    quest:GiveHeroRenownPoints(RENOWN_REWARD)
    quest:GiveHeroExperience(EXPERIENCE_REWARD)
end

function Init(quest)
    EnsureTimer(quest)
    AmbushScamState.QuestFinished = false
    AmbushScamState.QuestComplete = false
    AmbushScamState.QuestActivated = false
    AmbushScamState.LeftRegion = false
    AmbushScamState.MoralitySwitch = false
    AmbushScamState.AllAmbushersDead = false
    AmbushScamState.BuddyHelped = false
    AmbushScamState.HeroAttackOnBuddy = false
    AmbushScamState.HeroAttackOnTricksterAfterAmbush = false
    AmbushScamState.HeroAttackOnTricksterBeforeAmbush = false
    AmbushScamState.HeroAttackOnTricksterKillingBlow = false
    AmbushScamState.HeroAttachOnTricksterWarning = false
    AmbushScamState.HeroTalkToTrickster = false
    AmbushScamState.BuddyIntroComplete = false
    AmbushScamState.TricksterApproachComplete = false
    AmbushScamState.TricksterSpeechComplete = false
    AmbushScamState.TricksterRetreatComplete = false
    AmbushScamState.TricksterQuestComplete = false
    AmbushScamState.TricksterDeadOrLeft = false
    AmbushScamState.TricksterWhiningComplete = false
    AmbushScamState.TricksterComplete = false
    AmbushScamState.TricksterKilledBeforeAmbush = false
    AmbushScamState.TricksterKilledAfterAmbush = false
    AmbushScamState.TricksterKilledAfterBeingSpared = false
    AmbushScamState.TricksterResetAllegience = false
    AmbushScamState.TricksterWaitHere = false
    AmbushScamState.TricksterApproachProximity = 0.0
    AmbushScamState.AmbushSpringComplete = false
    AmbushScamState.DoTricksterIntro = false
    AmbushScamState.DoAmbush = false
    AmbushScamState.HitCount = 0
    AmbushScamState.BuddyCounter = 1
    AmbushScamState.ExpressionDetectedFollow = false
    AmbushScamState.ExpressionDetectedWait = false
    AmbushScamState.WatchExpressionsQueue = {}
    AmbushScamState.WatchHeroAttackQueue = {}
    AmbushScamState.WatchTricksterCompleteQueue = {}
    AmbushScamState.WatchTricksterKilledQueue = {}
end

function OnPersist(quest, context)
    local S = AmbushScamState
    S.QuestFinished                     = quest:PersistTransferBool(context, "QuestFinished", S.QuestFinished)
    S.QuestComplete                     = quest:PersistTransferBool(context, "QuestComplete", S.QuestComplete)
    S.QuestActivated                    = quest:PersistTransferBool(context, "QuestActivated", S.QuestActivated)
    S.LeftRegion                        = quest:PersistTransferBool(context, "LeftRegion", S.LeftRegion)
    S.MoralitySwitch                    = quest:PersistTransferBool(context, "MoralitySwitch", S.MoralitySwitch)
    S.AllAmbushersDead                  = quest:PersistTransferBool(context, "AllAmbushersDead", S.AllAmbushersDead)
    S.BuddyHelped                       = quest:PersistTransferBool(context, "BuddyHelped", S.BuddyHelped)
    S.HeroAttackOnBuddy                 = quest:PersistTransferBool(context, "HeroAttackOnBuddy", S.HeroAttackOnBuddy)
    S.HeroAttackOnTricksterAfterAmbush  = quest:PersistTransferBool(context, "HeroAttackOnTricksterAfterAmbush", S.HeroAttackOnTricksterAfterAmbush)
    S.HeroAttackOnTricksterBeforeAmbush = quest:PersistTransferBool(context, "HeroAttackOnTricksterBeforeAmbush", S.HeroAttackOnTricksterBeforeAmbush)
    S.HeroAttackOnTricksterKillingBlow  = quest:PersistTransferBool(context, "HeroAttackOnTricksterKillingBlow", S.HeroAttackOnTricksterKillingBlow)
    S.HeroAttachOnTricksterWarning      = quest:PersistTransferBool(context, "HeroAttachOnTricksterWarning", S.HeroAttachOnTricksterWarning)
    S.HeroTalkToTrickster               = quest:PersistTransferBool(context, "HeroTalkToTrickster", S.HeroTalkToTrickster)
    S.BuddyIntroComplete                = quest:PersistTransferBool(context, "BuddyIntroComplete", S.BuddyIntroComplete)
    S.TricksterApproachComplete         = quest:PersistTransferBool(context, "TricksterApproachComplete", S.TricksterApproachComplete)
    S.TricksterSpeechComplete           = quest:PersistTransferBool(context, "TricksterSpeechComplete", S.TricksterSpeechComplete)
    S.TricksterRetreatComplete          = quest:PersistTransferBool(context, "TricksterRetreatComplete", S.TricksterRetreatComplete)
    S.TricksterQuestComplete            = quest:PersistTransferBool(context, "TricksterQuestComplete", S.TricksterQuestComplete)
    S.TricksterDeadOrLeft               = quest:PersistTransferBool(context, "TricksterDeadOrLeft", S.TricksterDeadOrLeft)
    S.TricksterWhiningComplete          = quest:PersistTransferBool(context, "TricksterWhiningComplete", S.TricksterWhiningComplete)
    S.TricksterComplete                 = quest:PersistTransferBool(context, "TricksterComplete", S.TricksterComplete)
    S.TricksterKilledBeforeAmbush       = quest:PersistTransferBool(context, "TricksterKilledBeforeAmbush", S.TricksterKilledBeforeAmbush)
    S.TricksterKilledAfterAmbush        = quest:PersistTransferBool(context, "TricksterKilledAfterAmbush", S.TricksterKilledAfterAmbush)
    S.TricksterKilledAfterBeingSpared   = quest:PersistTransferBool(context, "TricksterKilledAfterBeingSpared", S.TricksterKilledAfterBeingSpared)
    S.TricksterResetAllegience          = quest:PersistTransferBool(context, "TricksterResetAllegience", S.TricksterResetAllegience)
    S.TricksterWaitHere                 = quest:PersistTransferBool(context, "TricksterWaitHere", S.TricksterWaitHere)
    S.TricksterApproachProximity        = quest:PersistTransferFloat(context, "TricksterApproachProximity", S.TricksterApproachProximity)
    S.AmbushSpringComplete              = quest:PersistTransferBool(context, "AmbushSpringComplete", S.AmbushSpringComplete)
    S.DoTricksterIntro                  = quest:PersistTransferBool(context, "DoTricksterIntro", S.DoTricksterIntro)
    S.DoAmbush                          = quest:PersistTransferBool(context, "DoAmbush", S.DoAmbush)
    S.HitCount                          = quest:PersistTransferInt(context, "HitCount", S.HitCount)
    S.BuddyCounter                      = quest:PersistTransferInt(context, "BuddyCounter", S.BuddyCounter)
end

function WatchForQuestFinished(quest)
    local S = AmbushScamState
    while not (S.AllAmbushersDead and S.TricksterDeadOrLeft)
          and not S.TricksterKilledBeforeAmbush
          and not S.TricksterKilledAfterAmbush
          and not S.TricksterComplete do
        if not quest:NewScriptFrame() then return end
    end
    S.QuestFinished = true
end

function WatchForRegionTransition(quest)
    while true do
        local loaded = quest:MsgOnRegionLoaded()
        if type(loaded) == "string" and loaded ~= "" then
            if loaded ~= "Witchwood2" then
                AmbushScamState.LeftRegion = true
            end
            return
        end
        if not quest:NewScriptFrame() then return end
    end
end

function WatchForAllAmbushersDead(quest)
    local ambushers = quest:GetAllThingsWithScriptName("AS_Ambusher")
    while true do
        local allDead = true
        for _, a in ipairs(ambushers) do
            if a and not a:IsNull() and a:IsAlive() then
                allDead = false
                break
            end
        end
        if allDead then
            AmbushScamState.AllAmbushersDead = true
            return
        end
        if not quest:NewScriptFrame() then return end
    end
end

function WatchForHeroAttack(quest)
    local moi = table.remove(AmbushScamState.WatchHeroAttackQueue, 1)
    if not moi or moi:IsNull() then return end

    while quest:NewScriptFrame() do
        if moi:IsNull() then return end
        local hit = moi:MsgIsHitBy("SCRIPT_NAME_HERO")
                 or moi:MsgIsHitByAnyAggressiveSpecialAbilityFrom("SCRIPT_NAME_HERO")
        if hit then
            if quest:GetHealth(moi) <= 0.0001 then
                if AmbushScamState.HitCount == 0 then
                    AmbushScamState.HeroAttackOnTricksterKillingBlow = true
                end
            else
                AmbushScamState.HitCount = AmbushScamState.HitCount + 1
                local name = moi:GetName()
                if name == "AS_Trickster" then
                    if AmbushScamState.DoAmbush then
                        if AmbushScamState.HitCount > 2 then
                            AmbushScamState.HeroAttackOnTricksterAfterAmbush = true
                            return
                        end
                        AmbushScamState.HeroAttachOnTricksterWarning = true
                    else
                        AmbushScamState.HeroAttackOnTricksterBeforeAmbush = true
                    end
                elseif name == "AS_Buddy" then
                    AmbushScamState.HeroAttackOnBuddy = true
                end
            end
        end
    end
end

function WatchForTricksterKilledAfterBeingSpared(quest)
    local moi = table.remove(AmbushScamState.WatchTricksterKilledQueue, 1)
    if not moi or moi:IsNull() then return end

    while true do
        if not moi:IsNull() and moi:MsgIsKilledBy("SCRIPT_NAME_HERO") then
            AmbushScamState.TricksterKilledAfterBeingSpared = true
            return
        end
        if not quest:NewScriptFrame() then return end
    end
end

function WatchForExpressions(quest)
    local moi = table.remove(AmbushScamState.WatchExpressionsQueue, 1)
    if not moi or moi:IsNull() then return end

    while quest:NewScriptFrame() do
        if not moi:IsNull() then
            local expr = moi:MsgExpressionPerformedTo()
            if expr == "EXPRESSION_FOLLOW" then
                AmbushScamState.ExpressionDetectedFollow = true
                AmbushScamState.BuddyHelped = true
            elseif expr == "EXPRESSION_WAIT" then
                AmbushScamState.ExpressionDetectedWait = true
            end
        end
    end
end

function WatchForTricksterComplete(quest)
    local moi = table.remove(AmbushScamState.WatchTricksterCompleteQueue, 1)
    if not moi or moi:IsNull() then return end

    while not AmbushScamState.TricksterComplete do
        if not quest:NewScriptFrame() then return end
    end
    if not moi:IsNull() and moi:IsAlive() then
        quest:ClearThingHasInformation(moi)
    end
end

local function TricksterApproach(quest)
    local trickster = AmbushScamState.GetTrickster(quest)
    while trickster and not trickster:IsNull() and trickster:IsAlive()
          and quest:GetHealth(trickster) > 0.0001 do
        local hero = quest:GetHero()
        if quest:IsDistanceBetweenThingsUnder(trickster, hero, AmbushScamState.TricksterApproachProximity) then
            AmbushScamState.DoTricksterIntro = true
            return
        end
        if not quest:NewScriptFrame() then return end
    end
    AmbushScamState.TricksterKilledBeforeAmbush = true
end

local function SpringAmbush(quest)
    local springMkr = quest:GetThingWithScriptName("M_AS_TricksterRunAway")
    local trickster = AmbushScamState.GetTrickster(quest)

    while trickster and not trickster:IsNull() and trickster:IsAlive()
          and quest:GetHealth(trickster) > 0.0001 do
        local hero = quest:GetHero()
        if springMkr and not springMkr:IsNull()
           and quest:IsDistanceBetweenThingsUnder(springMkr, hero, AMBUSH_TRIGGER_PROX) then
            AmbushScamState.DoAmbush = true
            AmbushScamState.HitCount = 0

            local spawnMkr1 = quest:GetThingWithScriptName("M_AS_AmbusherSpawnPoint1")
            local spawnMkr2 = quest:GetThingWithScriptName("M_AS_AmbusherSpawnPoint2")
            local pos1 = (spawnMkr1 and not spawnMkr1:IsNull()) and spawnMkr1:GetPos() or { x = 0, y = 0, z = 0 }
            local pos2 = (spawnMkr2 and not spawnMkr2:IsNull()) and spawnMkr2:GetPos() or { x = 0, y = 0, z = 0 }

            local ambusher1, ambusher2
            local convoKey
            if AmbushScamState.MoralitySwitch then
                ambusher1 = quest:CreateCreatureNearby("CREATURE_BANDIT_GRUNT_LEVEL3_A", pos1, 1.0, "AS_Ambusher")
                ambusher2 = quest:CreateCreatureNearby("CREATURE_BANDIT_GRUNT_LEVEL3_B", pos1, 1.0, "AS_Ambusher")
                quest:CreateCreatureNearby("CREATURE_BANDIT_LEADER_LEVEL3",  pos1, 1.0, "AS_Ambusher")
                quest:CreateCreatureNearby("CREATURE_BANDIT_LEADER_LEVEL3",  pos2, 1.0, "AS_Ambusher")
                quest:CreateCreatureNearby("CREATURE_BANDIT_GRUNT_LEVEL3_C", pos2, 1.0, "AS_Ambusher")
                quest:CreateCreatureNearby("CREATURE_BANDIT_GRUNT_LEVEL3_D", pos2, 1.0, "AS_Ambusher")
                convoKey = "TEXT_QST_002_AMBUSH_GOOD"
            else
                ambusher2 = quest:CreateCreatureNearby("CREATURE_BS_GUARD_RED", pos1, 1.0, "AS_Ambusher")
                ambusher1 = quest:CreateCreatureNearby("CREATURE_BS_GUARD",     pos1, 1.0, "AS_Ambusher")
                quest:CreateCreatureNearby("CREATURE_BS_GUARD",     pos1, 1.0, "AS_Ambusher")
                quest:CreateCreatureNearby("CREATURE_BS_GUARD_RED", pos2, 1.0, "AS_Ambusher")
                quest:CreateCreatureNearby("CREATURE_BS_GUARD",     pos2, 1.0, "AS_Ambusher")
                quest:CreateCreatureNearby("CREATURE_BS_GUARD",     pos2, 1.0, "AS_Ambusher")
                convoKey = "TEXT_QST_002_AMBUSH_EVIL"
            end

            local speaker  = AmbushScamState.MoralitySwitch and ambusher1 or ambusher2
            local listener = AmbushScamState.MoralitySwitch and ambusher2 or ambusher1
            if speaker and not speaker:IsNull() then
                local cid = quest:AddNewConversation(speaker, false, false)
                if listener and not listener:IsNull() then
                    quest:AddPersonToConversation(cid, listener)
                end
                quest:AddLineToConversation(cid, convoKey, speaker, listener, false)
            end

            quest:CreateThread("WatchForAllAmbushersDead")

            while true do
                if AmbushScamState.AllAmbushersDead then
                    return
                end
                if not trickster or trickster:IsNull() or not trickster:IsAlive()
                   or quest:GetHealth(trickster) <= 0.0001 then
                    AmbushScamState.TricksterKilledAfterAmbush = true
                    return
                end
                if not quest:NewScriptFrame() then return end
            end
        end

        if not quest:NewScriptFrame() then return end
    end

    AmbushScamState.TricksterKilledBeforeAmbush = true
end

function Main(quest)
    EnsureTimer(quest)

    quest:AddEntityBinding("AS_Ambusher",  "AmbushScam/Entities/AS_Ambusher")
    quest:AddEntityBinding("AS_Trickster", "AmbushScam/Entities/AS_Trickster")
    quest:AddEntityBinding("AS_Buddy",     "AmbushScam/Entities/AS_Buddy")
    quest:FinalizeEntityBindings()

    quest:SetCreatureGeneratorsEnabled("Witchwood2", false)

    while true do
        local loaded = quest:MsgOnRegionLoaded()
        if type(loaded) == "string" and loaded ~= "" then
            local canStart = false
            if AmbushScamState.QuestActivated and loaded == "Witchwood2" then
                canStart = true
            elseif loaded == "Witchwood2" then
                local hero = quest:GetHero()
                local entrance = quest:GetNearestWithDefName(hero, "REGION_ENTRANCE_POINT")
                if entrance and not entrance:IsNull() and entrance:GetDataString() == "FromWitchwood1" then
                    canStart = true
                end
            end

            if canStart then
                if not AmbushScamState.QuestActivated then
                    local morality = quest:GetHeroMoralityCategory()
                    if morality ~= MORALITY_EVIL_CAT and morality ~= MORALITY_VERY_EVIL and morality ~= MORALITY_SUPER_EVIL then
                        quest:ActivateQuest("V_AmbushScamGood")
                        AmbushScamState.MoralitySwitch = true
                    else
                        quest:ActivateQuest("V_AmbushScamEvil")
                        AmbushScamState.MoralitySwitch = false
                    end
                    AmbushScamState.QuestActivated = true
                end

                AmbushScamState.TricksterApproachProximity = APPROACH_PROXIMITY_HIGH
                quest:CreateThread("WatchForQuestFinished")
                quest:CreateThread("WatchForRegionTransition")

                while not (AmbushScamState.TricksterApproachComplete and AmbushScamState.AmbushSpringComplete)
                      and not AmbushScamState.QuestFinished do
                    if not AmbushScamState.TricksterApproachComplete then
                        TricksterApproach(quest)
                        AmbushScamState.TricksterApproachComplete = true
                    end
                    if not AmbushScamState.AmbushSpringComplete then
                        SpringAmbush(quest)
                        AmbushScamState.AmbushSpringComplete = true
                    end
                    if not quest:NewScriptFrame() then return end
                end

                while not AmbushScamState.QuestFinished
                      and (not AmbushScamState.LeftRegion or AmbushScamState.TricksterApproachComplete) do
                    if not quest:NewScriptFrame() then return end
                end

                if AmbushScamState.AmbushSpringComplete then
                    if AmbushScamState.HeroAttackOnTricksterAfterAmbush
                       or AmbushScamState.HeroAttackOnTricksterKillingBlow
                       or AmbushScamState.TricksterKilledAfterBeingSpared then
                        AssignMoralityEtcForEvilEnding(quest)
                    elseif AmbushScamState.HeroTalkToTrickster then
                        AssignMoralityEtcForGoodEnding(quest)
                    end
                end

                while not AmbushScamState.LeftRegion do
                    local nextLoaded = quest:MsgOnRegionLoaded()
                    if type(nextLoaded) == "string" and nextLoaded ~= "" then
                        break
                    end
                    if not quest:NewScriptFrame() then return end
                end

                quest:SetCreatureGeneratorsEnabled("Witchwood2", true)
                if AmbushScamState.MoralitySwitch then
                    quest:DeactivateQuestLater("V_AmbushScamGood", 0)
                else
                    quest:DeactivateQuestLater("V_AmbushScamEvil", 0)
                end
                quest:DeactivateQuestLater(quest:GetActiveQuestName(), 0)
                return
            end
        end
        if not quest:NewScriptFrame() then return end
    end
end
