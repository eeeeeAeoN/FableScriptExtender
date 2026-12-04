-- FishingCompetition quest script (ported from NScript::CV_FishingCompetitionScript)

FishingCompetitionConstants = {
    FishTypesInGame   = 3,
    FishingRodsInGame = 2,
    FishingPrizes     = 3,
    FishRodDefNames   = {
        "OBJECT_FISHING_ROD",
        "OBJECT_FISHING_ROD_UPGRADED",
    },
    FishDefNames = {
        "OBJECT_FISH_CARP_MEDIUM_01",
        "OBJECT_FISH_CARP_MEDIUM_02",
        "OBJECT_MOONFISH",
    },
    FishPrizeDefNames = {
        [0] = "NONE",
        [1] = "OBJECT_FISHING_ROD_UPGRADED",
        [2] = "OBJECT_SILVER_KEY",
        [3] = "OBJECT_HERO_HAT_FISHERMAN",
    },
    FishPrizeWeights = {
        [0] = 0.0,
        [1] = 15.0,
        [2] = 30.0,
        [3] = 50.0,
    },
}

local HERO_TITLE_TAGS = {
    [1]  = "TEXT_GUI_HERO_TITLE_REAPER",
    [2]  = "TEXT_GUI_HERO_TITLE_SHADOWHUNTER",
    [3]  = "TEXT_GUI_HERO_TITLE_MALEFICUS",
    [4]  = "TEXT_GUI_HERO_TITLE_DEATHBRINGER",
    [5]  = "TEXT_GUI_HERO_TITLE_ASSASSIN",
    [6]  = "TEXT_GUI_HERO_TITLE_NECROMANCER",
    [7]  = "TEXT_GUI_HERO_TITLE_AVATAR",
    [8]  = "TEXT_GUI_HERO_TITLE_PILGRIM",
    [9]  = "TEXT_GUI_HERO_TITLE_LIBERATOR",
    [10] = "TEXT_GUI_HERO_TITLE_PALADIN",
    [11] = "TEXT_GUI_HERO_TITLE_DRUID",
    [12] = "TEXT_GUI_HERO_TITLE_RANGER",
    [13] = "TEXT_GUI_HERO_TITLE_RUNEMASTER",
    [14] = "TEXT_GUI_HERO_TITLE_HOOD",
    [15] = "TEXT_GUI_HERO_TITLE_GLADIATOR",
    [16] = "TEXT_GUI_HERO_TITLE_SABRE",
    [17] = "TEXT_GUI_HERO_TITLE_ARROWDODGER",
    [18] = "TEXT_GUI_HERO_TITLE_PIEMASTER",
    [19] = "TEXT_GUI_HERO_TITLE_CHICKEN_CHASER",
    [20] = "TEXT_GUI_HERO_TITLE_ARSEFACE",
}

FishingCompetitionState = FishingCompetitionState or {
    BountyHuntActive           = false,
    OrganiserRanAway           = false,
    OrganiserKilled            = false,
    CompetitionRunning         = true,
    CompetitionWon             = false,
    RodOfChampsGiven           = false,
    CommentIRanAway            = false,
    CompetitorsAttacked        = false,
    CompetitorsJustGotAttacked = false,
    AttackCounter              = 0,
    AttackDayCount             = 0,
    HitCount                   = 0,
    DoneIntro                  = false,
    RodHintGiven               = false,
    PrizeNumber                = -1,
    Winner                     = "TEXT_QST_B15_FISHER_NAME_0",
    BiggestFish                = 0.0,
    BiggestCompetitorFish      = 0.0,
    SizeComment                = { -1, -1, -1 },
}

function FishingCompetitionState.GetQuestName(quest)
    local name = quest:GetActiveQuestName()
    if not name or name == "" then
        return "V_FishingCompetition"
    end
    return name
end

function FishingCompetitionState.FormatWeight2DP(w)
    local truncated = math.floor(w * 100.0 + 1e-6) / 100.0
    return tostring(truncated)
end

function FishingCompetitionState.GetHeroTitleTextTag(quest)
    local titleId = quest:GetHeroTitle()
    return HERO_TITLE_TAGS[titleId] or ""
end

function FishingCompetitionState.GenerateCompetitionEntry()
    local S = FishingCompetitionState
    local C = FishingCompetitionConstants
    if math.random(0, 3) == 0 then
        local testFish = (math.random(0, 8) + 1) / 10.0 + S.BiggestCompetitorFish
        local nextIdx  = (S.PrizeNumber == -1) and 1 or (S.PrizeNumber + 1)
        local nextCap  = C.FishPrizeWeights[nextIdx] or C.FishPrizeWeights[C.FishingPrizes]
        if nextCap > testFish then
            S.BiggestCompetitorFish = testFish
            S.Winner                = "TEXT_QST_B15_FISHER_NAME_" .. tostring(math.random(0, 2))
        end
    end
end

function FishingCompetitionState.GenerateSignText(quest)
    local S = FishingCompetitionState
    local C = FishingCompetitionConstants
    local sign = quest:GetThingWithScriptName("FishCompSign")
    if not sign or sign:IsNull() then return end

    local winnerTag = (S.Winner == "HERO") and S.GetHeroTitleTextTag(quest) or S.Winner
    local nextIdx   = (S.PrizeNumber == -1) and 1 or (S.PrizeNumber + 1)
    local nextWeight = C.FishPrizeWeights[nextIdx] or C.FishPrizeWeights[C.FishingPrizes]
    local bestStr   = S.FormatWeight2DP(S.BiggestCompetitorFish)

    if not S.CompetitionWon then
        quest:SetReadableObjectFormattedText(
            sign,
            "TEXT_QST_B15_FISH_SIGN_INFO_NORMAL",
            { bestStr, { tag = winnerTag }, S.FormatWeight2DP(nextWeight) }
        )
    else
        quest:SetReadableObjectFormattedText(
            sign,
            "TEXT_QST_B15_FISH_SIGN_INFO_HEROWON",
            { bestStr, { tag = winnerTag } }
        )
    end
end

function Init(quest)
    local S = FishingCompetitionState
    local C = FishingCompetitionConstants
    S.BountyHuntActive           = false
    S.OrganiserRanAway           = false
    S.OrganiserKilled            = false
    S.CompetitionRunning         = true
    S.CompetitionWon             = false
    S.RodOfChampsGiven           = false
    S.CommentIRanAway            = false
    S.CompetitorsAttacked        = false
    S.CompetitorsJustGotAttacked = false
    S.AttackCounter              = 0
    S.AttackDayCount             = 0
    S.HitCount                   = 0
    S.DoneIntro                  = false
    S.RodHintGiven               = false
    S.PrizeNumber                = -1
    S.Winner                     = "TEXT_QST_B15_FISHER_NAME_" .. tostring(math.random(0, 2))
    S.BiggestFish                = 0.0
    S.BiggestCompetitorFish      = (math.random(0, 49) / 10.0) + (C.FishPrizeWeights[1] * 0.25)
    S.SizeComment                = { -1, -1, -1 }
end

function OnPersist(quest, context)
    local S = FishingCompetitionState
    S.Winner                = quest:PersistTransferString(context, "Winner", S.Winner)
    S.BiggestFish           = quest:PersistTransferFloat(context, "BiggestFish", S.BiggestFish)
    S.BiggestCompetitorFish = quest:PersistTransferFloat(context, "BiggestCompetitorFish", S.BiggestCompetitorFish)
    S.DoneIntro             = quest:PersistTransferBool(context, "DoneIntro", S.DoneIntro)
    S.PrizeNumber           = quest:PersistTransferInt(context, "PrizeNumber", S.PrizeNumber)
    S.RodHintGiven          = quest:PersistTransferBool(context, "RodHintGiven", S.RodHintGiven)
    S.CompetitionWon        = quest:PersistTransferBool(context, "CompetitionWon", S.CompetitionWon)
    S.RodOfChampsGiven      = quest:PersistTransferBool(context, "RodOfChampsGiven", S.RodOfChampsGiven)
    S.BountyHuntActive      = quest:PersistTransferBool(context, "BountyHuntActive", S.BountyHuntActive)
    S.OrganiserRanAway      = quest:PersistTransferBool(context, "OrganiserRanAway", S.OrganiserRanAway)
    S.OrganiserKilled       = quest:PersistTransferBool(context, "OrganiserKilled", S.OrganiserKilled)
    S.CompetitorsAttacked   = quest:PersistTransferBool(context, "CompetitorsAttacked", S.CompetitorsAttacked)
end

function EndCompetition(quest)
    while quest:IsRegionLoaded("Fisherman") do
        if not quest:NewScriptFrame() then return end
    end
    quest:DeactivateQuestLater(FishingCompetitionState.GetQuestName(quest), 0)
end

function SuspendCompetition(quest)
    local S = FishingCompetitionState
    S.AttackCounter      = S.AttackCounter + 5
    S.OrganiserRanAway   = true
    S.CompetitionRunning = false
    S.HitCount           = 0

    while quest:IsRegionLoaded("Fisherman") or quest:IsRegionLoaded("GreatwoodEntrance") do
        if not quest:NewScriptFrame() then return end
    end

    S.CompetitionRunning = true
end

function Main(quest)
    while not quest:IsRegionLoaded("Fisherman") do
        if not quest:NewScriptFrame() then return end
    end

    quest:AddEntityBinding("BountyHuntActivationChecker", "FishingCompetition/Entities/BountyHuntActivationChecker")
    quest:AddEntityBinding("FishCompCompetitor",          "FishingCompetition/Entities/FishCompCompetitor")
    quest:AddEntityBinding("FishCompOrganiser",           "FishingCompetition/Entities/FishCompOrganiser")
    quest:FinalizeEntityBindings()
end
