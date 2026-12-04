-- V_ArcheryCompetition quest script (ported from NScript::CV_ArcheryCompetitionScript)

local CONTEST_WAITING   = 0
local CONTEST_COUNTDOWN = 1
local CONTEST_FINISHED  = 2
local CONTEST_STARTED   = 3

local ARCHERY_STATE_OPEN   = 0
local ARCHERY_STATE_CLOSED = 1
local ARCHERY_STATE_LATER  = 2

local INITIAL_HIGH_SCORE_MAX = 223
local INITIAL_HIGH_SCORE_VAR = 57
local SCORE_POWER_LEVELS     = { 0.50, 0.65, 0.90 }
local RANDOM_SPEECH_MAX      = 40
local RANDOM_SPEECH_VAR      = 15

ArcheryCompetitionState = ArcheryCompetitionState or {
    ContestState                    = CONTEST_WAITING,
    IsOwnerDead                     = false,
    PrizeAlreadyGot                 = false,
    WelcomeComplete                 = false,
    GivenFirstHighScorePrize        = false,
    AttackedByHero                  = false,
    GiveAttackWarning               = false,
    QuestActivated                  = false,
    QuestFinished                   = false,
    SteppedOut                      = false,
    UsedMagic                       = false,
    ShotOwner                       = false,
    GivenReallyCoolPrize            = false,
    AddedReallyCoolPrizeToOwner     = false,
    AddedFirstHighScorePrizeToOwner = false,
    Pickpocketed                    = false,
    DummyCounter                    = 0,
    Score                           = 0,
    ArcheryHighScoreInfoID          = 0,
    ArcheryGameScoreInfoID          = 0,
    ArcheryGameTimerID              = 0,
    GameTimeLeftTimer               = -1,
    RandomSpeechTimer               = -1,
    WatchAttackQueue                = {},
    RandomSpeech = {
        "TEXT_QST_004_RANDOM_00",
        "TEXT_QST_004_RANDOM_10",
        "TEXT_QST_004_RANDOM_20",
        "TEXT_QST_004_RANDOM_30",
        "TEXT_QST_004_RANDOM_40",
        "TEXT_QST_004_RANDOM_50",
        "TEXT_QST_004_RANDOM_60",
        "TEXT_QST_004_RANDOM_70",
        "TEXT_QST_004_RANDOM_80",
        "TEXT_QST_004_RANDOM_90",
    },
}

local function EnsureTimers(quest)
    local S = ArcheryCompetitionState
    if S.GameTimeLeftTimer == -1 then
        S.GameTimeLeftTimer = quest:RegisterTimer()
    end
    if S.RandomSpeechTimer == -1 then
        S.RandomSpeechTimer = quest:RegisterTimer()
    end
end

function ArcheryCompetitionState.ResetRandomSpeechTime(quest)
    EnsureTimers(quest)
    local dur = RANDOM_SPEECH_MAX - math.random(0, RANDOM_SPEECH_VAR - 1)
    quest:SetTimer(ArcheryCompetitionState.RandomSpeechTimer, dur)
end

function ArcheryCompetitionState.UpdateHighScore(quest, score)
    quest:UpdateQuestInfoCounter(ArcheryCompetitionState.ArcheryHighScoreInfoID, score, -1)
end

function ArcheryCompetitionState.CalculateScoreForHit(quest, value, power)
    local S = ArcheryCompetitionState
    local p = power or 0.0
    if p < SCORE_POWER_LEVELS[1] then
        S.Score = S.Score + value
    elseif p < SCORE_POWER_LEVELS[2] then
        S.Score = S.Score + 2 * value
    elseif p < SCORE_POWER_LEVELS[3] then
        S.Score = S.Score + 3 * value
    else
        S.Score = S.Score + 4 * value
    end
    quest:UpdateQuestInfoCounter(S.ArcheryGameScoreInfoID, S.Score, -1)
end

function ArcheryCompetitionState.AddArcheryQuestInfo(quest)
    local S = ArcheryCompetitionState
    EnsureTimers(quest)
    S.ArcheryHighScoreInfoID = quest:AddQuestInfoCounter("HUD_ICON_MULTI_ARROW", 0, 1.0)
    S.ArcheryGameScoreInfoID = quest:AddQuestInfoCounter("HUD_ICON_ARROW", 0, 1.0)
    S.ArcheryGameTimerID     = quest:AddQuestInfoTimer(S.GameTimeLeftTimer, "HUD_CLOCK_ICON", 1.0)

    local highScore = quest:GetMasterGameState("ArcheryHighScore") or 0
    quest:UpdateQuestInfoCounter(S.ArcheryHighScoreInfoID, highScore, -1)
    quest:DisplayQuestInfo(true)
end

function ArcheryCompetitionState.RemoveArcheryQuestInfo(quest)
    local S = ArcheryCompetitionState
    quest:DisplayQuestInfo(false)
    quest:RemoveQuestInfoElement(S.ArcheryHighScoreInfoID)
    quest:RemoveQuestInfoElement(S.ArcheryGameScoreInfoID)
    quest:RemoveQuestInfoElement(S.ArcheryGameTimerID)
end

function ArcheryCompetitionState.DoCountDown(quest, duration)
    local timer = quest:RegisterTimer()
    quest:SetTimer(timer, duration)

    local hero = quest:GetHero()
    while hero and not hero:IsNull() and not hero:AcquireControl(SCRIPT_AI_PRIORITY_TOP_PRIORITY or 4) do
        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(timer)
            return
        end
    end

    while quest:GetTimer(timer) > 0 do
        if not quest:NewScriptFrame() then
            if hero and not hero:IsNull() then hero:ReleaseControl() end
            quest:DeregisterTimer(timer)
            return
        end
        local rem = quest:GetTimer(timer)
        quest:AddScreenTitleMessage(tostring(rem + 1), 0.6, false)
        quest:Pause(1.0)
    end

    quest:AddScreenTitleMessage("TEXT_QST_004_COUNTDOWN_40", 1.0, false)
    quest:Pause(0.3)

    if hero and not hero:IsNull() then
        hero:ReleaseControl()
    end
    quest:DeregisterTimer(timer)
end

function ArcheryCompetitionState.DoTimesUp(quest, owner)
    if not owner or owner:IsNull() then return end

    owner:ClearCommands()
    quest:AddScreenTitleMessage("TEXT_QST_004_TIMES_UP", 5.0, false)
    quest:Pause(5.0)

    local hero = quest:GetHero()
    if quest:GetHealth(owner) > 0.0 then
        owner:Speak(hero, "TEXT_QST_004_GAME_OVER1", 1, false, true, false)
        while owner:IsPerformingScriptTask() do
            if not owner:IsAlive() or not quest:NewScriptFrame() then return end
        end
    end
    if quest:GetHealth(owner) > 0.0 then
        owner:Speak(hero, "TEXT_QST_004_GAME_OVER2", 1, false, true, false)
        while owner:IsPerformingScriptTask() do
            if not owner:IsAlive() or not quest:NewScriptFrame() then return end
        end
    end
end

function Init(quest)
    local S = ArcheryCompetitionState
    EnsureTimers(quest)
    S.ContestState                    = CONTEST_WAITING
    S.IsOwnerDead                     = false
    S.PrizeAlreadyGot                 = false
    S.WelcomeComplete                 = false
    S.GivenFirstHighScorePrize        = false
    S.AttackedByHero                  = false
    S.GiveAttackWarning               = false
    S.QuestActivated                  = false
    S.QuestFinished                   = false
    S.SteppedOut                      = false
    S.UsedMagic                       = false
    S.ShotOwner                       = false
    S.GivenReallyCoolPrize            = false
    S.AddedReallyCoolPrizeToOwner     = false
    S.AddedFirstHighScorePrizeToOwner = false
    S.Pickpocketed                    = false
    S.DummyCounter                    = 0
    S.Score                           = 0
    S.WatchAttackQueue                = {}
    quest:SetTimer(S.GameTimeLeftTimer, 0)
end

function OnPersist(quest, context)
    local S = ArcheryCompetitionState
    S.QuestActivated                  = quest:PersistTransferBool(context, "QuestActivated", S.QuestActivated)
    S.PrizeAlreadyGot                 = quest:PersistTransferBool(context, "PrizeAlreadyGot", S.PrizeAlreadyGot)
    S.QuestFinished                   = quest:PersistTransferBool(context, "QuestFinished", S.QuestFinished)
    S.WelcomeComplete                 = quest:PersistTransferBool(context, "WelcomeComplete", S.WelcomeComplete)
    S.GivenReallyCoolPrize            = quest:PersistTransferBool(context, "GivenReallyCoolPrize", S.GivenReallyCoolPrize)
    S.GivenFirstHighScorePrize        = quest:PersistTransferBool(context, "GivenFirstHighScorePrize", S.GivenFirstHighScorePrize)
    S.GiveAttackWarning               = quest:PersistTransferBool(context, "GiveAttackWarning", S.GiveAttackWarning)
    S.AddedReallyCoolPrizeToOwner     = quest:PersistTransferBool(context, "AddedReallyCoolPrizeToOwner", S.AddedReallyCoolPrizeToOwner)
    S.AddedFirstHighScorePrizeToOwner = quest:PersistTransferBool(context, "AddedFirstHighScorePrizeToOwner", S.AddedFirstHighScorePrizeToOwner)
    S.Pickpocketed                    = quest:PersistTransferBool(context, "Pickpocketed", S.Pickpocketed)
end

function WatchForQuestFinished(quest)
    local S = ArcheryCompetitionState
    while not S.IsOwnerDead do
        if not quest:NewScriptFrame() then return end
    end
    while S.ContestState ~= CONTEST_WAITING and S.ContestState ~= CONTEST_FINISHED do
        if not quest:NewScriptFrame() then return end
    end
    S.QuestFinished = true
end

function WatchForOwnerKilled(quest)
    local S = ArcheryCompetitionState
    while true do
        while S.ContestState ~= CONTEST_COUNTDOWN do
            if not quest:NewScriptFrame() then return end
        end

        local owner = quest:GetThingWithScriptName("AC_Owner")
        while not owner or owner:IsNull() or not owner:IsAlive() do
            if not quest:NewScriptFrame() then return end
            owner = quest:GetThingWithScriptName("AC_Owner")
        end

        while S.ContestState ~= CONTEST_FINISHED do
            if quest:GetHealth(owner) < 0.0001 then
                quest:SetTimer(S.GameTimeLeftTimer, 0)
                S.ContestState = CONTEST_WAITING
                S.QuestFinished = true
                quest:SetTeleportingAsActive(true)
                quest:EntitySheatheWeapons(quest:GetHero(), false)
                quest:SetHeroWillAsUsable(true)
                break
            end
            if not quest:NewScriptFrame() then return end
        end

        if not quest:NewScriptFrame() then return end
    end
end

function WatchForSignpostConditions(quest)
    local S = ArcheryCompetitionState
    quest:SetMasterGameState("ArcheryStateRequired", ARCHERY_STATE_LATER)
    while quest:NewScriptFrame() do
        local current = quest:GetMasterGameState("ArcheryStateCurrent")
        if current == ARCHERY_STATE_OPEN then
            if S.AttackedByHero then
                quest:SetMasterGameState("ArcheryStateRequired", ARCHERY_STATE_LATER)
            elseif S.QuestFinished then
                quest:SetMasterGameState("ArcheryStateRequired", ARCHERY_STATE_CLOSED)
            end
        elseif current == ARCHERY_STATE_LATER then
            if S.QuestActivated and not S.AttackedByHero then
                quest:SetMasterGameState("ArcheryStateRequired", ARCHERY_STATE_OPEN)
            end
        end
    end
end

function WatchForAttack(quest)
    local S = ArcheryCompetitionState
    local moi = table.remove(S.WatchAttackQueue, 1)
    if not moi or moi:IsNull() then return end

    while moi:IsAlive() do
        if S.ContestState == CONTEST_FINISHED or S.ContestState == CONTEST_WAITING then
            local hit = moi:MsgIsHitBy("SCRIPT_NAME_HERO")
                     or moi:MsgIsHitByAnyAggressiveSpecialAbilityFrom("SCRIPT_NAME_HERO")
            if hit and quest:GetHealth(moi) > 0.0001 then
                S.AttackedByHero = true
                S.GiveAttackWarning = true
            end
        end
        if not quest:NewScriptFrame() then return end
    end
end

function Main(quest)
    local S = ArcheryCompetitionState
    EnsureTimers(quest)

    local highScore = quest:GetMasterGameState("ArcheryHighScore") or 0
    quest:UpdateQuestInfoCounter(S.ArcheryHighScoreInfoID, highScore, -1)

    quest:AddEntityBinding("AC_Owner",         "ArcheryCompetition/Entities/AC_Owner")
    quest:AddEntityBinding("AC_DummyStatic",   "ArcheryCompetition/Entities/AC_DummyStatic")
    quest:AddEntityBinding("AC_DummyMoving",   "ArcheryCompetition/Entities/AC_DummyMoving")
    quest:AddEntityBinding("M_AC_DummyStatic", "ArcheryCompetition/Entities/M_AC_DummyStatic")
    quest:AddEntityBinding("M_AC_DummyMoving", "ArcheryCompetition/Entities/M_AC_DummyMoving")
    quest:FinalizeEntityBindings()

    while not S.QuestActivated do
        local loaded = quest:MsgOnRegionLoaded()
        if type(loaded) == "string" and loaded ~= "" and loaded ~= "KnotholeGlade" then
            local arenaDone     = quest:GetMasterGameState("ArenaFinished") or quest:IsQuestCompleted("Q_Arena")
            local breakDone     = quest:GetMasterGameState("BreakSiegeFinished") or quest:IsQuestCompleted("Q_BreakSiege")
            local balverineDone = quest:GetMasterGameState("WhiteBalverineFinished") or quest:IsQuestCompleted("Q_WhiteBalverineWW")
            if arenaDone and breakDone and balverineDone then
                break
            end
        end
        if not quest:NewScriptFrame() then return end
    end

    if not S.QuestActivated then
        quest:ActivateQuest("V_ArcheryCompetition_Activate")
        quest:HeroReceiveMessageFromGuildMaster("TEXT_QST_004_GM_INTRO", "", true, true)
        S.QuestActivated = true
        quest:SetMasterGameState("ArcheryHighScore", INITIAL_HIGH_SCORE_MAX - math.random(0, INITIAL_HIGH_SCORE_VAR - 1))
    end

    quest:CreateThread("WatchForQuestFinished")
    quest:CreateThread("WatchForOwnerKilled")
    quest:CreateThread("WatchForSignpostConditions")

    quest:SetCreatureGeneratorsEnabled("KnotholeGlade", false)

    while not S.QuestFinished do
        S.Score = 0
        quest:UpdateQuestInfoCounter(S.ArcheryGameScoreInfoID, 0, -1)

        while S.ContestState ~= CONTEST_STARTED and not S.QuestFinished do
            if not quest:NewScriptFrame() then return end
        end
        if S.QuestFinished then break end

        S.SteppedOut = false
        S.UsedMagic = false
        S.ShotOwner = false
        S.AddArcheryQuestInfo(quest)

        while quest:GetTimer(S.GameTimeLeftTimer) > 0 or S.ContestState == CONTEST_FINISHED do
            if not quest:NewScriptFrame() then return end
        end

        if S.ContestState == CONTEST_STARTED then
            S.ContestState = CONTEST_FINISHED
        end

        if not quest:NewScriptFrame() then return end
        if not quest:NewScriptFrame() then return end

        while S.ContestState ~= CONTEST_WAITING and not S.QuestFinished do
            if not quest:NewScriptFrame() then return end
        end

        S.RemoveArcheryQuestInfo(quest)
        if S.QuestFinished then break end
        if not quest:NewScriptFrame() then return end
    end

    local activeQuest = quest:GetActiveQuestName()
    quest:RemoveQuestCardFromHero(activeQuest)

    while true do
        local loaded = quest:MsgOnRegionLoaded()
        if type(loaded) == "string" and loaded ~= "" then
            break
        end
        if not quest:NewScriptFrame() then return end
    end

    quest:SetCreatureGeneratorsEnabled("KnotholeGlade", true)
    quest:DeactivateQuestLater("V_ArcheryCompetition_Activate", 0)
    quest:DeactivateQuestLater(activeQuest, 0)
end
