-- LostTrader quest script (ported from NScript::CV_LostTraderScript)

LostTraderConstants = {
    OuterTraderDistance            = 110.0,
    MiddleTraderDistance           = 50.0,
    InnerTraderDistance            = 12.0,
    TraderYellForHelpRandomValue   = 125,
    TraderYellAtHeroRandomValue    = 125,
    TraderCommentRandomValue       = 200,
    BrotherWaitCommentRandomValue  = 200,
    HeroGoodMoralityValue          = 0.01,
    DistanceForBrotherToReunite    = 10.0,
}

LostTraderState = LostTraderState or {
    g_bLostTraderKilled         = false,
    g_bTraderBrotherKilled      = false,
    g_bQuestFailed              = false,
    g_bTraderHit                = false,
    ReachedTrader               = false,
    ReasonForFailure            = -1,
    WatchForFailureStateStarted = false,
}

local BANDIT_TYPES = {
    [0] = "CREATURE_BANDIT_GRUNT_LEVEL2_A",
    [1] = "CREATURE_BANDIT_GRUNT_LEVEL2_B",
    [2] = "CREATURE_BANDIT_GRUNT_LEVEL2_C",
    [3] = "CREATURE_BANDIT_GRUNT_LEVEL2_D",
    [4] = "CREATURE_BANDIT_FIRE_ARCHER_LEVEL2",
    [5] = "CREATURE_BANDIT_FIRE_ARCHER_LEVEL3",
    [6] = "CREATURE_BANDIT_GRUNT_LEVEL3_A",
    [7] = "CREATURE_BANDIT_GRUNT_LEVEL3_B",
    [8] = "CREATURE_BANDIT_GRUNT_LEVEL3_C",
    [9] = "CREATURE_BANDIT_ARCHER_LEVEL3",
}

function LostTraderState.GetQuestName(quest)
    local name = quest:GetActiveQuestName()
    if not name or name == "" then
        return "V_LostTrader"
    end
    return name
end

function LostTraderState.GetRandomBanditName()
    return BANDIT_TYPES[math.random(0, 9)] or "CREATURE_BANDIT_GRUNT_LEVEL3_D"
end

function Init(quest)
    local S = LostTraderState
    local activeQuest = S.GetQuestName(quest)
    quest:AddQuestRegion(activeQuest, "BanditCampPath1")
    quest:AddQuestRegion(activeQuest, "DemonDoor_BanditCampPath")

    S.g_bLostTraderKilled         = false
    S.g_bTraderBrotherKilled      = false
    S.g_bQuestFailed              = false
    S.g_bTraderHit                = false
    S.ReachedTrader               = false
    S.ReasonForFailure            = -1
    S.WatchForFailureStateStarted = false
end

function OnPersist(quest, context)
    local S = LostTraderState
    S.g_bTraderHit = quest:PersistTransferBool(context, "g_bTraderHit", S.g_bTraderHit)
end

function WatchForQuestFailure(quest)
    local S = LostTraderState
    while not S.g_bLostTraderKilled and not S.g_bTraderBrotherKilled do
        if not quest:NewScriptFrame() then return end
    end
    S.g_bQuestFailed = true
end

function WatchForQuestFailureState(quest)
    local S = LostTraderState
    while not S.g_bQuestFailed do
        if not quest:NewScriptFrame() then return end
    end

    local activeQuest = S.GetQuestName(quest)
    if S.ReasonForFailure == 0 then
        quest:SetQuestAsFailed(activeQuest, true, "TEXT_QST_042_QUEST_FAILED_TRADER_DIED", true)
    elseif S.ReasonForFailure == 1 then
        quest:SetQuestAsFailed(activeQuest, true, "TEXT_QST_042_QUEST_FAILED_TRADERS_BROTHER_DIED", true)
    else
        quest:SetQuestAsFailed(activeQuest, true, "", true)
    end

    quest:DeactivateQuestLater(activeQuest, 0)
    quest:AddQuestCard("OBJECT_QUEST_CARD_LOST_TRADER", "V_LostTrader", false, false)
end

function Main(quest)
    local S = LostTraderState
    local activeQuest = S.GetQuestName(quest)

    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_LOST_TRADER_OBJECTIVE_01", "BanditCampPath1", "")

    while true do
        if not quest:NewScriptFrame() then return end

        while not quest:IsLevelLoaded("BanditCampPath_1") do
            if not quest:NewScriptFrame() then return end
        end

        local hero    = quest:GetHero()
        local brother = quest:GetThingWithScriptName("LostTraderBrother")
        if hero and not hero:IsNull() and brother and not brother:IsNull()
           and quest:IsDistanceBetweenThingsUnder(hero, brother, 20.0) then
            quest:AddEntityBinding("LostTraderTrader",      "LostTrader/Entities/LostTraderTrader")
            quest:AddEntityBinding("LostTraderBrother",     "LostTrader/Entities/LostTraderBrother")
            quest:AddEntityBinding("LostTraderBanditSpawn", "LostTrader/Entities/LostTraderBanditSpawn")
            quest:FinalizeEntityBindings()

            quest:CreateThread("WatchForQuestFailure")

            while not S.ReachedTrader do
                if not quest:NewScriptFrame() then return end
            end

            quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_LOST_TRADER_OBJECTIVE_02", "BanditCampPath1", "")
            return
        else
            local trader = quest:GetThingWithScriptName("LostTraderTrader")
            if trader and not trader:IsNull() then
                quest:RemoveThing(trader, false, false)
            end
            if brother and not brother:IsNull() then
                quest:MiniMapAddMarker(brother, "HUD_ORB_QUEST_OPTIONAL")
            end

            while quest:IsLevelLoaded("BanditCampPath_1") do
                if not quest:NewScriptFrame() then return end
            end
        end
    end
end
