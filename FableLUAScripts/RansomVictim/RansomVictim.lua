-- RansomVictim.lua
-- Main quest script for Q_RansomVictim
-- Ported from NScript::CQ_RansomVictimScript

local NPC_COMMENT_FREQUENCY               = 5
local RV_HERO_AB_HEAL_LIFE                = 14
local SCRIPT_AI_PRIORITY_HIGHEST          = 5
local CUTSCENE_BEHAVIOUR_PAUSED           = 1
local CUTSCENE_BEHAVIOUR_NOT_PAUSED       = 2

RansomVictimState = RansomVictimState or {
    QuestStartScreened       = false,
    MissionSucceeded         = false,
    MissionFailed            = false,
    RescuedVictim            = false,
    RansommerDied            = false,
    RansomHelperStarted      = false,
    RansomHelperSpoken       = false,
    RansomHelpersAttacked    = false,
    ExtraAssistanceGiven     = false,
    ToldGuardToWaitOutside   = false,
    EnteredNewRegion         = false,
    ThanksCutsceneStarting   = false,
    HitEvilBrotherAndProtection = 0,
    SomeoneDealingWithBeingHit  = false,
    KidnappersKilled         = 0,
    HitChief                 = 0,
    ActiveEnemyName          = "RandomAttacker",
    NPCCommentTimer          = -1,
    -- Entity script handles (populated by entity scripts)
    seh_Guard                = nil,
    seh_Father               = nil,
    seh_Victim               = nil,
    seh_Brother              = nil,
    seh_Ransommer            = nil,
}

function RansomVictimState.Reset()
    local S = RansomVictimState
    S.QuestStartScreened       = false
    S.MissionSucceeded         = false
    S.MissionFailed            = false
    S.RescuedVictim            = false
    S.RansommerDied            = false
    S.RansomHelperStarted      = false
    S.RansomHelperSpoken       = false
    S.RansomHelpersAttacked    = false
    S.ExtraAssistanceGiven     = false
    S.ToldGuardToWaitOutside   = false
    S.EnteredNewRegion         = false
    S.ThanksCutsceneStarting   = false
    S.HitEvilBrotherAndProtection = 0
    S.SomeoneDealingWithBeingHit  = false
    S.KidnappersKilled         = 0
    S.HitChief                 = 0
    S.ActiveEnemyName          = "RandomAttacker"
    S.NPCCommentTimer          = -1
    S.seh_Guard                = nil
    S.seh_Father               = nil
    S.seh_Victim               = nil
    S.seh_Brother              = nil
    S.seh_Ransommer            = nil
end

function RansomVictimState.GetQuestName(quest)
    local q = quest:GetActiveQuestName()
    if q and q ~= "" then
        return q
    end
    return "Q_RansomVictim"
end

function RansomVictimState.HitByHero(me)
    if not me or me:IsNull() then return false end
    if me:MsgIsHitBy("SCRIPT_NAME_HERO") then
        return true
    end
    if me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
       and not me:MsgIsHitBySpecialAbilityFrom(RV_HERO_AB_HEAL_LIFE, "SCRIPT_NAME_HERO") then
        return true
    end
    return false
end

function RansomVictimState.HitByAnyNonHero(me)
    if not me or me:IsNull() then return false end
    if RansomVictimState.HitByHero(me) then return false end
    if me:MsgIsHitBy("") then return true end
    if me:MsgIsHitByAnySpecialAbilityFrom("")
       and not me:MsgIsHitBySpecialAbilityFrom(RV_HERO_AB_HEAL_LIFE, "") then
        return true
    end
    return false
end

function RansomVictimState.PlayCutscene(quest, cutsceneDef, arg1)
    local S = RansomVictimState
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not quest:NewScriptFrame() then return end
        end
    end

    local actors = {
        HERO    = hero,
        GUARD   = S.seh_Guard,
        CHIEF   = S.seh_Father,
        VICTIM  = S.seh_Victim,
        BROTHER = S.seh_Brother,
        BANDIT  = S.seh_Ransommer,
    }

    local args = nil
    if arg1 and arg1 ~= "NULL" and arg1 ~= "" then
        args = { ["$ARG1"] = arg1 }
    end

    quest:FixMovieSequenceCamera(true)
    quest:PlayCutscene(cutsceneDef, actors, nil, args, true)
    quest:FixMovieSequenceCamera(false)

    if hero and not hero:IsNull() then
        hero:ReleaseControl()
    end
end

function RansomVictimState.MakeNPCComment(quest, commentToMake, speaker, commentMultiple)
    local S = RansomVictimState
    if not speaker or speaker:IsNull() or not speaker:IsAlive() then
        return false
    end
    if S.NPCCommentTimer >= 0 and quest:GetTimer(S.NPCCommentTimer) > 0 then
        return false
    end

    local hero = quest:GetHero()
    if not hero or hero:IsNull() then
        return false
    end

    local cid = quest:AddNewConversation(speaker, false, false)
    quest:AddPersonToConversation(cid, hero)

    local prefix = S.RescuedVictim and "TEXT_QST_B06_POST_RESC_" or "TEXT_QST_B06_PRE_RESC_"
    local lineKey = prefix .. speaker:GetDataString() .. "_" .. commentToMake
    quest:AddLineToConversation(cid, lineKey, speaker, hero, false)

    if commentMultiple then
        local guard = quest:GetThingWithScriptName("VictimsFatherGuard")
        local nearNPC = nil
        if guard and not guard:IsNull() and guard:IsAlive() and guard == speaker then
            nearNPC = quest:GetThingWithScriptName("Victim")
        else
            nearNPC = guard
        end
        if nearNPC and not nearNPC:IsNull() and nearNPC:IsAlive() and nearNPC ~= speaker then
            -- Original C++ always uses PRE_RESC prefix for the response line
            local respKey = "TEXT_QST_B06_PRE_RESC_" .. nearNPC:GetDataString() .. "_" .. commentToMake .. "_RESPONSE"
            if quest:TextEntryExists(respKey) then
                quest:AddPersonToConversation(cid, nearNPC)
                quest:AddLineToConversation(cid, respKey, nearNPC, hero, false)
            end
        end
    end

    if S.NPCCommentTimer >= 0 then
        quest:SetTimer(S.NPCCommentTimer, NPC_COMMENT_FREQUENCY)
    end
    return true
end

function RansomVictimState.CheckVictimHit(quest, person)
    if not person or person:IsNull() then return end
    local initialHealth = math.floor(quest:GetHealth(person))
    while person:IsAlive() and not person:IsNull() do
        if person:MsgIsHitBy("") and math.floor(quest:GetHealth(person)) < initialHealth then
            quest:SetMasterGameState("RansomVictimVictimNoDamage", false)
            return
        end
        if not quest:NewScriptFrame() then return end
    end
end

function RansomVictim_CheckVictimHit(quest)
    RansomVictimState.CheckVictimHit(quest, RansomVictimState._checkVictimTarget or quest:GetThingWithScriptName("Victim"))
end

function Init(quest)
    RansomVictimState.Reset()

    local activeQuest = RansomVictimState.GetQuestName(quest)

    quest:AddQuestRegion(activeQuest, "KnotholeGlade")
    quest:AddQuestRegion(activeQuest, "Witchwood4")
    quest:AddQuestRegion(activeQuest, "Witchwood3")
    quest:AddQuestRegion(activeQuest, "Witchwood2")
    quest:AddQuestRegion(activeQuest, "WitchwoodCavern")

    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NAKED",            1,  100, 300,  false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NODAMAGE",         3,  300, 900,  false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NOWEAPONS",        6,  200, 600,  false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_RVNODAMAGE",       38, 400, 1000, false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_RVKILLKIDNAPPERS", 39, 400, 1000, false, "", 0)

    quest:SetMasterGameState("RansomVictimVictimNoDamage", true)
    quest:SetMasterGameState("RansomVictimSaveVictim", false)
    quest:SetMasterGameState("RansomVictimHaveVictimKilled", false)
    quest:SetMasterGameState("RansomVictimKidnappersKilled", false)
end

local function GossipSetup(quest)
    quest:AddNewRumourToCategory("ChiefsSonDied", "TEXT_AI_GOSSIP_CHIEFS_SON_DIED")
    quest:AddGossipVillage("ChiefsSonDied", "VILLAGE_KNOTHOLE_GLADE")
    quest:AddGossipFactionToCategory("ChiefsSonDied", "FACTION_VILLAGERS")

    quest:AddNewRumourToCategory("ChiefsSonSurvived", "TEXT_AI_GOSSIP_CHIEFS_SON_SURVIVED")
    quest:AddGossipVillage("ChiefsSonSurvived", "VILLAGE_KNOTHOLE_GLADE")
    quest:AddGossipFactionToCategory("ChiefsSonSurvived", "FACTION_VILLAGERS")
end

function WatchForTermination(quest)
    local S = RansomVictimState
    while not S.MissionSucceeded and not S.MissionFailed do
        if not quest:NewScriptFrame() then return end
    end

    local hut = quest:GetThingWithScriptName("ChiefsHut")
    if hut and not hut:IsNull() and hut:IsAlive() then
        quest:SetBuyableHouseAsScripted(hut, false)
        quest:OverrideAutomaticHouseLocking(hut, false)
    end

    if S.KidnappersKilled == 3 then
        quest:SetMasterGameState("RansomVictimKidnappersKilled", true)
    end

    local activeQuest = S.GetQuestName(quest)
    if S.MissionSucceeded then
        quest:SetQuestAsCompleted(activeQuest, true, true, false)
    else
        quest:SetQuestAsFailed(activeQuest, true, "TEXT_QST_B06_QUEST_FAILED_VICTIM_DIED", true)
    end

    quest:DeactivateQuest("Q_RansomVictimNaturesRevenge", 0)
    quest:DeactivateQuest("Q_RansomVictimRevenge", 0)
    quest:DeactivateQuest("Q_RansomVictimStarted", 0)

    quest:SetCreatureGeneratorsEnabled("Witchwood2", true)
    quest:SetCreatureGeneratorsEnabled("Witchwood3", true)
    quest:SetCreatureGeneratorsEnabled("Witchwood4", true)

    quest:DeactivateQuestLater(activeQuest, 0)
    quest:FadeScreenIn()
end

function WatchForNewRegion(quest)
    local S = RansomVictimState
    while not S.RescuedVictim do
        if not quest:NewScriptFrame() then return end
    end

    while true do
        local loaded = quest:MsgOnRegionLoaded()
        if type(loaded) == "string" and loaded ~= "" then
            S.EnteredNewRegion = true
            if quest:IsRegionLoaded("KnotholeGlade") then
                local hut = quest:GetThingWithScriptName("ChiefsHut")
                if hut and not hut:IsNull() and hut:IsAlive() then
                    quest:SetBuyableHouseAsScripted(hut, true)
                    quest:OverrideAutomaticHouseLocking(hut, true)
                end
            end
        end
        if not quest:NewScriptFrame() then return end
    end
end

local function RestoreFollowers(followers)
    for _, f in ipairs(followers) do
        if f and not f:IsNull() and f:IsAlive() then
            f:ReleaseControl()
            RansomVictimState._quest:EntitySetAlpha(f, 1.0, true)
            RansomVictimState._quest:SetIsThingForcePushable(f, true)
            RansomVictimState._quest:EntitySetAsRespondToHit(f, true)
            RansomVictimState._quest:EntitySetAsDamageable(f, true)
            RansomVictimState._quest:EntitySetTargetable(f, true)
            RansomVictimState._quest:EntitySetAsDisplayingEmoteIcon(f, true)
            RansomVictimState._quest:EntitySetAsHiddenOnMiniMap(f, false)
        end
    end
end

function DisappearFollowers(quest)
    local S = RansomVictimState
    S._quest = quest
    local hiddenFollowers = {}

    while true do
        if quest:IsRegionLoaded("WitchwoodCavern") and not S.RescuedVictim then
            local hero = quest:GetHero()
            hiddenFollowers = {}
            if hero and not hero:IsNull() then
                local list = quest:GetFollowingEntityList(hero)
                if type(list) == "table" then
                    for _, f in ipairs(list) do
                        if f and not f:IsNull() and f:IsAlive() then
                            while not f:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                                if not f:IsAlive() or not quest:NewScriptFrame() then
                                    RestoreFollowers(hiddenFollowers)
                                    return
                                end
                            end
                            quest:EntitySetAlpha(f, 0.0, true)
                            quest:SetIsThingForcePushable(f, false)
                            quest:EntitySetAsRespondToHit(f, false)
                            quest:EntitySetAsDamageable(f, false)
                            quest:EntitySetTargetable(f, false)
                            quest:EntitySetAsDisplayingEmoteIcon(f, false)
                            quest:EntitySetAsHiddenOnMiniMap(f, true)
                            table.insert(hiddenFollowers, f)
                        end
                    end
                end
            end

            while quest:IsRegionLoaded("WitchwoodCavern") do
                if not quest:NewScriptFrame() then
                    RestoreFollowers(hiddenFollowers)
                    return
                end
            end

            RestoreFollowers(hiddenFollowers)
            hiddenFollowers = {}
        end

        if not quest:NewScriptFrame() then
            if #hiddenFollowers > 0 then
                RestoreFollowers(hiddenFollowers)
            end
            return
        end
    end
end

function Main(quest)
    local S = RansomVictimState
    S.NPCCommentTimer = quest:RegisterTimer()
    quest:SetTimer(S.NPCCommentTimer, 0)

    quest:AddEntityBinding("VictimsFather",        "RansomVictim/Entities/VictimsFather")
    quest:AddEntityBinding("VictimsBrother",       "RansomVictim/Entities/VictimsBrother")
    quest:AddEntityBinding("Victim",               "RansomVictim/Entities/Victim")
    quest:AddEntityBinding("Ransommer",            "RansomVictim/Entities/Ransommer")
    quest:AddEntityBinding("RansomHelper",         "RansomVictim/Entities/RansomHelper")
    quest:AddEntityBinding("VictimsBrotherHelper", "RansomVictim/Entities/VictimsBrotherHelper")
    quest:AddEntityBinding("RandomAttacker",       "RansomVictim/Entities/RandomAttacker")
    quest:AddEntityBinding("VictimsFatherGuard",   "RansomVictim/Entities/VictimsFatherGuard")
    quest:AddEntityBinding("RansomRevenge",        "RansomVictim/Entities/RansomRevenge")
    quest:AddEntityBinding("NPCComment",           "RansomVictim/Entities/NPCComment")
    quest:FinalizeEntityBindings()

    quest:CreateThread("WatchForTermination")
    quest:CreateThread("WatchForNewRegion")
    quest:CreateThread("DisappearFollowers")

    while not quest:IsRegionLoaded("KnotholeGlade") do
        if not quest:NewScriptFrame() then return end
    end

    GossipSetup(quest)

    local gate = quest:GetThingWithScriptName("KG_Gate")
    if gate and not gate:IsNull() and gate:IsAlive() then
        quest:OpenDoor(gate)
    end

    local activeQuest = S.GetQuestName(quest)
    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_RANSOM_VICTIM_B_OBJECTIVE_01", "KnotholeGlade", "KnotholeGlade")

    while not S.QuestStartScreened do
        if not quest:NewScriptFrame() then return end
    end

    quest:ActivateQuest("Q_RansomVictimStarted")
    quest:ActivateQuest("Q_RansomVictimStartedNature")

    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_RANSOM_VICTIM_B_OBJECTIVE_02", "WitchwoodCavern", "Witchwood1")

    while not S.RescuedVictim do
        if not quest:NewScriptFrame() then return end
    end

    quest:DeactivateQuest("Q_RansomVictimStartedNature", 0)
    quest:SetCreatureGeneratorsEnabled("Witchwood2", false)
    quest:SetCreatureGeneratorsEnabled("Witchwood3", false)
    quest:SetCreatureGeneratorsEnabled("Witchwood4", false)

    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_RANSOM_VICTIM_B_OBJECTIVE_03", "KnotholeGlade", "KnotholeGlade")

    if not S.RansommerDied then
        quest:ActivateQuest("Q_RansomVictimNaturesRevenge")
        while not S.RansommerDied do
            if not quest:NewScriptFrame() then return end
        end
    end

    quest:ActivateQuest("Q_RansomVictimRevenge")
    quest:DeactivateQuest("Q_RansomVictimNaturesRevenge", 0)
    S.ActiveEnemyName = "RansomRevenge"
end
