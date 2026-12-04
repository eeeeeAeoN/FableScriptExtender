-- EntranceGuard2.lua
-- Ported from NScript::CQ_ArenaHoldingScriptScript::CEntranceGuard2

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

local function FaceGuardStareMarker(quest, me)
    local marker = quest:GetThingWithScriptName("GuardStareMarker")
    if marker and not marker:IsNull() then
        quest:EntitySetFacingAngleTowardsThing(me, marker, false)
    end
end

local function IsHeroAttacking(me)
    return me:MsgIsHitByHero()
        or (me:MsgIsHitByAnySpecialAbilityFromHero() and not me:MsgIsHitByHealLifeFromHero())
end

local function SpeakInCutscene(quest, me, textKey)
    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    if quest:GetHealth(me) > 0.0 then
        me:Speak(quest:GetHero(), textKey, GROUP_SELECT_NONE, false, true, false)
    end
    FaceGuardStareMarker(quest, me)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
end

function Main(quest, me)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() then return end
    end

    quest:EntitySetInFaction(me, "FACTION_HERO")
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:SetIsPushableByHero(me, false)
    FaceGuardStareMarker(quest, me)

    local haveChatted = false

    while true do
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if quest:IsQuestCompleted("Q_Arena") then
                SpeakInCutscene(quest, me, "TEXT_QST_005_V2_ENTRANCE_GUARD2_RETURN_WELL_DONE")
            elseif haveChatted then
                SpeakInCutscene(quest, me, "TEXT_QST_005_V2_ENTRANCE_GUARD2_GREETING_AGAIN")
            else
                SpeakInCutscene(quest, me, "TEXT_QST_005_V2_ENTRANCE_GUARD2_GREETING")
                haveChatted = true
            end
        elseif IsHeroAttacking(me) and not S.InHitCutsceneAlready then
            S.InHitCutsceneAlready = true
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            if quest:GetHealth(me) > 0.0 then
                me:Speak(quest:GetHero(), "TEXT_QST_005_V2_ENTRANCE_GUARD2_ATTACKED", GROUP_SELECT_NONE, false, true, false)
            end
            FaceGuardStareMarker(quest, me)
            quest:CameraDefault()
            quest:ModifyThingHealth(me, 100.0, false)
            S.InHitCutsceneAlready = false
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end

        if not quest:NewScriptFrame() then return end
    end
end
