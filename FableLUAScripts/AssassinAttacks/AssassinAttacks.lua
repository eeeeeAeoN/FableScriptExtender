-- V_AssassinAttacks quest script (ported from NScript::CV_AssassinAttacksScript)

local ACTIVATE_RENOWN_LEVEL = 3
local REWARD_GOLD           = 1000
local REWARD_DELAY          = 5.0
local EXPERIENCE_REWARD     = 100
local RENOWN_REWARD         = 100
local MORALITY_REWARD       = 0.02

local ASSASSIN_OBJECTS = {
    "OBJECT_DOLL_HERO_01",
    "OBJECT_DYNAMIC_POTION_DUMMY",
    "OBJECT_BOOK_RAISE_SCARINESS",
    "OBJECT_GOLD_100",
    "OBJECT_GEMSTONE_JET",
}

local LOCATION_NAMES = {
    "HookCoast",
    "DesertedFarm",
    "Witchwood1",
    "KnotholeGlade",
    "PrisonPath",
}

local REGION_MAX_KILLS = { 1, 1, 1, 1, 1 }

AssassinAttacksState = AssassinAttacksState or {
    Activated              = false,
    QuestComplete          = false,
    RewardsGiven           = false,
    GivenQuestCard         = false,
    AssassinObjectCount    = 1,
    RegionOfMostRecentKill = "",
    RegionKillCounts       = { 0, 0, 0, 0, 0 },
    RegionAssassinActive   = { false, false, false, false, false },
    WatchAssassinQueue     = {},
}

function AssassinAttacksState.GetRegionIdForRegion(regionName)
    for i = 1, #LOCATION_NAMES do
        if LOCATION_NAMES[i] == regionName then
            return i
        end
    end
    return nil
end

function AssassinAttacksState.GetNextObject()
    local S = AssassinAttacksState
    local idx = S.AssassinObjectCount
    if idx < 1 or idx > #ASSASSIN_OBJECTS then
        idx = 1
    end
    local obj = ASSASSIN_OBJECTS[idx]
    idx = idx + 1
    if idx > #ASSASSIN_OBJECTS then
        idx = 1
    end
    S.AssassinObjectCount = idx
    return obj
end

local function AllRegionsComplete()
    local S = AssassinAttacksState
    for i = 1, #LOCATION_NAMES do
        if (S.RegionKillCounts[i] or 0) < REGION_MAX_KILLS[i] then
            return false
        end
    end
    return true
end

function Init(quest)
    local S = AssassinAttacksState
    S.Activated              = false
    S.QuestComplete          = false
    S.RewardsGiven           = false
    S.GivenQuestCard         = false
    S.AssassinObjectCount    = 1
    S.RegionOfMostRecentKill = ""
    S.RegionKillCounts       = { 0, 0, 0, 0, 0 }
    S.RegionAssassinActive   = { false, false, false, false, false }
    S.WatchAssassinQueue     = {}
end

function OnPersist(quest, context)
    local S = AssassinAttacksState
    S.AssassinObjectCount    = quest:PersistTransferInt(context, "AssassinObjectCount", S.AssassinObjectCount)
    if S.AssassinObjectCount < 1 or S.AssassinObjectCount > #ASSASSIN_OBJECTS then
        S.AssassinObjectCount = 1
    end
    S.Activated              = quest:PersistTransferBool(context, "Activated", S.Activated)
    S.QuestComplete          = quest:PersistTransferBool(context, "QuestComplete", S.QuestComplete)
    S.RegionOfMostRecentKill = quest:PersistTransferString(context, "RegionOfMostRecentKill", S.RegionOfMostRecentKill)
    S.RewardsGiven           = quest:PersistTransferBool(context, "RewardsGiven", S.RewardsGiven)
    S.GivenQuestCard         = quest:PersistTransferBool(context, "GivenQuestCard", S.GivenQuestCard)
    for i = 1, #LOCATION_NAMES do
        S.RegionKillCounts[i] = quest:PersistTransferInt(context, "RegionKillCount_" .. i, S.RegionKillCounts[i] or 0)
    end
end

function WatchForQuestComplete(quest)
    local S = AssassinAttacksState
    while not S.QuestComplete do
        if AllRegionsComplete() then
            S.QuestComplete = true
            break
        end
        if not quest:NewScriptFrame() then return end
    end

    local activeQuest = quest:GetActiveQuestName()
    quest:SetQuestAsCompleted(activeQuest, false, false, false)

    while not S.RewardsGiven do
        if not quest:NewScriptFrame() then return end
    end

    quest:DeactivateQuestLater("V_AssassinAttacks_Activate", 0)
    quest:DeactivateQuestLater(activeQuest, 0)
end

function WatchForAssassinDead(quest)
    local S = AssassinAttacksState
    local assassin = table.remove(S.WatchAssassinQueue, 1)
    if not assassin or assassin:IsNull() then return end

    local whodunnit = nil
    while true do
        whodunnit = assassin:MsgWhoKilledMe()
        if whodunnit and not whodunnit:IsNull() then
            break
        end
        if not assassin:IsAlive() then
            return
        end
        if not quest:NewScriptFrame() then return end
    end

    if not S.GivenQuestCard then
        quest:GiveHeroQuestCardDirectly("OBJECT_QUEST_CARD_ASSASSIN_ATTACKS", quest:GetActiveQuestName(), true)
        S.GivenQuestCard = true
    end

    local regionName = quest:GetRegionName()
    S.RegionOfMostRecentKill = regionName
    local regionId = S.GetRegionIdForRegion(regionName)
    if regionId then
        S.RegionAssassinActive[regionId] = false
    end

    local killerName = whodunnit:GetName()
    if killerName == "SCRIPT_NAME_HERO" and regionId then
        S.RegionKillCounts[regionId] = (S.RegionKillCounts[regionId] or 0) + 1
        quest:GiveHeroExperience(EXPERIENCE_REWARD)
    end
end

function Main(quest)
    quest:AddEntityBinding("M_AssassinTrigger",   "AssassinAttacks/Entities/M_AssassinTrigger")
    quest:AddEntityBinding("AttackingAssassin",   "AssassinAttacks/Entities/AttackingAssassin")
    quest:AddEntityBinding("ChestHidingAssassin", "AssassinAttacks/Entities/ChestHidingAssassin")
    quest:AddEntityBinding("AssassinChest",       "AssassinAttacks/Entities/AssassinChest")
    quest:FinalizeEntityBindings()

    quest:CreateThread("WatchForQuestComplete")

    while true do
        local loaded = quest:MsgOnRegionLoaded()
        local regionReady = (type(loaded) == "string" and loaded ~= "")
        if quest:GetHeroRenownLevel() > ACTIVATE_RENOWN_LEVEL
           and regionReady
           and (quest:GetMasterGameState("BreakSiegeFinished") or quest:IsQuestCompleted("Q_BreakSiege")) then
            break
        end
        if not quest:NewScriptFrame() then return end
    end

    local S = AssassinAttacksState
    if not S.Activated then
        quest:ActivateQuest("V_AssassinAttacks_Activate")
        if quest:GetMasterGameState("BanditCampTwinbladeKilled") then
            quest:HeroReceiveMessageFromGuildMaster("TEXT_QST_007_GM_INTRO_EVIL", "", true, true)
        else
            quest:HeroReceiveMessageFromGuildMaster("TEXT_QST_007_GM_INTRO_GOOD", "", true, true)
        end
        S.Activated = true
    end

    while not S.QuestComplete do
        if not quest:NewScriptFrame() then return end
    end

    quest:Pause(REWARD_DELAY)
    quest:HeroReceiveMessageFromGuildMaster("TEXT_QST_007_SUCCESS", "", true, true)
    quest:Pause(REWARD_DELAY)

    local hero = quest:GetHero()
    if not quest:IsObjectInThingsPossession("OBJECT_TREASURE_CLUE_3", hero) then
        quest:GiveHeroObject("OBJECT_TREASURE_CLUE_3", -1, false)
    end
    quest:GiveHeroGold(REWARD_GOLD)
    quest:GiveHeroMorality(MORALITY_REWARD)
    quest:GiveHeroRenownPoints(RENOWN_REWARD)
    S.RewardsGiven = true
end
