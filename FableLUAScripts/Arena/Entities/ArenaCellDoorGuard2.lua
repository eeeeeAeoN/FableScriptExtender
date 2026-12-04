-- ArenaCellDoorGuard2.lua
-- Entity script for ArenaCellDoorGuard2 (left door guard, "Bert") in Q_Arena
-- Ported from NScript::CQ_ArenaScript::CArenaCellDoorGuard2

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local GROUP_SELECT_NONE          = 0
local ENTITY_MOVE_WALK           = 0
local ENTITY_MOVE_RUN            = 1

local EarlyTalk = false
local ChamTalk  = false

function OnPersist(quest, me, context)
    EarlyTalk = quest:PersistTransferBool(context, "EarlyTalk", EarlyTalk)
    ChamTalk  = quest:PersistTransferBool(context, "ChamTalk", ChamTalk)
end

function Init(quest, me)
    EarlyTalk = false
    ChamTalk  = false
    quest:EntitySetAllStategroupsEnabled(me, false)
    quest:EntitySetCombatEnabled(me, false)
end

local function SpeakWait(quest, me, hero, key)
    quest:StartMovieSequence("")
    quest:PauseAllNonScriptedEntities(true)
    me:Speak(hero, key, GROUP_SELECT_NONE, false, true, false)
    while me:IsPerformingScriptTask() do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then break end
    end
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
end

function Main(quest, me)
    local S = ArenaState
    if not me:IsAlive() then return end

    S.CellsVillage = quest:GetNearestWithDefName(me, "VILLAGE_ARENA_CELLS")
    quest:EntitySetOpinionReactionsEnabled(me, false)
    quest:EntitySetInFaction(me, "FACTION_HERO")
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)

    while S.ArenaState == 2 do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local marker = quest:GetThingWithScriptName("GuardingDoorMarkerLeft")

    while true do
        if S.ArenaState == 4 then
            if S.CellsVillage and not S.CellsVillage:IsNull() then
                quest:ClearHeroEnemyOfGuards(S.CellsVillage)
            end
            me:ReleaseControl()
            while S.ArenaState == 4 do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end
            if marker and not marker:IsNull() and marker:IsAlive() then
                me:MoveToPosition(marker:GetPos(), 0.0, ENTITY_MOVE_RUN, false, true)
                while me:IsPerformingScriptTask() do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then
                        me:ReleaseControl()
                        return
                    end
                end
            end
        elseif S.NeedBertForSpeech then
            me:ReleaseControl()
            while S.NeedBertForSpeech do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end
        end

        if marker and not marker:IsNull() and marker:IsAlive() then
            if quest:IsDistanceBetweenThingsOver(me, marker, 1.0) and not me:IsPerformingScriptTask() then
                me:MoveToPosition(marker:GetPos(), 0.0, ENTITY_MOVE_WALK, false, true)
            elseif not me:IsPerformingScriptTask() then
                quest:EntitySetFacingAngle(me, marker:GetAngleXY())
            end
        end

        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if me:IsTalkedToByHero() then
                local line
                if S.ArenaState == 3 and not EarlyTalk then
                    line = "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD2_EARLY_FIRST"
                    EarlyTalk = true
                elseif S.ArenaState == 5 and not ChamTalk then
                    line = "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD2_LATE"
                    ChamTalk = true
                else
                    line = "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD2_VERY_LATE"
                end
                SpeakWait(quest, me, hero, line)
            end

            if S.HitByHero(me) then
                S.HandleCellsNPCHit(quest, me, hero, "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD2_ATTACKED", true)
            end
        end

        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end
end
