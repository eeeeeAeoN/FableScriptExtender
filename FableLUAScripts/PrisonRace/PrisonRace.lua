-- PrisonRace.lua
-- Main quest script for Q_PrisonRace
-- Ported from NScript::CQ_PrisonRaceScript

local HERO_ABILITY_HEAL_LIFE = 14

PrisonRaceState = PrisonRaceState or {}

function PrisonRaceState.Reset()
    local S = PrisonRaceState
    S.HeroWonRace                     = false
    S.RaceStarted                     = false
    S.RaceEnded                       = false
    S.RacerSpeed                      = 0
    S.HeroWaypointIndex               = 0
    S.NearestRaceMarkerDistanceToHero = 1000.0
    S.NearestRaceMarker               = 0
    S.ConversationIndex               = -1
end

function PrisonRaceState.GetQuestName(quest)
    local q = quest:GetActiveQuestName()
    if q and q ~= "" then return q end
    return "Q_PrisonRace"
end

function PrisonRaceState.HitByHero(me)
    if not me or me:IsNull() then return false end
    if me:MsgIsHitBy("SCRIPT_NAME_HERO") then return true end
    if me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
       and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE, "SCRIPT_NAME_HERO") then
        return true
    end
    return false
end

function PrisonRaceState.MakeRacerComment(quest, racer, dialogue)
    local S = PrisonRaceState
    if S.ConversationIndex >= 0 and quest:IsConversationActive(S.ConversationIndex) then
        return false
    end
    if not racer or racer:IsNull() or not racer:IsAlive() then
        return false
    end
    local cid = quest:AddNewConversation(racer, false, false)
    quest:AddLineToConversation(cid, "TEXT_QST_055_RACER_" .. dialogue, racer, nil, false)
    S.ConversationIndex = cid
    return true
end

function Init(quest)
    PrisonRaceState.Reset()
end

local function PlaceHeroBackInCells(quest)
    local raceNum = quest:GetMasterGameState("PrisonRaceNumber") or 0
    quest:SetMasterGameState("PrisonRaceNumber", raceNum + 1)
    quest:DeactivateQuestLater(PrisonRaceState.GetQuestName(quest), 1)
end

function PR_WatchForHeroWinOrLose(quest)
    local S = PrisonRaceState
    while not S.RaceEnded do
        if not quest:NewScriptFrame() then return end
    end

    if S.HeroWonRace then
        quest:SetMasterGameState("PrisonRaceWonByHero", true)
        quest:SetMasterGameState("WasPrisonRaceEverWonByHero", true)
        quest:ActivateQuest("Q_PrisonWardenGame")
        if not quest:NewScriptFrame() then return end
        while quest:IsQuestActive("Q_PrisonWardenGame") do
            if not quest:NewScriptFrame() then return end
        end
        PlaceHeroBackInCells(quest)
    else
        quest:StopOverrideMusic(false)
        PlaceHeroBackInCells(quest)
    end
end

function Main(quest)
    quest:AddEntityBinding("PrisonRaceGuard",            "PrisonRace/Entities/PrisonRaceGuard")
    quest:AddEntityBinding("PrisonRaceWinningPostGuard", "PrisonRace/Entities/PrisonRaceWinningPostGuard")
    quest:AddEntityBinding("PrisonRaceWarden",           "PrisonRace/Entities/PrisonRaceWarden")
    quest:AddEntityBinding("PrisonRacer",                "PrisonRace/Entities/PrisonRacer")
    quest:AddEntityBinding("PrisonRaceStartingGuard",    "PrisonRace/Entities/PrisonRaceStartingGuard")
    quest:AddEntityBinding("WaypointSpeedCheck",         "PrisonRace/Entities/WaypointSpeedCheck")
    quest:FinalizeEntityBindings()

    quest:SetMasterGameState("PrisonRaceWonByHero", false)

    local hero      = quest:GetHero()
    local raceStart = quest:GetThingWithScriptName("PrisonRaceStartHSP")
    if hero and not hero:IsNull() and raceStart and not raceStart:IsNull() and raceStart:IsAlive() then
        quest:EntityTeleportToPosition(hero, raceStart:GetPos(), raceStart:GetAngleXY(), false, false)
    end

    while not quest:IsRegionLoaded("PrisonCourtyard") do
        if not quest:NewScriptFrame() then return end
    end

    quest:CreateThread("PR_WatchForHeroWinOrLose")
end
