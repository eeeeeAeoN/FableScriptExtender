-- ArenaCellDoorGuard.lua
-- Entity script for ArenaCellDoorGuard (right door guard) in Q_Arena
-- Ported from NScript::CQ_ArenaScript::CArenaCellDoorGuard

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local GROUP_SELECT_NONE          = 0
local ENTITY_MOVE_WALK           = 0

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

local ROUND_BANTER = {
    [0] = { "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD_YES_ROUND0", "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD2_YES_ROUND0" },
    [1] = { "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD_YES_ROUND1", "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD2_YES_ROUND1", extraSelf = "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD_YES_ROUND1_SECOND" },
    [2] = { "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD_YES_ROUND2", "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD2_YES_ROUND2" },
    [3] = { "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD_YES_ROUND3", "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD2_YES_ROUND3" },
    [4] = { "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD_YES_ROUND4", "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD2_YES_ROUND4" },
    [5] = { "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD_YES_ROUND5", "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD2_YES_ROUND5" },
    [6] = { "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD_YES_ROUND6", "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD2_YES_ROUND6" },
    [7] = { "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD_YES_ROUND7", "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD2_YES_ROUND7", extraBert = { "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD_YES_ROUND7_SECOND", "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD2_YES_ROUND7_SECOND" } },
}

local function SpeakWait(quest, speaker, target, key)
    if not speaker or speaker:IsNull() or not speaker:IsAlive() then return end
    if not target or target:IsNull() then return end
    speaker:Speak(target, key, GROUP_SELECT_NONE, false, true, false)
    while speaker:IsPerformingScriptTask() do
        if not speaker:IsAlive() or not quest:NewScriptFrame() then return end
    end
end

local function EnterArenaSequence(quest, me, hero, banter)
    local S = ArenaState
    S.NeedBertForSpeech = true
    local bert = quest:GetThingWithScriptName("ArenaCellDoorGuard2")
    if bert and not bert:IsNull() and bert:IsAlive() then
        while not bert:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not bert:IsAlive() or not quest:NewScriptFrame(me) then break end
        end
    end

    if bert and not bert:IsNull() and bert:IsAlive() then
        SpeakWait(quest, me, bert, banter[1])
        SpeakWait(quest, bert, me, banter[2])
        if banter.extraSelf then
            SpeakWait(quest, me, hero, banter.extraSelf)
        end
        if banter.extraBert then
            SpeakWait(quest, me, bert, banter.extraBert[1])
            SpeakWait(quest, bert, hero, banter.extraBert[2])
        end
    else
        SpeakWait(quest, me, hero, banter[1])
    end

    quest:FadeScreenOut(0.5, 0.5)
    quest:Pause(0.5)
    S.ArenaState = 6

    if S.CellsVillage and not S.CellsVillage:IsNull() then
        quest:ClearHeroEnemyOfGuards(S.CellsVillage)
    end
    if bert and not bert:IsNull() and bert:IsAlive() then
        bert:ReleaseControl()
    end
    S.NeedBertForSpeech = false
end

function Main(quest, me)
    local S = ArenaState
    if not me:IsAlive() then return end

    quest:EntitySetOpinionReactionsEnabled(me, false)
    quest:EntitySetInFaction(me, "FACTION_HERO")
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
    quest:SetThingHasInformation(me, false, true, false)

    local marker = quest:GetThingWithScriptName("GuardingDoorMarkerRight")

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

                if S.ArenaState == 3 then
                    if not EarlyTalk then
                        SpeakWait(quest, me, hero, "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD_EARLY_FIRST")
                        EarlyTalk = true
                    else
                        SpeakWait(quest, me, hero, "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD_EARLY_SECOND")
                    end
                elseif S.ArenaState == 5 and not ChamTalk then
                    SpeakWait(quest, me, hero, "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD_LATE_QUESTION")
                    local ans = quest:GiveHeroYesNoQuestion(
                        "TEXT_QST_005_V2_ARENA_ENTER_ARENA_QUESTION",
                        "TEXT_OBJECT_HERO_ANSWER_YES",
                        "TEXT_OBJECT_HERO_ANSWER_NO",
                        ""
                    )
                    if ans == 1 then
                        EnterArenaSequence(quest, me, hero, ROUND_BANTER[0])
                    else
                        SpeakWait(quest, me, hero, "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD_NO")
                    end
                    ChamTalk = true
                else
                    SpeakWait(quest, me, hero, "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD_SECOND_QUESTION")
                    local ans = quest:GiveHeroYesNoQuestion(
                        "TEXT_QST_005_V2_ARENA_ENTER_ARENA_QUESTION",
                        "TEXT_OBJECT_HERO_ANSWER_YES",
                        "TEXT_OBJECT_HERO_ANSWER_NO",
                        ""
                    )
                    if ans == 1 then
                        local banter = ROUND_BANTER[S.ArenaRound] or ROUND_BANTER[0]
                        EnterArenaSequence(quest, me, hero, banter)
                    else
                        SpeakWait(quest, me, hero, "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD_ANOTHER_REFUSAL")
                    end
                end

                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            end

            if S.HitByHero(me) then
                S.HandleCellsNPCHit(quest, me, hero, "TEXT_QST_005_V2_ARENA_MAIN_CELL_GUARD_ATTACKED", true)
            end
        end

        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end
end
