-- AmbushTraders quest script (ported from NScript::CQ_AmbushTradersScript)

local GROUP_SELECT_RANDOM_NO_REPEAT = 2
local SCRIPT_AI_PRIORITY_HIGHEST    = 5

AmbushTradersConstants = {
    NakedBoastCost        = 400,
    NakedBoastReward      = 1000,
    NoDamageBoastCost     = 400,
    NoDamageBoastReward   = 1600,
    NoWeaponsBoastCost    = 400,
    NoWeaponsBoastReward  = 1100,
    KillGuardsCost        = 500,
    KillGuardsReward      = 1000,
    KillTradersCost       = 500,
    KillTradersReward     = 1200,
    KillNoneCost          = 500,
    KillNoneReward        = 1400,
    UnassistedCost        = 400,
    UnassistedReward      = 800,

    BanditHireCost        = -100,
    Phase1GuardWanderDist = 5.0,
    ContactWanderDist     = 10.0,
    ConvoyTriggerProx     = 3.0,
    SentryWanderDist      = 5.0,
    SpySentryProx         = 5.0,
    SpyHeroProx           = 5.0,
    QuestSuccessReward    = 500,
    QuestSuccessBonus     = "OBJECT_SHARPENING_AUGMENTATION",
    BanditWanderMax       = 10.0,
    Renown                = 100,
    Phase2GuardWanderDist = 5.0,
    SpeechBanditProx      = 3.0,
    SpeechSpyProx         = 2.0,
    BanditSpeechTimerLong = 10,
    BanditSpeechTimerShort = 1,
    SpySpeechTimerLong    = 6,
    SpySpeechTimerShort   = 1,
    SpySpeechTimerProx    = 3,
    SpySpeechTimerSentry  = 3,
    InvalidRegionTimerMax = 30,
    InvalidRegionTimerVar = 20,

    BanditSpeechNormalThere = {
        "TEXT_QST_003_BANDIT_SPEECH_NORMAL_01",
        "TEXT_QST_003_BANDIT_SPEECH_NORMAL_02",
        "TEXT_QST_003_BANDIT_SPEECH_NORMAL_03",
        "TEXT_QST_003_BANDIT_SPEECH_NORMAL_04",
        "TEXT_QST_003_BANDIT_SPEECH_NORMAL_05",
    },
    BanditSpeechRandomThere = {
        "TEXT_QST_003_BANDIT_SPEECH_RANDOM_01",
        "TEXT_QST_003_BANDIT_SPEECH_RANDOM_02",
        "TEXT_QST_003_BANDIT_SPEECH_RANDOM_03",
        "TEXT_QST_003_BANDIT_SPEECH_RANDOM_04",
        "TEXT_QST_003_BANDIT_SPEECH_RANDOM_05",
    },
    BanditSpeechNormalBack = {
        "TEXT_QST_003_BANDIT_SPEECH_NORMAL_BACK_01",
        "TEXT_QST_003_BANDIT_SPEECH_NORMAL_BACK_02",
        "TEXT_QST_003_BANDIT_SPEECH_NORMAL_BACK_03",
        "TEXT_QST_003_BANDIT_SPEECH_NORMAL_BACK_04",
        "TEXT_QST_003_BANDIT_SPEECH_NORMAL_BACK_05",
    },
    BanditSpeechRandomBack = {
        "TEXT_QST_003_BANDIT_SPEECH_RANDOM_BACK_01",
        "TEXT_QST_003_BANDIT_SPEECH_RANDOM_BACK_02",
        "TEXT_QST_003_BANDIT_SPEECH_RANDOM_BACK_03",
        "TEXT_QST_003_BANDIT_SPEECH_RANDOM_BACK_04",
        "TEXT_QST_003_BANDIT_SPEECH_RANDOM_BACK_05",
    },
    SpySpeechNormal = {
        "TEXT_QST_003_SPY_SPEECH_NORMAL_01",
        "TEXT_QST_003_SPY_SPEECH_NORMAL_02",
        "TEXT_QST_003_SPY_SPEECH_NORMAL_03",
        "TEXT_QST_003_SPY_SPEECH_NORMAL_04",
        "TEXT_QST_003_SPY_SPEECH_NORMAL_05",
    },
    SpySpeechRandom = {
        "TEXT_QST_003_SPY_SPEECH_RANDOM_01",
        "TEXT_QST_003_SPY_SPEECH_RANDOM_02",
        "TEXT_QST_003_SPY_SPEECH_RANDOM_03",
        "TEXT_QST_003_SPY_SPEECH_RANDOM_04",
        "TEXT_QST_003_SPY_SPEECH_RANDOM_05",
    },
    SpySpeechProximityNormal = {
        "TEXT_QST_003_SPY_SPEECH_PROXIMITY_NORMAL_01",
        "TEXT_QST_003_SPY_SPEECH_PROXIMITY_NORMAL_02",
        "TEXT_QST_003_SPY_SPEECH_PROXIMITY_NORMAL_03",
        "TEXT_QST_003_SPY_SPEECH_PROXIMITY_NORMAL_04",
        "TEXT_QST_003_SPY_SPEECH_PROXIMITY_NORMAL_05",
    },
    SpySpeechProximityRandom = {
        "TEXT_QST_003_SPY_SPEECH_PROXIMITY_RANDOM_01",
        "TEXT_QST_003_SPY_SPEECH_PROXIMITY_RANDOM_02",
        "TEXT_QST_003_SPY_SPEECH_PROXIMITY_RANDOM_03",
        "TEXT_QST_003_SPY_SPEECH_PROXIMITY_RANDOM_04",
        "TEXT_QST_003_SPY_SPEECH_PROXIMITY_RANDOM_05",
    },
}

AmbushTradersState = AmbushTradersState or {
    QuestFailed                     = false,
    QuestFinished                   = false,
    QuestSucceeded                  = false,
    QuestOver                       = false,
    RegionInvalid                   = false,
    BanditIntroDone                 = false,
    TraderEscaped                   = false,
    NoEnemiesLeft                   = false,
    PhaseComplete                   = false,
    ConvoyTrigger2                  = false,
    AllBanditsDead                  = false,
    AllTradersDead                  = false,
    AllGuardsDead                   = false,
    ContactDead                     = false,
    ContactAttackedByHero           = false,
    HeroDead                        = false,
    SpyDead                         = false,
    SentryAttackedByHero            = false,
    SpySeenBySentry                 = false,
    SpyFollowing                    = false,
    SpyFollowingHero                = false,
    SpyHeroProximity                = false,
    SpyWanderReset                  = true,
    SpyContactMade                  = false,
    SpyEscaped                      = false,
    SpyExited                       = false,
    SpyReachedNoEntryMarker         = false,
    AnyTraderEscaped                = false,
    RegionClear                     = false,
    QuestSuccessSpeechComplete      = false,
    ActivatedPhase3                 = false,
    BanditContactIntroComplete      = false,
    BanditContactKilledBeforeQuestEnd = false,
    EnableSpeechSpy                 = false,
    EnableSpeechBandit              = false,
    BanditAttackedByHero            = false,
    BanditSwitchAllegienceComplete  = false,

    TraderAliveCount                = 5,
    GuardAliveCount                 = 31,
    SpeechBanditCount               = 0,
    SpeechSpyCount                  = 0,
    SpeechSpyProximityCount         = 0,
    SpeechSpySentryCount            = 0,
    SpyHealthBarID                  = 0,
    ContactSeed                     = 0,
    HiredBanditCount                = 0,
    BanditAttackByHeroCount         = 0,
    lastRandomSpySpeechIdx          = 0,

    SpeechBanditTick                = 0,
    SpeechSpyTick                   = 0,
    SpeechBanditTimer               = nil,
    SpeechSpyTimer                  = nil,

    CSFlagMap                       = { ConvoyTrigger1 = false },
    AllBandits                      = {},
    BanditsVector                   = {},
    ConvoyMembersVector             = {},
    SentriesVector                  = {},
    TeleportInfo                    = {},
}

function AmbushTradersState.GetQuestName(quest)
    local name = quest:GetActiveQuestName()
    if not name or name == "" then
        return "Q_AmbushTraders"
    end
    return name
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

local function Acquire(quest, thing)
    if not thing or thing:IsNull() then return false end
    while not thing:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() then return false end
    end
    return true
end

local function PlayConvLine(quest, speaker, tag)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return end
    local cid = quest:AddNewConversation(speaker, false, false)
    quest:AddPersonToConversation(cid, hero)
    quest:AddLineToConversation(cid, tag, speaker, hero, false)
end

function AmbushTradersState.SetBanditAllegiences(quest, moi)
    local S = AmbushTradersState
    S.ConvoyMembersVector = quest:GetAllThingsWithScriptName("AT_ConvoyMember") or {}
    for _, c in ipairs(S.ConvoyMembersVector) do
        if c and not c:IsNull() and c:IsAlive() then
            quest:EntitySetThingAsEnemyOfThing(moi, c)
            quest:EntitySetThingAsEnemyOfThing(c, moi)
        end
    end
end

function AmbushTradersState.RefreshSpyAllegiences(quest)
    local S = AmbushTradersState
    local spy  = quest:GetThingWithScriptName("AT_ConvoySpy")
    local hero = quest:GetHero()

    S.BanditsVector       = quest:GetAllThingsWithScriptName("AT_BanditAlly") or {}
    S.ConvoyMembersVector = quest:GetAllThingsWithScriptName("AT_ConvoyMember") or {}
    S.SentriesVector      = quest:GetAllThingsWithScriptName("AT_Sentry") or {}

    if spy and not spy:IsNull() and spy:IsAlive() then
        for _, b in ipairs(S.BanditsVector) do
            if b and not b:IsNull() and b:IsAlive() then
                quest:EntitySetThingAsAllyOfThing(spy, b)
                quest:EntitySetThingAsAllyOfThing(b, spy)
            end
        end

        if S.SpyContactMade then
            for _, c in ipairs(S.ConvoyMembersVector) do
                if c and not c:IsNull() and c:IsAlive() then
                    quest:MiniMapRemoveMarker(c)
                    quest:EntityUnsetThingAsAllyOfThing(spy, c)
                    quest:EntityUnsetThingAsAllyOfThing(c, spy)
                    quest:EntitySetThingAsEnemyOfThing(spy, c)
                    quest:EntitySetThingAsEnemyOfThing(c, spy)
                    if hero and not hero:IsNull() then
                        quest:EntitySetThingAsEnemyOfThing(hero, c)
                        quest:EntitySetThingAsEnemyOfThing(c, hero)
                    end
                end
            end
            for _, s in ipairs(S.SentriesVector) do
                if s and not s:IsNull() and s:IsAlive() then
                    quest:EntityUnsetThingAsAllyOfThing(spy, s)
                    quest:EntityUnsetThingAsAllyOfThing(s, spy)
                    quest:EntitySetThingAsEnemyOfThing(spy, s)
                    quest:EntitySetThingAsEnemyOfThing(s, spy)
                end
            end
        else
            for _, c in ipairs(S.ConvoyMembersVector) do
                if c and not c:IsNull() and c:IsAlive() then
                    quest:EntitySetThingAsAllyOfThing(spy, c)
                    quest:EntitySetThingAsAllyOfThing(c, spy)
                end
            end
        end
    end
end

function AmbushTradersState.ProcessInitialSpyExtraction(quest, spy, hasControl)
    local S = AmbushTradersState
    S.SpyContactMade   = true
    S.SpeechBanditCount = 0

    quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_AMBUSH_TRADERS_OBJECTIVE_04", "BowerstonePosh", "BowerstoneSlums")

    local hero = quest:GetHero()
    if hasControl and spy and not spy:IsNull() and spy:IsFollowingThing() then
        spy:ReleaseControl()
        while not spy:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not spy:IsAlive() or not quest:NewScriptFrame() then return false end
        end
        if hero and not hero:IsNull() then
            spy:StopFollowingThing(hero)
        end
        spy:ReleaseControl()
        hasControl = false
    end

    quest:EntitySetAsAllowedToFollowHero(spy, true)
    if hero and not hero:IsNull() then
        quest:SetEntityAsRegionFollowing(hero, spy, true)
        quest:EntityFollowThing(spy, hero, 1.0, true)
    end
    quest:EntitySetAsDisplayingEmoteIcon(spy, true)
    S.RefreshSpyAllegiences(quest)

    S.SpyHealthBarID = quest:AddQuestInfoBarHealth(spy, { R = 120, G = 0, B = 240, A = 255 }, "HUD_QUEST_ICON_TRADER", 1.0)
    quest:DisplayQuestInfo(true)
    quest:CreateThread("WatchForArcherSpawnConditions")
    return hasControl
end

function AmbushTradersState.AddBanditHealthBar(quest, bandit)
    local S = AmbushTradersState
    local iconName = "HUD_QUEST_ICON_BANDIT"
    if S.HiredBanditCount <= 0 then
        quest:DisplayQuestInfo(true)
    else
        local n = S.HiredBanditCount + 1
        if n > 6 then
            n = math.random(0, 4) + 2
        end
        iconName = iconName .. "_0" .. tostring(n)
    end
    local id = quest:AddQuestInfoBarHealth(bandit, { R = 0, G = 255, B = 0, A = 255 }, iconName, 1.0)
    S.HiredBanditCount = S.HiredBanditCount + 1
    return id
end

local function SpeakWait(quest, me, key)
    local hero = quest:GetHero()
    if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
        me:Speak(hero, key, GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame() then return false end
        end
    end
    return true
end

function AmbushTradersState.AskBanditHireQuestion(quest, bandit)
    local C = AmbushTradersConstants
    if bandit and not bandit:IsNull() and bandit:IsAlive() then
        local ans = quest:GiveHeroYesNoQuestion(
            "TEXT_QST_003_QUEST_ON_QUESTION",
            "TEXT_OBJECT_HERO_ANSWER_YES",
            "TEXT_OBJECT_HERO_ANSWER_NO",
            ""
        )
        if ans == 1 then
            local cost = -C.BanditHireCost
            if quest:GetHeroGold() >= cost then
                quest:GiveHeroGold(-cost)
                quest:EntityGiveGold(bandit, cost)
                return true
            else
                SpeakWait(quest, bandit, "TEXT_QST_003_BANDIT_CASH_POOR")
                return false
            end
        end
    end
    SpeakWait(quest, bandit, "TEXT_QST_003_BANDIT_NO_HIRE")
    return false
end

function AmbushTradersState.BanditHireSetup(quest, bandit)
    SpeakWait(quest, bandit, "TEXT_QST_003_BANDIT_HIRE_CONFIRM")
    local count = tonumber(quest:GetMasterGameState("AmbushTradersBanditHireCount")) or 0
    quest:SetMasterGameState("AmbushTradersBanditHireCount", count + 1)
    return AmbushTradersState.AddBanditHealthBar(quest, bandit)
end

function AmbushTradersState.CheckForValidRegion(quest)
    return quest:IsRegionLoaded("BowerstoneJail")
        or quest:IsRegionLoaded("DesertedFarm")
        or quest:IsRegionLoaded("GibbetWoods")
end

function AmbushTradersState.EntityCountDecrease(quest, defName)
    local S = AmbushTradersState
    if defName == "CREATURE_TRADER_01" then
        S.TraderAliveCount = S.TraderAliveCount - 1
    elseif defName == "CREATURE_BS_GUARD"
        or defName == "CREATURE_BS_GUARD_RED"
        or defName == "CREATURE_BS_GUARD_BLACK"
        or defName == "CREATURE_BS_GUARD_CROSSBOW" then
        S.GuardAliveCount = S.GuardAliveCount - 1
    end
    local kc = tonumber(quest:GetMasterGameState("AmbushTradersKillCount")) or 0
    quest:SetMasterGameState("AmbushTradersKillCount", kc + 1)
end

function AmbushTradersState.RunBanditSpeechMarker(quest, moi)
    local S = AmbushTradersState
    local C = AmbushTradersConstants
    local marker = quest:GetNearestWithScriptName(moi, "M_AT_EntitySpeech")
    if marker and not marker:IsNull() and quest:IsDistanceBetweenThingsUnder(moi, marker, C.SpeechBanditProx) then
        local tag
        if S.SpeechBanditCount < 5 then
            S.SpeechBanditCount = S.SpeechBanditCount + 1
            tag = S.SpyContactMade
                and C.BanditSpeechNormalBack[S.SpeechBanditCount]
                or C.BanditSpeechNormalThere[S.SpeechBanditCount]
        else
            local idx = math.random(1, 5)
            tag = S.SpyContactMade
                and C.BanditSpeechRandomBack[idx]
                or C.BanditSpeechRandomThere[idx]
        end
        PlayConvLine(quest, moi, tag)
        if S.SpeechBanditTimer then quest:SetTimer(S.SpeechBanditTimer, C.BanditSpeechTimerLong) end
    else
        if S.SpeechBanditTimer then quest:SetTimer(S.SpeechBanditTimer, C.BanditSpeechTimerShort) end
    end
    S.EnableSpeechBandit = false
end

function AmbushTradersState.RunSpySpeechMarker(quest, moi)
    local S = AmbushTradersState
    local C = AmbushTradersConstants
    if not moi or moi:IsNull() or not moi:IsAlive() then return end

    local marker = quest:GetNearestWithScriptName(moi, "M_AT_EntitySpeech")
    if S.SpySeenBySentry and not S.SpyContactMade and not S.SpyHeroProximity then
        if S.SpeechSpyTimer then quest:SetTimer(S.SpeechSpyTimer, C.SpySpeechTimerSentry) end
        local tag
        if S.SpeechSpySentryCount < 5 then
            S.SpeechSpySentryCount = S.SpeechSpySentryCount + 1
            tag = C.SpySpeechNormal[S.SpeechSpySentryCount]
        else
            tag = C.SpySpeechRandom[math.random(1, 5)]
        end
        if moi:IsAlive() then PlayConvLine(quest, moi, tag) end
    elseif S.SpyHeroProximity and not S.SpyContactMade then
        if S.SpeechSpyTimer then quest:SetTimer(S.SpeechSpyTimer, C.SpySpeechTimerProx) end
        local tag
        if S.SpeechSpyProximityCount < 5 then
            S.SpeechSpyProximityCount = S.SpeechSpyProximityCount + 1
            tag = C.SpySpeechProximityNormal[S.SpeechSpyProximityCount]
        else
            local r = math.random(1, 5)
            while r == S.lastRandomSpySpeechIdx do
                r = math.random(1, 5)
                if not quest:NewScriptFrame() then return end
            end
            S.lastRandomSpySpeechIdx = r
            tag = C.SpySpeechProximityRandom[r]
        end
        if moi:IsAlive() then PlayConvLine(quest, moi, tag) end
    else
        if marker and not marker:IsNull() and quest:IsDistanceBetweenThingsUnder(moi, marker, C.SpeechSpyProx) then
            local tag
            if S.SpeechSpyCount < 5 then
                S.SpeechSpyCount = S.SpeechSpyCount + 1
                tag = C.SpySpeechNormal[S.SpeechSpyCount]
            else
                local r = math.random(1, 5)
                while r == S.lastRandomSpySpeechIdx do
                    r = math.random(1, 5)
                    if not quest:NewScriptFrame() then return end
                end
                S.lastRandomSpySpeechIdx = r
                tag = C.SpySpeechRandom[r]
            end
            if moi:IsAlive() then PlayConvLine(quest, moi, tag) end
            if S.SpeechSpyTimer then quest:SetTimer(S.SpeechSpyTimer, C.SpySpeechTimerLong) end
        else
            if S.SpeechSpyTimer then quest:SetTimer(S.SpeechSpyTimer, C.SpySpeechTimerShort) end
        end
    end
    S.EnableSpeechSpy = false
end

function Init(quest)
    local S = AmbushTradersState
    local C = AmbushTradersConstants
    local qName = S.GetQuestName(quest)

    quest:AddQuestRegion(qName, "BowerstonePosh")
    quest:AddQuestRegion(qName, "BowerstoneJail")
    quest:AddQuestRegion(qName, "DesertedFarm")
    quest:AddQuestRegion(qName, "GibbetWoods")

    S.QuestFailed                     = false
    S.QuestFinished                   = false
    S.QuestSucceeded                  = false
    S.QuestOver                       = false
    S.RegionInvalid                   = false
    S.BanditIntroDone                 = false
    S.TraderEscaped                   = false
    S.NoEnemiesLeft                   = false
    S.PhaseComplete                   = false
    S.ConvoyTrigger2                  = false
    S.AllBanditsDead                  = false
    S.AllTradersDead                  = false
    S.AllGuardsDead                   = false
    S.ContactDead                     = false
    S.ContactAttackedByHero           = false
    S.HeroDead                        = false
    S.SpyDead                         = false
    S.SentryAttackedByHero            = false
    S.SpySeenBySentry                 = false
    S.SpyFollowing                    = false
    S.SpyFollowingHero                = false
    S.SpyHeroProximity                = false
    S.SpyWanderReset                  = true
    S.SpyContactMade                  = false
    S.SpyEscaped                      = false
    S.SpyExited                       = false
    S.SpyReachedNoEntryMarker         = false
    S.AnyTraderEscaped                = false
    S.RegionClear                     = false
    S.QuestSuccessSpeechComplete      = false
    S.ActivatedPhase3                 = false
    S.BanditContactIntroComplete      = false
    S.BanditContactKilledBeforeQuestEnd = false
    S.EnableSpeechSpy                 = false
    S.EnableSpeechBandit              = false
    S.BanditAttackedByHero            = false
    S.BanditSwitchAllegienceComplete  = false

    S.TraderAliveCount                = 5
    S.GuardAliveCount                 = 31
    S.SpeechBanditCount               = 0
    S.SpeechSpyCount                  = 0
    S.SpeechSpyProximityCount         = 0
    S.SpeechSpySentryCount            = 0
    S.SpyHealthBarID                  = 0
    S.ContactSeed                     = 0
    S.HiredBanditCount                = 0
    S.BanditAttackByHeroCount         = 0
    S.lastRandomSpySpeechIdx          = 0
    S.SpeechBanditTick                = 0
    S.SpeechSpyTick                   = 0

    S.CSFlagMap                       = { ConvoyTrigger1 = false }
    S.AllBandits                      = {}
    S.BanditsVector                   = {}
    S.ConvoyMembersVector             = {}
    S.SentriesVector                  = {}
    S.TeleportInfo                    = {}

    if not S.SpeechBanditTimer then S.SpeechBanditTimer = quest:RegisterTimer() end
    if not S.SpeechSpyTimer    then S.SpeechSpyTimer    = quest:RegisterTimer() end
    quest:SetTimer(S.SpeechBanditTimer, C.BanditSpeechTimerLong)
    quest:SetTimer(S.SpeechSpyTimer, C.SpySpeechTimerLong)

    quest:SetMasterGameState("AmbushTradersSpyDead", false)
    quest:SetMasterGameState("AmbushTradersAllGuardsDead", false)
    quest:SetMasterGameState("AmbushTradersAllTradersDead", false)
    quest:SetMasterGameState("AmbushTradersKillCount", 0)
    quest:SetMasterGameState("AmbushTradersBanditHireCount", 0)

    quest:SetCreatureGeneratorsEnabled("BowerstoneJail", false)
    quest:SetCreatureGeneratorsEnabled("GibbetWoods", false)
    quest:SetCreatureGeneratorsEnabled("DesertedFarm", false)

    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NAKED",         1,  C.NakedBoastCost,    C.NakedBoastReward,    false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NODAMAGE",      3,  C.NoDamageBoastCost, C.NoDamageBoastReward, false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NOWEAPONS",     6,  C.NoWeaponsBoastCost, C.NoWeaponsBoastReward, false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_KILLALLGUARDS", 11, C.KillGuardsCost,    C.KillGuardsReward,    true,  "", 2)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_KILLALLTRADERS", 12, C.KillTradersCost,  C.KillTradersReward,   true,  "", 4)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_KILLNOONE",     13, C.KillNoneCost,      C.KillNoneReward,      false, "", 6)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_HIRENOBANDITS", 14, C.UnassistedCost,    C.UnassistedReward,    false, "", 0)
end

function OnPersist(quest, context)
    local S = AmbushTradersState
    S.QuestFailed                     = quest:PersistTransferBool(context, "QuestFailed", S.QuestFailed)
    S.QuestFinished                   = quest:PersistTransferBool(context, "QuestFinished", S.QuestFinished)
    S.QuestSucceeded                  = quest:PersistTransferBool(context, "QuestSucceeded", S.QuestSucceeded)
    S.QuestOver                       = quest:PersistTransferBool(context, "QuestOver", S.QuestOver)
    S.AllBanditsDead                  = quest:PersistTransferBool(context, "AllBanditsDead", S.AllBanditsDead)
    S.AllTradersDead                  = quest:PersistTransferBool(context, "AllTradersDead", S.AllTradersDead)
    S.AllGuardsDead                   = quest:PersistTransferBool(context, "AllGuardsDead", S.AllGuardsDead)
    S.HeroDead                        = quest:PersistTransferBool(context, "HeroDead", S.HeroDead)
    S.SpyDead                         = quest:PersistTransferBool(context, "SpyDead", S.SpyDead)
    S.ContactDead                     = quest:PersistTransferBool(context, "ContactDead", S.ContactDead)
    S.ContactAttackedByHero           = quest:PersistTransferBool(context, "ContactAttackedByHero", S.ContactAttackedByHero)
    S.RegionInvalid                   = quest:PersistTransferBool(context, "RegionInvalid", S.RegionInvalid)
    S.BanditIntroDone                 = quest:PersistTransferBool(context, "BanditIntroDone", S.BanditIntroDone)
    S.ConvoyTrigger2                  = quest:PersistTransferBool(context, "ConvoyTrigger2", S.ConvoyTrigger2)
    S.TraderEscaped                   = quest:PersistTransferBool(context, "TraderEscaped", S.TraderEscaped)
    S.NoEnemiesLeft                   = quest:PersistTransferBool(context, "NoEnemiesLeft", S.NoEnemiesLeft)
    S.PhaseComplete                   = quest:PersistTransferBool(context, "PhaseComplete", S.PhaseComplete)
    S.SentryAttackedByHero            = quest:PersistTransferBool(context, "SentryAttackedByHero", S.SentryAttackedByHero)
    S.SpyFollowing                    = quest:PersistTransferBool(context, "SpyFollowing", S.SpyFollowing)
    S.SpyEscaped                      = quest:PersistTransferBool(context, "SpyEscaped", S.SpyEscaped)
    S.SpyExited                       = quest:PersistTransferBool(context, "SpyExited", S.SpyExited)
    S.SpyHeroProximity                = quest:PersistTransferBool(context, "SpyHeroProximity", S.SpyHeroProximity)
    S.SpyWanderReset                  = quest:PersistTransferBool(context, "SpyWanderReset", S.SpyWanderReset)
    S.SpyContactMade                  = quest:PersistTransferBool(context, "SpyContactMade", S.SpyContactMade)
    S.AnyTraderEscaped                = quest:PersistTransferBool(context, "AnyTraderEscaped", S.AnyTraderEscaped)
    S.RegionClear                     = quest:PersistTransferBool(context, "RegionClear", S.RegionClear)
    S.QuestSuccessSpeechComplete      = quest:PersistTransferBool(context, "QuestSuccessSpeechComplete", S.QuestSuccessSpeechComplete)
    S.SpyFollowingHero                = quest:PersistTransferBool(context, "SpyFollowingHero", S.SpyFollowingHero)
    S.SpySeenBySentry                 = quest:PersistTransferBool(context, "SpySeenBySentry", S.SpySeenBySentry)
    S.SpyReachedNoEntryMarker         = quest:PersistTransferBool(context, "SpyReachedNoEntryMarker", S.SpyReachedNoEntryMarker)
    S.ActivatedPhase3                 = quest:PersistTransferBool(context, "ActivatedPhase3", S.ActivatedPhase3)
    S.BanditContactKilledBeforeQuestEnd = quest:PersistTransferBool(context, "BanditContactKilledBeforeQuestEnd", S.BanditContactKilledBeforeQuestEnd)
    S.BanditAttackedByHero            = quest:PersistTransferBool(context, "BanditAttackedByHero", S.BanditAttackedByHero)
    S.BanditSwitchAllegienceComplete  = quest:PersistTransferBool(context, "BanditSwitchAllegienceComplete", S.BanditSwitchAllegienceComplete)
    S.TraderAliveCount                = quest:PersistTransferInt(context, "TraderAliveCount", S.TraderAliveCount)
    S.GuardAliveCount                 = quest:PersistTransferInt(context, "GuardAliveCount", S.GuardAliveCount)
    S.SpeechBanditCount               = quest:PersistTransferInt(context, "SpeechBanditCount", S.SpeechBanditCount)
    S.SpeechSpyCount                  = quest:PersistTransferInt(context, "SpeechSpyCount", S.SpeechSpyCount)
    S.SpeechSpyProximityCount         = quest:PersistTransferInt(context, "SpeechSpyProximityCount", S.SpeechSpyProximityCount)
    S.SpeechSpySentryCount            = quest:PersistTransferInt(context, "SpeechSpySentryCount", S.SpeechSpySentryCount)
    S.HiredBanditCount                = quest:PersistTransferInt(context, "HiredBanditCount", S.HiredBanditCount)
    S.BanditAttackByHeroCount         = quest:PersistTransferInt(context, "BanditAttackByHeroCount", S.BanditAttackByHeroCount)
end

function WatchForQuestFailure(quest)
    local S = AmbushTradersState
    while true do
        if S.HeroDead or S.ContactDead or S.SpyDead or S.SpyEscaped then
            S.QuestFailed = true
            return
        end
        if not quest:NewScriptFrame() then return end
    end
end

function WatchForQuestSuccess(quest)
    local S = AmbushTradersState
    while not quest:IsRegionLoaded("DesertedFarm") do
        if not quest:NewScriptFrame() then return end
    end
    while not S.SpyContactMade do
        if not quest:NewScriptFrame() then return end
    end
    while not quest:IsRegionLoaded("BowerstoneJail") do
        if not quest:NewScriptFrame() then return end
    end

    while true do
        if quest:IsRegionLoaded("BowerstonePosh") and not S.QuestFinished then
            local hero      = quest:GetHero()
            local followers = (hero and not hero:IsNull()) and (quest:GetFollowingEntityList(hero) or {}) or {}
            if #followers > 0 then
                S.SpyFollowing = false
                for _, f in ipairs(followers) do
                    if f and not f:IsNull() and f:IsAlive() and f:GetName() == "AT_ConvoySpy" then
                        S.SpyFollowing = true
                    end
                end
            end
            if S.SpyFollowingHero or S.SpyFollowing then
                S.QuestFinished = true
            end
        end

        if S.QuestFinished and S.QuestSuccessSpeechComplete then
            S.QuestSucceeded = true
            return
        end
        if not quest:NewScriptFrame() then return end
    end
end

function WatchForBoastSuccess(quest)
    local S = AmbushTradersState
    while true do
        if S.AllGuardsDead and not quest:GetMasterGameState("AmbushTradersAllGuardsDead") then
            quest:SetMasterGameState("AmbushTradersAllGuardsDead", true)
        end
        if S.AllTradersDead and not quest:GetMasterGameState("AmbushTradersAllTradersDead") then
            quest:SetMasterGameState("AmbushTradersAllTradersDead", true)
        end
        if not quest:NewScriptFrame() then return end
    end
end

function WatchForHeroDeath(quest)
    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and hero:MsgIsKilledBy("") then
            AmbushTradersState.HeroDead = true
        end
        if not quest:NewScriptFrame() then return end
    end
end

function WatchForAllGuardsDead(quest)
    local S = AmbushTradersState
    while not quest:IsRegionLoaded("DesertedFarm") do
        if not quest:NewScriptFrame() then return end
    end
    while not quest:IsRegionLoaded("GibbetWoods") do
        if not quest:NewScriptFrame() then return end
    end
    while S.GuardAliveCount ~= 0 do
        if not quest:NewScriptFrame() then return end
    end
    S.AllGuardsDead = true
end

function WatchForAllTradersDead(quest)
    local S = AmbushTradersState
    while not quest:IsRegionLoaded("DesertedFarm") do
        if not quest:NewScriptFrame() then return end
    end
    while true do
        if S.TraderAliveCount == 0 then
            S.AllTradersDead = true
        end
        if not quest:NewScriptFrame() then return end
    end
end

function WatchForArcherSpawnConditions(quest)
    while not AmbushTradersState.SpyContactMade do
        if not quest:NewScriptFrame() then return end
    end
    while not quest:IsRegionLoaded("DesertedFarm") do
        if not quest:NewScriptFrame() then return end
    end

    local spawnPoints = quest:GetAllThingsWithScriptName("M_AT_ArcherSpawn") or {}
    local faceMe      = quest:GetThingWithScriptName("M_AT_ArcherSpawnFaceMe")
    local activeQuest = AmbushTradersState.GetQuestName(quest)

    for _, pt in ipairs(spawnPoints) do
        if pt and not pt:IsNull() and pt:IsAlive() then
            local archer = quest:CreateCreatureOnEntity("CREATURE_BS_GUARD_CROSSBOW", pt, "AT_Phase3Archer")
            if archer and not archer:IsNull() then
                quest:EntityAttachToScript(archer, activeQuest)
                if faceMe and not faceMe:IsNull() and faceMe:IsAlive() then
                    quest:EntitySetFacingAngleTowardsThing(archer, faceMe, false)
                end
            end
        end
    end
end

function WatchForBanditsDeath(quest)
    local S = AmbushTradersState
    while true do
        if AreAllDead(S.AllBandits) then
            S.AllBanditsDead = true
            return
        end
        if not quest:NewScriptFrame() then return end
    end
end

function WatchForBanditSpeechTimer(quest)
    local S = AmbushTradersState
    while not S.BanditSwitchAllegienceComplete do
        while not S.BanditSwitchAllegienceComplete and S.SpeechBanditTimer and quest:GetTimer(S.SpeechBanditTimer) ~= 0 do
            if not quest:NewScriptFrame() then return end
        end
        if S.BanditSwitchAllegienceComplete then return end
        S.SpeechBanditTick   = S.SpeechBanditTick + 1
        S.EnableSpeechBandit = true
        while S.EnableSpeechBandit and not S.BanditSwitchAllegienceComplete do
            if not quest:NewScriptFrame() then return end
        end
    end
end

function WatchForSpySpeechTimer(quest)
    local S = AmbushTradersState
    local C = AmbushTradersConstants
    while true do
        while S.EnableSpeechSpy do
            if not quest:NewScriptFrame() then return end
        end
        while S.SpeechSpyTimer and quest:GetTimer(S.SpeechSpyTimer) ~= 0 do
            if not quest:NewScriptFrame() then return end
        end
        S.SpeechSpyTick   = S.SpeechSpyTick + 1
        S.EnableSpeechSpy = true
        if S.SpeechSpyTimer then
            quest:SetTimer(S.SpeechSpyTimer, C.SpySpeechTimerLong)
        end
    end
end

function WatchForRegionChange(quest)
    while true do
        local reg = quest:MsgOnRegionLoaded()
        if reg == "GibbetWoods" or reg == "DesertedFarm" or reg == "BowerstoneJail" then
            AmbushTradersState.RefreshSpyAllegiences(quest)
        end
        if not quest:NewScriptFrame() then return end
    end
end

function WatchForRegionLeaving(quest)
    local S = AmbushTradersState
    while true do
        if not S.QuestSucceeded then
            if not S.CheckForValidRegion(quest) and not S.RegionInvalid then
                S.RegionInvalid = true
            elseif S.CheckForValidRegion(quest) and S.RegionInvalid then
                S.RegionInvalid = false
            end
        end
        if not quest:NewScriptFrame() then return end
    end
end

function WatchForRegionClear(quest)
    local bandits      = quest:GetAllThingsWithScriptName("AT_BanditAlly") or {}
    local convoy       = quest:GetAllThingsWithScriptName("AT_ConvoyMember") or {}
    local p3Guards     = quest:GetAllThingsWithScriptName("AT_Phase3Guard") or {}
    local p3Archers    = quest:GetAllThingsWithScriptName("AT_Phase3Archer") or {}
    local p1Guards     = quest:GetAllThingsWithScriptName("AT_Phase1Guard") or {}
    local p1Archers    = quest:GetAllThingsWithScriptName("AT_Phase1Archer") or {}
    local spy          = quest:GetThingWithScriptName("AT_ConvoySpy")

    while true do
        local spyDead = (not spy or spy:IsNull() or not spy:IsAlive())
        if spyDead and AreAllDead(bandits) and AreAllDead(convoy)
           and AreAllDead(p3Guards) and AreAllDead(p3Archers)
           and AreAllDead(p1Guards) and AreAllDead(p1Archers) then
            AmbushTradersState.RegionClear = true
            return
        end
        if not quest:NewScriptFrame() then return end
    end
end

function IntroPart2Checker(quest)
    while not AmbushTradersState.CSFlagMap.ConvoyTrigger1 do
        if not quest:NewScriptFrame() then return end
    end
    quest:ActivateQuest("Q_AmbushTraders_ActivatePhase2")
end

local function RunIntroCutscene(quest)
    local S = AmbushTradersState
    local hero = quest:GetHero()
    local b1   = S.AllBandits[1]
    local b2   = S.AllBandits[2]
    local b3   = S.AllBandits[3]
    local b4   = S.AllBandits[4]

    local hasHero = Acquire(quest, hero)
    local hasB1   = Acquire(quest, b1)
    local hasB2   = Acquire(quest, b2)
    local hasB3   = Acquire(quest, b3)
    local hasB4   = Acquire(quest, b4)

    local actors = {}
    if hero and not hero:IsNull() then actors.HERO = hero end
    if b1   and not b1:IsNull()   then actors.BAN1 = b1   end
    if b2   and not b2:IsNull()   then actors.BAN2 = b2   end
    if b3   and not b3:IsNull()   then actors.BAN3 = b3   end
    if b4   and not b4:IsNull()   then actors.BAN4 = b4   end

    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    quest:FixMovieSequenceCamera(true)
    quest:PlayCutscene("CS_GIBBETHILL_AMBUSH_INTRO", actors, S.CSFlagMap, {}, true)
    S.CSFlagMap.ConvoyTrigger1 = true
    quest:FixMovieSequenceCamera(false)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()

    if hasHero and hero and not hero:IsNull() then hero:ReleaseControl() end
    if hasB1   and b1   and not b1:IsNull()   then b1:ReleaseControl()   end
    if hasB2   and b2   and not b2:IsNull()   then b2:ReleaseControl()   end
    if hasB3   and b3   and not b3:IsNull()   then b3:ReleaseControl()   end
    if hasB4   and b4   and not b4:IsNull()   then b4:ReleaseControl()   end

    S.BanditIntroDone = true
end

local function RunPhaseTwo(quest)
    local S = AmbushTradersState
    local C = AmbushTradersConstants

    local triggerPt = quest:GetThingWithScriptName("M_AT_ConvoyPhase2Trigger")
    while triggerPt and not triggerPt:IsNull() do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(hero, triggerPt, C.ConvoyTriggerProx) then
            break
        end
        if not quest:NewScriptFrame() then return end
    end

    if triggerPt and not triggerPt:IsNull() then
        quest:RemoveThing(triggerPt, false, true)
    end
    S.ConvoyTrigger2 = true

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        local followers = quest:GetFollowingEntityList(hero) or {}
        for _, f in ipairs(followers) do
            if f and not f:IsNull() and f:IsAlive() and f:GetDefName() == "CREATURE_BANDIT_GRUNT" then
                PlayConvLine(quest, f, "TEXT_QST_003_PHASE2_TRIGGER")
                break
            end
        end
    end

    local activeQuest = S.GetQuestName(quest)
    while not S.QuestFinished and not S.QuestFailed do
        local reg = quest:MsgOnRegionLoaded()
        if reg == "BowerstoneJail" then
            if not S.ActivatedPhase3 then
                quest:ActivateQuest("Q_AmbushTraders_ActivatePhase3")
                S.ActivatedPhase3 = true
            end
        elseif reg == "GibbetWoods" then
            local lookAtMkr   = quest:GetThingWithScriptName("M_AT_ConvoyLookAt")
            local teleportMkr = quest:GetThingWithScriptName("M_AT_ConvoyTeleport")
            if teleportMkr and not teleportMkr:IsNull() then
                for _, td in ipairs(S.TeleportInfo) do
                    local c = quest:CreateCreatureNearby(td.defName, teleportMkr:GetPos(), 10.0, td.scriptName)
                    if c and not c:IsNull() then
                        for _, item in ipairs(td.itemsCarried or {}) do
                            quest:AddItemToContainer(c, item)
                        end
                        quest:EntitySetAppearanceSeed(c, td.appearanceSeed)
                        quest:ModifyThingHealth(c, td.health - quest:GetHealth(c), false)
                        if lookAtMkr and not lookAtMkr:IsNull() then
                            quest:EntitySetFacingAngleTowardsThing(c, lookAtMkr, true)
                        end
                        quest:EntityAttachToScript(c, activeQuest)
                    end
                end
            end
            S.TeleportInfo = {}
        end
        if not quest:NewScriptFrame() then return end
    end
end

function DoQuest(quest)
    local S = AmbushTradersState
    local activeQuest = S.GetQuestName(quest)

    while not S.BanditContactIntroComplete do
        if not quest:NewScriptFrame() then return end
    end

    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_AMBUSH_TRADERS_OBJECTIVE_02", "BowerstoneJail", "BowerstoneSlums")

    while true do
        local reg = quest:MsgOnRegionLoaded()
        if reg == "BowerstoneJail" then
            local hero = quest:GetHero()
            local ent  = hero and not hero:IsNull() and quest:GetNearestWithDefName(hero, "REGION_ENTRANCE_POINT") or nil
            if ent and not ent:IsNull() and ent:GetDataString() == "FromBowerstonePosh" then
                break
            end
        end
        if not quest:NewScriptFrame() then return end
    end

    quest:ActivateQuest("Q_AmbushTraders_ActivatePhase1")
    quest:CreateThread("WatchForRegionLeaving")
    quest:CreateThread("WatchForBanditsDeath")
    S.AllBandits = quest:GetAllThingsWithScriptName("AT_BanditAlly") or {}

    quest:CreateThread("IntroPart2Checker")
    RunIntroCutscene(quest)

    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_AMBUSH_TRADERS_OBJECTIVE_03", "DesertedFarm", "BowerstoneSlums")
    quest:KickOffQuestStartScreen(activeQuest, true, false)

    -- PhaseOne
    while not quest:IsRegionLoaded("DesertedFarm") do
        if not quest:NewScriptFrame() then return end
    end

    -- PhaseTwo
    RunPhaseTwo(quest)

    if not quest:NewScriptFrame() then return end
    if not S.QuestFailed and S.QuestFinished and not S.BanditContactKilledBeforeQuestEnd then
        while not quest:IsRegionLoaded("BowerstonePosh") do
            if not quest:NewScriptFrame() then return end
        end
    end
end

function Main(quest)
    local S = AmbushTradersState
    local activeQuest = S.GetQuestName(quest)

    quest:AddEntityBinding("AT_BanditAlly",       "AmbushTraders/Entities/AT_BanditAlly")
    quest:AddEntityBinding("AT_BanditContact",    "AmbushTraders/Entities/AT_BanditContact")
    quest:AddEntityBinding("AT_BanditContactEnd", "AmbushTraders/Entities/AT_BanditContactEnd")
    quest:AddEntityBinding("AT_Phase1Guard",      "AmbushTraders/Entities/AT_Phase1Guard")
    quest:AddEntityBinding("AT_Phase1Archer",     "AmbushTraders/Entities/AT_Phase1Archer")
    quest:AddEntityBinding("AT_Phase3Guard",      "AmbushTraders/Entities/AT_Phase3Guard")
    quest:AddEntityBinding("AT_Phase3Archer",     "AmbushTraders/Entities/AT_Phase3Archer")
    quest:AddEntityBinding("AT_ConvoyMember",     "AmbushTraders/Entities/AT_ConvoyMember")
    quest:AddEntityBinding("AT_ConvoySpy",        "AmbushTraders/Entities/AT_ConvoySpy")
    quest:AddEntityBinding("AT_Sentry",           "AmbushTraders/Entities/AT_Sentry")
    quest:FinalizeEntityBindings()

    quest:CreateThread("WatchForQuestFailure")
    quest:CreateThread("WatchForQuestSuccess")
    quest:CreateThread("WatchForBoastSuccess")
    quest:CreateThread("WatchForHeroDeath")
    quest:CreateThread("WatchForAllGuardsDead")
    quest:CreateThread("WatchForAllTradersDead")
    quest:CreateThread("WatchForBanditSpeechTimer")
    quest:CreateThread("WatchForSpySpeechTimer")
    quest:CreateThread("WatchForRegionChange")

    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_AMBUSH_TRADERS_OBJECTIVE_01", "BowerstonePosh", "BowerstoneSlums")
    quest:CreateThread("DoQuest")

    while not S.QuestFailed and not S.QuestSucceeded do
        if not quest:NewScriptFrame() then return end
    end

    if S.QuestFailed then
        if S.ContactDead then
            quest:SetQuestAsFailed(activeQuest, true, "TEXT_QST_003_QUEST_FAILED_CONTACT_DEAD", true)
        elseif S.SpyDead then
            quest:SetQuestAsFailed(activeQuest, true, "TEXT_QST_003_QUEST_FAILED_SPY_DEAD", true)
        elseif S.SpyEscaped then
            quest:SetQuestAsFailed(activeQuest, true, "TEXT_QST_003_QUEST_FAILED_SPY_ESCAPED", true)
        end
    elseif S.QuestSucceeded then
        quest:SetQuestAsCompleted(activeQuest, true, true, false)
        while not S.SpyExited and not quest:MsgOnRegionLoaded() do
            if not quest:NewScriptFrame() then break end
        end
    end

    quest:CreateThread("WatchForRegionClear")
    while not S.RegionClear and not quest:MsgOnRegionLoaded() do
        if not quest:NewScriptFrame() then break end
    end

    if S.SpeechBanditTimer then quest:DeregisterTimer(S.SpeechBanditTimer); S.SpeechBanditTimer = nil end
    if S.SpeechSpyTimer    then quest:DeregisterTimer(S.SpeechSpyTimer);    S.SpeechSpyTimer    = nil end

    quest:DeactivateQuestLater("Q_AmbushTraders_ActivatePhase1", 0)
    quest:DeactivateQuestLater("Q_AmbushTraders_ActivatePhase2", 0)
    quest:DeactivateQuestLater("Q_AmbushTraders_ActivatePhase3", 0)
    quest:DeactivateQuestLater(activeQuest, 0)

    quest:SetCreatureGeneratorsEnabled("BowerstoneJail", true)
    quest:SetCreatureGeneratorsEnabled("GibbetWoods", true)
    quest:SetCreatureGeneratorsEnabled("DesertedFarm", true)
end
