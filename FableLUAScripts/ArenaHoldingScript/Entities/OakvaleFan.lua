-- OakvaleFan.lua
-- Ported from NScript::CQ_ArenaHoldingScriptScript::COakvaleFan

ArenaHoldingScriptState = ArenaHoldingScriptState or {
    PlayerAttackedFans   = false,
    FansCanLeaveNow      = false,
    OakvaleInsult        = false,
    ArenaOver            = false,
    InHitCutsceneAlready = false,
}
local S = ArenaHoldingScriptState

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local GROUP_SELECT_NONE          = 0
local ENTITY_MOVE_WALK           = 0
local ENTITY_MOVE_RUN            = 1

local function IsHeroAttacking(me)
    return me:MsgIsHitByHero()
        or (me:MsgIsHitByAnySpecialAbilityFromHero() and not me:MsgIsHitByHealLifeFromHero())
end

local function SpeakLineCutscene(quest, me, textKey)
    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    if quest:GetHealth(me) > 0.0 then
        me:Speak(quest:GetHero(), textKey, GROUP_SELECT_NONE, false, true, false)
    end
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
end

local function MoveToLeavingMarker(quest, me, moveType)
    local marker = quest:GetThingWithScriptName("FanLeavingMarker")
    if marker and not marker:IsNull() then
        me:MoveToPosition(marker:GetPos(), 1.0, moveType, false, true)
    end
end

function Main(quest, me)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() then return end
    end

    local haveFinalChatted = false

    while not S.PlayerAttackedFans and not S.ArenaOver do
        if not quest:NewScriptFrame() then return end

        if IsHeroAttacking(me) then
            S.PlayerAttackedFans = true
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if quest:IsQuestCompleted("Q_Arena") then
                if not haveFinalChatted then
                    SpeakLineCutscene(quest, me, "TEXT_QST_005_V2_FAN_OAKVALE_WELL_DONE")
                    quest:GiveHeroObject("OBJECT_HERO_HELMET_CHAINMAIL", -1, false)
                    quest:RemoveItemFromContainer(me, "OBJECT_HERO_HELMET_CHAINMAIL")
                    haveFinalChatted = true
                else
                    SpeakLineCutscene(quest, me, "TEXT_QST_005_V2_FAN_OAKVALE_WELL_DONE_REPEAT")
                end
            else
                SpeakLineCutscene(quest, me, "TEXT_QST_005_V2_FAN_OAKVALE_INTRO_FIRST")
            end
        end
    end

    if S.PlayerAttackedFans then
        me:ReleaseControl()
        while not S.FansCanLeaveNow do
            if not quest:NewScriptFrame() then return end
        end
        while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not quest:NewScriptFrame() then return end
        end
        MoveToLeavingMarker(quest, me, ENTITY_MOVE_RUN)
        while me:IsPerformingScriptTask() do
            if not quest:NewScriptFrame() then return end
        end
    else
        MoveToLeavingMarker(quest, me, ENTITY_MOVE_WALK)
        while me:IsPerformingScriptTask() do
            if not quest:NewScriptFrame() then return end

            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                me:ClearCommands()
                if haveFinalChatted then
                    SpeakLineCutscene(quest, me, "TEXT_QST_005_V2_FAN_OAKVALE_WELL_DONE_REPEAT")
                else
                    SpeakLineCutscene(quest, me, "TEXT_QST_005_V2_FAN_OAKVALE_WELL_DONE")
                    quest:GiveHeroObject("OBJECT_HERO_HELMET_CHAINMAIL", -1, false)
                    quest:RemoveItemFromContainer(me, "OBJECT_HERO_HELMET_CHAINMAIL")
                    haveFinalChatted = true
                end
                MoveToLeavingMarker(quest, me, ENTITY_MOVE_WALK)
            end

            if IsHeroAttacking(me) then
                me:ClearCommands()
                if not S.InHitCutsceneAlready then
                    S.InHitCutsceneAlready = true
                    SpeakLineCutscene(quest, me, "TEXT_QST_005_V2_FAN_OAKVALE_LEAVING_HIT")
                    S.InHitCutsceneAlready = false
                end
                MoveToLeavingMarker(quest, me, ENTITY_MOVE_RUN)
            end
        end
    end

    me:FadeOutAndKillEntity(true, 1.0, true)
end
