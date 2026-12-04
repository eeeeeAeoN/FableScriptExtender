-- PrisonWardenGame.lua
-- Main quest script for Q_PrisonWardenGame
-- Ported from NScript::CQ_PrisonWardenGameScript

local HERO_ABILITY_HEAL_LIFE = 14

PrisonWardenGameState = PrisonWardenGameState or {}

function PrisonWardenGameState.Reset()
    local S = PrisonWardenGameState
    S.SecretDiaryOpened     = false
    S.HeroHasSecretDiaryKey = false
    S.BookOpened            = 0
    S.SThingBookOpened      = nil
end

function PrisonWardenGameState.GetQuestName(quest)
    local q = quest:GetActiveQuestName()
    if q and q ~= "" then return q end
    return "Q_PrisonWardenGame"
end

function PrisonWardenGameState.HitByHero(me)
    if not me or me:IsNull() then return false end
    if me:MsgIsHitBy("SCRIPT_NAME_HERO") then return true end
    if me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
       and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE, "SCRIPT_NAME_HERO") then
        return true
    end
    return false
end

function Init(quest)
    PrisonWardenGameState.Reset()
end

function PWG_WardenKeyMiniGame(quest)
    local S       = PrisonWardenGameState
    local keyRack = quest:GetThingWithScriptName("PrisonCellKeyRack")
    if not keyRack or keyRack:IsNull() or not keyRack:IsAlive() then return end

    local fx = quest:CreateEffectAtPos("SPARKLES_SMALL", keyRack:GetPos(), 0.0, false, false)

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if quest:IsDistanceBetweenThingsOver(hero, keyRack, 3.0) then
                quest:EntitySetTargetable(keyRack, false)
            else
                quest:EntitySetTargetable(keyRack, true)
            end
        end
        if keyRack:MsgIsUsedByHero() then
            break
        end
        if not keyRack:IsAlive() or not quest:NewScriptFrame() then return end
    end

    S.HeroHasSecretDiaryKey = true
    quest:EntitySetTargetable(keyRack, false)

    local raceNum = quest:GetMasterGameState("PrisonRaceNumber") or 0
    if raceNum % 2 ~= 0 then
        quest:DisplayGameInfo("TEXT_QST_055_DIARY_CODE_NUMBER_YEAR_ONE")
    else
        quest:DisplayGameInfo("TEXT_QST_055_DIARY_CODE_NUMBER_YEAR_TWO")
    end

    while not quest:MsgIsGameInfoClickedPast() do
        if not quest:NewScriptFrame() then return end
    end

    if fx and not fx:IsNull() and fx:IsAlive() then
        quest:RemoveThing(fx, false, true)
    end
end

function Main(quest)
    quest:AddEntityBinding("PrisonWarden",      "PrisonWardenGame/Entities/PrisonWarden")
    quest:AddEntityBinding("SecretBook",        "PrisonWardenGame/Entities/SecretBook")
    quest:AddEntityBinding("ExitWardensOffice", "PrisonWardenGame/Entities/ExitWardensOffice")
    quest:AddEntityBinding("DoNotTarget",       "PrisonWardenGame/Entities/DoNotTarget")
    quest:FinalizeEntityBindings()

    local hero        = quest:GetHero()
    local startMarker = quest:GetThingWithScriptName("WardensOfficeStart")
    if hero and not hero:IsNull() and startMarker and not startMarker:IsNull() and startMarker:IsAlive() then
        quest:EntityTeleportToThing(hero, startMarker)
        quest:EntitySetFacingAngle(hero, startMarker:GetAngleXY(), true)
    end

    while not quest:IsRegionLoaded("PrisonOffice") do
        if not quest:NewScriptFrame() then return end
    end

    quest:CreateThread("PWG_WardenKeyMiniGame")
end
