-- EntranceGuard.lua
-- Ported from NScript::CQ_ArenaHoldingScriptScript::CEntranceGuard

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

local IntroDone = false
local DoneArena = false

function Init(quest, me)
    IntroDone = false
    DoneArena = false
end

function OnPersist(quest, me, context)
    IntroDone = quest:PersistTransferBool(context, "IntroDone", IntroDone)
end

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

local function SpeakLine(quest, me, textKey)
    if quest:GetHealth(me) > 0.0 then
        local hero = quest:GetHero()
        me:Speak(hero, textKey, GROUP_SELECT_NONE, false, true, false)
    end
end

local function HasNonSummonedFollower(quest)
    local followers = quest:GetFollowingEntityList(quest:GetHero())
    for _, f in ipairs(followers) do
        if f and not f:IsNull() and not f:IsSummonedCreature() then
            return true
        end
    end
    return false
end

local function HandleTalk(quest, me, isReturn)
    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    local movieActive = true

    if isReturn then
        if quest:IsQuestActive("Q_Arena") then
            SpeakLine(quest, me, "TEXT_QST_005_V2_ENTRANCE_GUARD_RETURN_GREETING")
            local ans = quest:GiveHeroYesNoQuestion(
                "TEXT_QST_005_V2_ENTRANCE_GUARD_QUESTION",
                "TEXT_OBJECT_HERO_ANSWER_YES",
                "TEXT_OBJECT_HERO_ANSWER_NO",
                ""
            )
            if ans < 0 then
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                return false
            end
            if ans == 1 then
                if HasNonSummonedFollower(quest) then
                    SpeakLine(quest, me, "TEXT_QST_005_V2_ENTRANCE_GUARD_NO_FOLLOWERS")
                    FaceGuardStareMarker(quest, me)
                else
                    SpeakLine(quest, me, "TEXT_QST_005_V2_ENTRANCE_GUARD_COME_IN")
                    quest:FadeScreenOutUntilNextCallToFadeScreenIn(0.5, 0.5)
                    if not quest:Pause(0.5) then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        return false
                    end
                    quest:KickOffQuestStartScreen("Q_Arena", true, false)
                    if not quest:Pause(1.0) then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        return false
                    end
                    quest:EndMovieSequence()
                    movieActive = false
                    local entrance = quest:GetThingWithScriptName("ARENA_HallOfHeroesEntrance")
                    if entrance and not entrance:IsNull() then
                        quest:EntityTeleportToThing(quest:GetHero(), entrance)
                    end
                end
            else
                SpeakLine(quest, me, "TEXT_QST_005_V2_ENTRANCE_GUARD_RETURN")
                FaceGuardStareMarker(quest, me)
            end
        elseif quest:IsQuestCompleted("Q_Arena") then
            SpeakLine(quest, me, "TEXT_QST_005_V2_ENTRANCE_GUARD_RETURN_WELL_DONE")
            FaceGuardStareMarker(quest, me)
        elseif quest:GetMasterGameState("WhiteBalverineFinished") then
            SpeakLine(quest, me, "TEXT_QST_005_V2_ENTRANCE_GUARD_RETURN_NEED_QUEST")
            FaceGuardStareMarker(quest, me)
        else
            SpeakLine(quest, me, "TEXT_QST_005_V2_ENTRANCE_GUARD_RETURN_NEED_MORE")
            FaceGuardStareMarker(quest, me)
        end
    else
        SpeakLine(quest, me, "TEXT_QST_005_V2_ENTRANCE_GUARD_MAIN_GREETING")
        if quest:IsQuestActive("Q_Arena") then
            SpeakLine(quest, me, "TEXT_QST_005_V2_ENTRANCE_GUARD_MAIN_ENTRY")
            local ans = quest:GiveHeroYesNoQuestion(
                "TEXT_QST_005_V2_ENTRANCE_GUARD_QUESTION",
                "TEXT_OBJECT_HERO_ANSWER_YES",
                "TEXT_OBJECT_HERO_ANSWER_NO",
                ""
            )
            if ans < 0 then
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                return false
            end
            if ans == 1 then
                if HasNonSummonedFollower(quest) then
                    SpeakLine(quest, me, "TEXT_QST_005_V2_ENTRANCE_GUARD_NO_FOLLOWERS")
                    FaceGuardStareMarker(quest, me)
                else
                    SpeakLine(quest, me, "TEXT_QST_005_V2_ENTRANCE_GUARD_COME_IN")
                    quest:FadeScreenOutUntilNextCallToFadeScreenIn(0.5, 0.5)
                    if not quest:Pause(0.5) then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        return false
                    end
                    quest:KickOffQuestStartScreen("Q_Arena", true, false)
                    if not quest:Pause(1.0) then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        return false
                    end
                    quest:EndMovieSequence()
                    movieActive = false
                    local entrance = quest:GetThingWithScriptName("ARENA_HallOfHeroesEntrance")
                    if entrance and not entrance:IsNull() then
                        quest:EntityTeleportToThing(quest:GetHero(), entrance)
                    end
                end
            else
                SpeakLine(quest, me, "TEXT_QST_005_V2_ENTRANCE_GUARD_RETURN")
                FaceGuardStareMarker(quest, me)
            end
        elseif quest:IsQuestCompleted("Q_Arena") then
            SpeakLine(quest, me, "TEXT_QST_005_V2_ENTRANCE_GUARD_WELL_DONE")
            FaceGuardStareMarker(quest, me)
        elseif quest:GetMasterGameState("WhiteBalverineFinished") then
            SpeakLine(quest, me, "TEXT_QST_005_V2_ENTRANCE_GUARD_NEED_QUEST")
            FaceGuardStareMarker(quest, me)
        else
            SpeakLine(quest, me, "TEXT_QST_005_V2_ENTRANCE_GUARD_NEED_MORE")
            FaceGuardStareMarker(quest, me)
        end
        IntroDone = true
    end

    quest:PauseAllNonScriptedEntities(false)
    if movieActive then
        quest:EndMovieSequence()
    end
    return true
end

local function HandleHit(quest, me, afterIntro)
    if S.InHitCutsceneAlready then return end
    S.InHitCutsceneAlready = true
    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    SpeakLine(quest, me, "TEXT_QST_005_V2_ENTRANCE_GUARD_ATTACKED")
    if afterIntro then
        quest:CameraDefault()
        quest:ModifyThingHealth(me, 100.0, false)
    else
        quest:ModifyThingHealth(me, 10000.0, false)
        quest:EntitySetThingAsAllyOfThing(me, quest:GetHero())
    end
    FaceGuardStareMarker(quest, me)
    S.InHitCutsceneAlready = false
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
end

function Main(quest, me)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() then return end
    end

    quest:SetThingHasInformation(me, true)
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:SetIsPushableByHero(me, false)
    FaceGuardStareMarker(quest, me)

    while not IntroDone do
        if not quest:NewScriptFrame() then return end
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if not HandleTalk(quest, me, false) then return end
        elseif IsHeroAttacking(me) then
            HandleHit(quest, me, false)
        end
    end

    while true do
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if not HandleTalk(quest, me, true) then return end
        elseif IsHeroAttacking(me) then
            HandleHit(quest, me, true)
        end

        if not DoneArena and quest:IsQuestCompleted("Q_Arena") then
            quest:ClearThingHasInformation(me)
            quest:MiniMapRemoveMarker(me)
            DoneArena = true
        end

        if not quest:NewScriptFrame() then return end
    end
end
