-- MinionClifftopChase.lua
-- Main quest script for Q_MinionClifftopChase
-- Ported from NScript::CQ_MinionClifftopChaseScript

local MUSIC_SET_DANGER           = 24
local MCC_GUARD_TALKING_DISTANCE = 5.0
local MCC_SAVED_GUARD_MORALITY   = 0.01
local MCC_TIMER_SECONDS          = 300
local MCC_MINION_COUNTER_MAX     = 8

local AI_STATE_NONE      = 0
local AI_STATE_FIGHTING  = 1
local AI_STATE_FOLLOWING = 2

MinionClifftopChaseState = MinionClifftopChaseState or {}

function MinionClifftopChaseState.Reset()
    local S = MinionClifftopChaseState
    S.MapKeeperSaidDialog        = false
    S.MissionFailed              = false
    S.MissionSucceeded           = false
    S.QuestStartScreened         = false
    S.KilledMinionFieldGenerator = false
    S.IsIntroCSFinished          = false
    S.PointedToPrisonPath        = false
    S.KilledGuardingMinions      = 0
    S.RockTrollAppeared          = false
    S.MCC4Taken                  = false
    S.MakeUniqueComment          = nil
    S.MissionTimer               = nil
    S.MissionTimerID             = 0
    S.ReasonForFailure           = 0
    S.MinionCount                = 0
    S.MCC_GUARD_TALKING_DISTANCE = MCC_GUARD_TALKING_DISTANCE
    S.MCC_SAVED_GUARD_MORALITY   = MCC_SAVED_GUARD_MORALITY
    S.MCC_MINION_COUNTER_MAX     = MCC_MINION_COUNTER_MAX
end

function MinionClifftopChaseState.GetQuestName(quest)
    local q = quest:GetActiveQuestName()
    if q and q ~= "" then return q end
    return "Q_MinionClifftopChase"
end

function Init(quest)
    MinionClifftopChaseState.Reset()
    local activeQuest = MinionClifftopChaseState.GetQuestName(quest)

    quest:AddQuestRegion(activeQuest, "BowerstoneJail")
    quest:AddQuestRegion(activeQuest, "DesertedFarm")
    quest:AddQuestRegion(activeQuest, "GibbetWoods")
    quest:AddQuestRegion(activeQuest, "PrisonPath")

    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NAKED",     1, 1000, 2000, false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NODAMAGE",  3, 1000, 8000, false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NOWEAPONS", 6, 1000, 7000, false, "", 0)
end

function OnPersist(quest, context)
    local S = MinionClifftopChaseState
    S.QuestStartScreened = quest:PersistTransferBool(context, "QuestStartScreened", S.QuestStartScreened)
    S.MinionCount        = quest:PersistTransferInt(context, "MinionCount", S.MinionCount)
end

function MinionClifftopChaseState.GuardComment(quest, commentToMake)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return end
    local guards = quest:GetFollowingEntityList(hero) or {}
    if #guards == 0 then return end

    local guard = guards[math.random(1, #guards)]
    if not guard or guard:IsNull() or not guard:IsAlive() then return end

    local dataStr = guard:GetDataString() or ""
    local key = "TEXT_QST_067_" .. dataStr .. "_" .. commentToMake
    if quest:TextEntryExists(key) then
        local cid = quest:AddNewConversation(guard, false, false)
        quest:AddPersonToConversation(cid, hero)
        quest:AddLineToConversation(cid, key, guard, hero, false)
    end
end

function MCC_GuardChatter(quest, guard)
    local S = MinionClifftopChaseState
    if not guard or guard:IsNull() or not guard:IsAlive() then return end
    if not quest:NewScriptFrame() then return end

    local regulateFollowTimer = quest:RegisterTimer()
    quest:SetTimer(regulateFollowTimer, 0)

    local prevState = AI_STATE_NONE
    local currentAIState = guard:GetCurrentStateGroupType()

    while guard and not guard:IsNull() and guard:IsAlive() do
        local hero = quest:GetHero()
        local dataStr = guard:GetDataString() or ""

        if currentAIState ~= prevState then
            if S.MakeUniqueComment then
                quest:SetTimer(S.MakeUniqueComment, 25)
            end
            if quest:GetTimer(regulateFollowTimer) == 0 then
                if currentAIState == AI_STATE_FOLLOWING then
                    local cid = quest:AddNewConversation(guard, false, false)
                    if hero and not hero:IsNull() then quest:AddPersonToConversation(cid, hero) end
                    quest:AddLineToConversation(cid, "TEXT_SCR_MCC_GUARD_FOLLOWING", guard, hero, false)
                    quest:SetTimer(regulateFollowTimer, 10)
                elseif currentAIState == AI_STATE_FIGHTING then
                    local cid = quest:AddNewConversation(guard, false, false)
                    if hero and not hero:IsNull() then quest:AddPersonToConversation(cid, hero) end
                    quest:AddLineToConversation(cid, "TEXT_SCR_MCC_GUARD_ATTACK", guard, hero, false)
                    quest:SetTimer(regulateFollowTimer, 10)
                end
            end
        else
            if quest:GetTimer(regulateFollowTimer) == 0 and quest:GetHealth(guard) < 18.0 then
                local cid = quest:AddNewConversation(guard, false, false)
                if hero and not hero:IsNull() then quest:AddPersonToConversation(cid, hero) end
                quest:AddLineToConversation(cid, "TEXT_QST_045_" .. dataStr .. "_HURT", guard, hero, false)
                quest:SetTimer(regulateFollowTimer, 12)
                if S.MakeUniqueComment then
                    quest:SetTimer(S.MakeUniqueComment, quest:GetTimer(S.MakeUniqueComment) + 2)
                end
            elseif S.MakeUniqueComment and quest:GetTimer(S.MakeUniqueComment) == 0 then
                if currentAIState == AI_STATE_FOLLOWING then
                    local cid = quest:AddNewConversation(guard, false, false)
                    if hero and not hero:IsNull() then quest:AddPersonToConversation(cid, hero) end
                    quest:AddLineToConversation(cid, "TEXT_QST_045_" .. dataStr .. "_CHATTER", guard, hero, false)
                elseif currentAIState == AI_STATE_FIGHTING then
                    local cid = quest:AddNewConversation(guard, false, false)
                    if hero and not hero:IsNull() then quest:AddPersonToConversation(cid, hero) end
                    quest:AddLineToConversation(cid, "TEXT_QST_045_" .. dataStr .. "_TAUNT", guard, hero, false)
                end
                quest:SetTimer(S.MakeUniqueComment, 25)
            end
        end

        prevState = currentAIState
        currentAIState = guard:GetCurrentStateGroupType()
        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(regulateFollowTimer)
            return
        end
    end

    quest:DeregisterTimer(regulateFollowTimer)
end

function MCC_ProcessMission(quest)
    local S = MinionClifftopChaseState
    local activeQuest = S.GetQuestName(quest)

    while not quest:IsRegionLoaded("DesertedFarm") do
        if not quest:NewScriptFrame() then return end
    end
    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_MINION_CLIFFTOP_CHASE_OBJECTIVE_03", "GibbetWoods", "BowerstoneSlums")

    while not quest:IsRegionLoaded("GibbetWoods") do
        if not quest:NewScriptFrame() then return end
    end
    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_MINION_CLIFFTOP_CHASE_OBJECTIVE_04", "PrisonPath", "BowerstoneSlums")

    while not S.RockTrollAppeared do
        if not quest:NewScriptFrame() then return end
    end
    MinionClifftopChaseState.GuardComment(quest, "ROCK_TROLL")

    while not quest:IsRegionLoaded("PrisonPath") do
        if not quest:NewScriptFrame() then return end
    end
    quest:StopOverrideMusic(false)

    if S.MissionTimer then
        quest:SetTimer(S.MissionTimer, MCC_TIMER_SECONDS)
    end
    quest:DisplayQuestInfo(true)
    S.MissionTimerID = quest:AddQuestInfoTimer(S.MissionTimer, "HUD_CLOCK_ICON", 1.0)
    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_MINION_CLIFFTOP_CHASE_OBJECTIVE_05", "PrisonPath", "BowerstoneSlums")

    while not S.MapKeeperSaidDialog and not S.MissionFailed
          and (S.MissionTimer and quest:GetTimer(S.MissionTimer) ~= 0) do
        if not quest:NewScriptFrame() then return end
    end

    if S.MissionTimer and quest:GetTimer(S.MissionTimer) == 0 and not S.MapKeeperSaidDialog and not S.MissionFailed then
        S.ReasonForFailure = 1
        S.MissionFailed = true
    end
end

function MCC_WatchForTermination(quest)
    local S = MinionClifftopChaseState
    while not S.IsIntroCSFinished do
        if not quest:NewScriptFrame() then return end
    end

    quest:SetCreatureGeneratorsEnabled("GibbetWoods", false)
    quest:SetCreatureGeneratorsEnabled("DesertedFarm", false)

    while not S.MissionSucceeded and not S.MissionFailed and not S.MapKeeperSaidDialog do
        if not quest:NewScriptFrame() then return end
    end

    quest:StopOverrideMusic(false)

    if S.MapKeeperSaidDialog then
        while not S.MissionSucceeded do
            if not quest:NewScriptFrame() then return end
        end
    end

    quest:SetCreatureGeneratorsEnabled("GibbetWoods", true)
    quest:SetCreatureGeneratorsEnabled("DesertedFarm", true)

    quest:FadeScreenOut(0.5, 0.5)

    local activeQuest = S.GetQuestName(quest)
    if S.MissionSucceeded then
        quest:SetQuestAsCompleted(activeQuest, true, false, false)
    else
        quest:DeactivateQuest("Q_MinionClifftopChase_Barriers", 0)
        local reasonText = ""
        if S.ReasonForFailure == 0 then
            reasonText = "TEXT_QST_045_QUEST_FAILED_ARCH_DIED"
        elseif S.ReasonForFailure == 1 then
            reasonText = "TEXT_QST_045_QUEST_FAILED_TIME_RAN_OUT"
        end
        quest:SetQuestAsFailed(activeQuest, true, reasonText, true)
    end

    quest:DeactivateQuestLater(activeQuest, 0)
    quest:Pause(0.3)
    quest:FadeScreenIn()

    if S.MakeUniqueComment then
        quest:DeregisterTimer(S.MakeUniqueComment)
        S.MakeUniqueComment = nil
    end
    if S.MissionTimer then
        quest:DeregisterTimer(S.MissionTimer)
        S.MissionTimer = nil
    end
end

function Main(quest)
    local S = MinionClifftopChaseState
    S.Reset()

    S.MakeUniqueComment = quest:RegisterTimer()
    quest:SetTimer(S.MakeUniqueComment, 0)
    S.MissionTimer = quest:RegisterTimer()
    quest:SetTimer(S.MissionTimer, 0)

    quest:AddEntityBinding("MapKeeper",              "MinionClifftopChase/Entities/MapKeeper")
    quest:AddEntityBinding("MinionEscort",           "MinionClifftopChase/Entities/MinionEscort")
    quest:AddEntityBinding("MinionEscortEnd",        "MinionClifftopChase/Entities/MinionEscortEnd")
    quest:AddEntityBinding("MinionWarningGuard",     "MinionClifftopChase/Entities/MinionWarningGuard")
    quest:AddEntityBinding("BalverineFightingGuard", "MinionClifftopChase/Entities/BalverineFightingGuard")
    quest:AddEntityBinding("MagicBarrier",           "MinionClifftopChase/Entities/MagicBarrier")
    quest:AddEntityBinding("MagicBarrierGraveyard",  "MinionClifftopChase/Entities/MagicBarrierGraveyard")
    quest:AddEntityBinding("MinionSpawner",          "MinionClifftopChase/Entities/MinionSpawner")
    quest:AddEntityBinding("MinionAttackingGuard",   "MinionClifftopChase/Entities/MinionAttackingGuard")
    quest:AddEntityBinding("MinionFieldGenerator",   "MinionClifftopChase/Entities/MinionFieldGenerator")
    quest:AddEntityBinding("CorneredGuard",          "MinionClifftopChase/Entities/CorneredGuard")
    quest:AddEntityBinding("MinionTrollSummoner",    "MinionClifftopChase/Entities/MinionTrollSummoner")
    quest:AddEntityBinding("RockTroll",              "MinionClifftopChase/Entities/RockTroll")
    quest:AddEntityBinding("MinionSpawnAdv",         "MinionClifftopChase/Entities/MinionSpawnAdv")
    quest:AddEntityBinding("M_Minion",               "MinionClifftopChase/Entities/M_Minion")
    quest:AddEntityBinding("M_Guard",                "MinionClifftopChase/Entities/M_Guard")
    quest:AddEntityBinding("GuardToLeadTheWay",      "MinionClifftopChase/Entities/GuardToLeadTheWay")
    quest:AddEntityBinding("M_NotThisWay",           "MinionClifftopChase/Entities/M_NotThisWay")
    quest:AddEntityBinding("GuardNotThisWay",        "MinionClifftopChase/Entities/GuardNotThisWay")
    quest:AddEntityBinding("InvisibleCage",          "MinionClifftopChase/Entities/InvisibleCage")
    quest:FinalizeEntityBindings()

    local activeQuest = S.GetQuestName(quest)
    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_MINION_CLIFFTOP_CHASE_OBJECTIVE_01", "BowerstoneJail", "BowerstoneSlums")

    while not quest:IsRegionLoaded("BowerstoneJail") do
        if not quest:NewScriptFrame() then return end
    end

    quest:OverrideMusic(MUSIC_SET_DANGER, false, false)

    quest:CreateThread("MCC_ProcessMission")
    quest:CreateThread("MCC_WatchForTermination")
end
