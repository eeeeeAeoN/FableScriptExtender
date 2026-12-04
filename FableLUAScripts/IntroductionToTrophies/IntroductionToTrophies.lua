-- IntroductionToTrophies.lua
-- Main quest script for V_IntroductionToTrophies
-- Port of NScript::CV_IntroductionToTrophiesScript

Quest = nil

local QUEST_NAME = "V_IntroductionToTrophies"

-- BriarRoseOpinion enum
local BRIAR_ROSE_OPINION_LOUD   = 0
local BRIAR_ROSE_OPINION_MEDIUM = 1
local BRIAR_ROSE_OPINION_QUIET  = 2

-- Crime / opinion enums
local CRIME_ASSAULT              = 7
local OPINION_POST_DEED_TYPE_ALL = 7

-- Constants from main.def
local TROPHIES_INSIDE_TAVERN_TIMER         = 10
local TROPHIES_HIT_COUNT_FOR_BRIAR_ATTACK  = 0

function Init(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Init()")

    Quest:SetStateBool("DoneBriarIntroSpeech", false)
    Quest:SetStateBool("DoneBriarTrophySpeech", false)
    Quest:SetStateBool("AttackedByHero", false)
    Quest:SetStateBool("DoneApproachMessage1", false)
    Quest:SetStateBool("DoneApproachMessage2", false)
    Quest:SetStateBool("AttackSpeechComplete", false)
    Quest:SetStateBool("HitWarningComplete", true)
    Quest:SetStateBool("InsideTavern", false)
    Quest:SetStateBool("CutsceneStarted", false)
    Quest:SetStateBool("OpinionTimerReset", false)
    Quest:SetStateBool("OutsideTavernTimerReset", false)
    Quest:SetStateBool("QuestComplete", false)

    Quest:SetStateInt("HitByHeroCount", 0)
    Quest:SetStateInt("OpinionCurrent", BRIAR_ROSE_OPINION_LOUD)
    Quest:SetStateInt("OpinionRequired", BRIAR_ROSE_OPINION_LOUD)

    local opinionTimer = Quest:RegisterTimer()
    Quest:SetTimer(opinionTimer, 0)
    Quest:SetStateInt("OpinionTimer", opinionTimer)
end

function OnPersist(questObject, context)
    Quest = questObject

    local boolKeys = {
        "DoneBriarIntroSpeech",
        "DoneBriarTrophySpeech",
        "AttackedByHero",
        "DoneApproachMessage1",
        "DoneApproachMessage2",
        "AttackSpeechComplete",
        "InsideTavern",
        "OpinionTimerReset",
        "OutsideTavernTimerReset",
        "QuestComplete",
    }
    for _, key in ipairs(boolKeys) do
        local val = Quest:GetStateBool(key) or false
        val = Quest:PersistTransferBool(context, key, val)
        Quest:SetStateBool(key, val)
    end

    local intKeys = {
        "HitByHeroCount",
        "OpinionCurrent",
        "OpinionRequired",
    }
    for _, key in ipairs(intKeys) do
        local val = Quest:GetStateInt(key) or 0
        val = Quest:PersistTransferInt(context, key, val)
        Quest:SetStateInt(key, val)
    end
end

function Main(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Main()")

    Quest:AddEntityBinding("BriarRose",            "IntroductionToTrophies/Entities/BriarRose")
    Quest:AddEntityBinding("TrophiesIntroWatcher", "IntroductionToTrophies/Entities/TrophiesIntroWatcher")
    Quest:AddEntityBinding("TrophiesBriarTrophy",   "IntroductionToTrophies/Entities/TrophiesBriarTrophy")
    Quest:AddEntityBinding("TrophiesIntroTable",   "IntroductionToTrophies/Entities/TrophiesIntroTable")
    Quest:FinalizeEntityBindings()

    Quest:CreateThread("WatchForInsideTavern")
    Quest:CreateThread("WatchForCrowdVolume")
    Quest:CreateThread("WatchForQuestComplete")

    while not Quest:GetStateBool("QuestComplete") do
        if not Quest:NewScriptFrame() then return end
    end

    Quest:ActivateQuest("V_TalentlessBard")

    local activeQuest = Quest:GetActiveQuestName()
    if activeQuest == "" then
        activeQuest = QUEST_NAME
    end
    Quest:DeactivateQuestLater(activeQuest, 0)
end

function WatchForQuestComplete(questObject)
    Quest = questObject

    while true do
        local ready = Quest:GetStateBool("DoneBriarTrophySpeech") or Quest:GetStateBool("AttackedByHero")
        if ready and Quest:MsgOnRegionLoaded() then
            Quest:SetStateBool("QuestComplete", true)
            return
        end
        if not Quest:NewScriptFrame() then return end
    end
end

function WatchForCrowdVolume(questObject)
    Quest = questObject

    local opinionTimer = Quest:GetStateInt("OpinionTimer")
    if not opinionTimer or opinionTimer < 0 then
        opinionTimer = Quest:RegisterTimer()
        Quest:SetTimer(opinionTimer, 0)
        Quest:SetStateInt("OpinionTimer", opinionTimer)
    end

    while Quest:NewScriptFrame() do
        local opinionCurrent = Quest:GetStateInt("OpinionCurrent") or BRIAR_ROSE_OPINION_LOUD
        local opinionRequired = Quest:GetStateInt("OpinionRequired") or BRIAR_ROSE_OPINION_LOUD

        if opinionCurrent == opinionRequired then
            if opinionCurrent == BRIAR_ROSE_OPINION_LOUD then
                if Quest:GetStateBool("InsideTavern") then
                    if not Quest:GetStateBool("OpinionTimerReset") then
                        Quest:SetTimer(opinionTimer, TROPHIES_INSIDE_TAVERN_TIMER)
                        Quest:SetStateBool("OpinionTimerReset", true)
                    end
                else
                    Quest:SetTimer(opinionTimer, TROPHIES_INSIDE_TAVERN_TIMER)
                end

                if (Quest:GetTimer(opinionTimer) or 0) <= 0 and Quest:GetStateBool("OpinionTimerReset") then
                    Quest:SetStateInt("OpinionRequired", BRIAR_ROSE_OPINION_MEDIUM)
                    Quest:SetStateBool("OpinionTimerReset", false)
                end
            elseif opinionCurrent == BRIAR_ROSE_OPINION_MEDIUM then
                if Quest:GetStateBool("InsideTavern") then
                    if not Quest:GetStateBool("OpinionTimerReset") then
                        Quest:SetTimer(opinionTimer, TROPHIES_INSIDE_TAVERN_TIMER)
                        Quest:SetStateBool("OpinionTimerReset", true)
                    end
                else
                    Quest:SetTimer(opinionTimer, TROPHIES_INSIDE_TAVERN_TIMER)
                end

                if (Quest:GetTimer(opinionTimer) or 0) <= 0 and Quest:GetStateBool("OpinionTimerReset") then
                    Quest:SetStateInt("OpinionRequired", BRIAR_ROSE_OPINION_QUIET)
                    Quest:SetStateBool("OpinionTimerReset", false)
                end
            elseif opinionCurrent == BRIAR_ROSE_OPINION_QUIET then
                while not Quest:MsgOnRegionLoaded() do
                    if not Quest:NewScriptFrame() then return end
                end
                Quest:SetStateInt("OpinionRequired", BRIAR_ROSE_OPINION_LOUD)
            end
        end
    end
end

function WatchForInsideTavern(questObject)
    Quest = questObject

    while true do
        local hero = Quest:GetHero()
        if hero and not hero:IsNull() and Quest:IsAlive(hero) then
            local building = Quest:EntityGetStandingInsideBuilding(hero)
            local inside = Quest:GetStateBool("InsideTavern")
            local inSlumInn = (not inside) and building and not building:IsNull()
                and (building:GetDefName() == "BUILDING_BS_SLUM_INN_01")

            if inSlumInn then
                Quest:SetStateBool("InsideTavern", true)
            elseif inside and (not building or building:IsNull()) then
                Quest:SetStateBool("InsideTavern", false)

                local briarRose = Quest:GetThingWithScriptName("BriarRose")
                local briarWatcher = Quest:GetRandomThingWithScriptName("TrophiesIntroWatcher")
                if briarRose and not briarRose:IsNull() and Quest:IsAlive(briarRose)
                    and briarWatcher and not briarWatcher:IsNull() and Quest:IsAlive(briarWatcher) then
                    if not Quest:NewScriptFrame() then return end
                    if not Quest:NewScriptFrame() then return end
                    Quest:EntitySetFacingAngleTowardsThing(briarRose, briarWatcher, false)
                    if not Quest:NewScriptFrame() then return end
                    if not Quest:NewScriptFrame() then return end
                end
            end
        end

        if not Quest:NewScriptFrame() then return end
    end
end

function WatchForAttack(questObject)
    Quest = questObject

    local briar = Quest:GetThingWithScriptName("BriarRose")
    while briar and not briar:IsNull() and Quest:IsAlive(briar) do
        local hit = briar:MsgIsHitBy("SCRIPT_NAME_HERO")
            or briar:MsgIsHitByAnyAggressiveSpecialAbilityFrom("SCRIPT_NAME_HERO")

        if hit and (Quest:GetHealth(briar) or 0.0) > 0.0001 then
            local count = (Quest:GetStateInt("HitByHeroCount") or 0) + 1
            Quest:SetStateInt("HitByHeroCount", count)
            Quest:SetStateBool("HitWarningComplete", false)

            local hero = Quest:GetHero()
            if hero and not hero:IsNull() then
                local village = Quest:GetNearestWithDefName(hero, "VILLAGE_BOWERSTONE_SLUMS")
                if village and not village:IsNull() then
                    Quest:AddCrimeCommitted(village, CRIME_ASSAULT, false, nil, nil, OPINION_POST_DEED_TYPE_ALL)
                end
            end

            if count >= TROPHIES_HIT_COUNT_FOR_BRIAR_ATTACK and not Quest:GetStateBool("AttackedByHero") then
                Quest:SetStateBool("AttackedByHero", true)
            end
        end

        if not Quest:NewScriptFrame() then return end
        briar = Quest:GetThingWithScriptName("BriarRose")
    end
end
