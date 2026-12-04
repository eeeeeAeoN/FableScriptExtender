-- ArenaCellExitGuard.lua
-- Entity script for ArenaCellExitGuard in Q_Arena
-- Ported from NScript::CQ_ArenaScript::CArenaCellExitGuard

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local GROUP_SELECT_NONE          = 0
local ENTITY_MOVE_WALK           = 0

local EarlyTalk = false

local function SpeakWait(quest, me, hero, key)
    me:Speak(hero, key, GROUP_SELECT_NONE, false, true, false)
    while me:IsPerformingScriptTask() do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return false end
    end
    return true
end

function Main(quest, me)
    local S = ArenaState
    if not me:IsAlive() then return end

    quest:EntitySetInFaction(me, "FACTION_HERO")
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
    quest:SetThingHasInformation(me, false, true, false)
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)

    local marker = quest:GetThingWithScriptName("CellExitMarker")

    while true do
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
                quest:StartMovieSequence("")
                quest:PauseAllNonScriptedEntities(true)

                if not EarlyTalk then
                    SpeakWait(quest, me, hero, "TEXT_QST_005_V2_ARENA_EXIT_CELL_GUARD_FIRST")
                    if S.ArenaState == 3 then
                        SpeakWait(quest, me, hero, "TEXT_QST_005_V2_ARENA_EXIT_CELL_GUARD_FIRST_EXTRA")
                    end
                    EarlyTalk = true
                else
                    SpeakWait(quest, me, hero, "TEXT_QST_005_V2_ARENA_EXIT_CELL_GUARD_SECOND")
                end

                local ans = quest:GiveHeroYesNoQuestion(
                    "TEXT_QST_005_V2_ARENA_EXIT_ARENA_QUESTION",
                    "TEXT_OBJECT_HERO_ANSWER_YES",
                    "TEXT_OBJECT_HERO_ANSWER_NO",
                    ""
                )

                if ans == 1 then
                    SpeakWait(quest, me, hero, "TEXT_QST_005_V2_ARENA_EXIT_CELL_GUARD_STAYING")
                elseif ans == 0 then
                    SpeakWait(quest, me, hero, "TEXT_QST_005_V2_ARENA_EXIT_CELL_GUARD_LEAVING")
                    quest:SetQuestAsFailed(S.GetQuestName(quest), true, "", true)
                    S.MissionFailed = true
                end

                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            end

            if S.HitByHero(me) then
                S.HandleCellsNPCHit(quest, me, hero, "TEXT_QST_005_V2_ARENA_EXIT_CELL_GUARD_ATTACKED", true)
            end
        end

        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end
end
