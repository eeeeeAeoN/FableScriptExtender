-- VictimsFatherGuard.lua
-- Entity script for VictimsFatherGuard in Q_RansomVictim
-- Ported from NScript::CQ_RansomVictimScript::CVictimsFatherGuard

local SCRIPT_AI_PRIORITY_HIGHEST    = 5
local GROUP_SELECT_NONE             = 0
local GROUP_SELECT_RANDOM_NO_REPEAT = 2
local CUTSCENE_BEHAVIOUR_PAUSED     = 1
local CUTSCENE_BEHAVIOUR_NOT_PAUSED = 2

local TimesHit = 0

function Init(quest, me)
    TimesHit = 0
    me:SetIsPushableByHero(false)
end

local function SpeakAndWait(quest, me, hero, key, selectMode)
    me:Speak(hero, key, selectMode, false, true, false)
    while me:IsPerformingScriptTask() do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return false end
    end
    return true
end

local function GetHitKey(hitCount)
    if hitCount == 1 then return "TEXT_QST_B06_CHIEFSGUARD_ON_HIT_10" end
    if hitCount == 2 then return "TEXT_QST_B06_CHIEFSGUARD_ON_HIT_20" end
    return "TEXT_QST_B06_CHIEFSGUARD_ON_HIT_30"
end

function Main(quest, me)
    local S = RansomVictimState
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
    S.seh_Guard = me

    local hero = quest:GetHero()

    -- Phase 1: Protecting Chief before ExtraAssistanceGiven
    while not S.ExtraAssistanceGiven do
        hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if me:IsTalkedToByHero() then
                quest:StartMovieSequence("")
                quest:PauseAllNonScriptedEntities(true)
                SpeakAndWait(quest, me, hero, "TEXT_QST_B06_CHIEFSGUARD_PROTECTING_CHIEF", GROUP_SELECT_RANDOM_NO_REPEAT)
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            end

            if S.HitByHero(me) then
                TimesHit = TimesHit + 1
                local key = GetHitKey(TimesHit)
                quest:StartMovieSequence("")
                quest:PauseAllNonScriptedEntities(true)
                SpeakAndWait(quest, me, hero, key, GROUP_SELECT_NONE)
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()

                if TimesHit >= 3 then
                    quest:EntityUnsetThingAsAllyOfThing(me, hero)
                    quest:EntityUnsetThingAsAllyOfThing(hero, me)
                    quest:GiveThingBestEnemyTarget(me, hero)
                    me:ReleaseControl()
                    while quest:NewScriptFrame(me) do end
                    return
                else
                    quest:EntitySetThingAsAllyOfThing(me, hero)
                    quest:EntitySetThingAsAllyOfThing(hero, me)
                end
            end

            if S.HitChief > 2 then
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, "TEXT_QST_B06_CHIEFSGUARD_HIT_CHIEF_THIRD_TIME_10", me, hero, false)
                quest:EntityUnsetThingAsAllyOfThing(me, hero)
                quest:EntityUnsetThingAsAllyOfThing(hero, me)
                quest:GiveThingBestEnemyTarget(me, hero)
                me:ReleaseControl()
                while quest:NewScriptFrame(me) do end
                return
            end
        end

        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    -- Phase 2: Following Hero
    hero = quest:GetHero()
    quest:MiniMapAddMarker(me, "HUD_ORB_GREEN_SMALL")
    quest:DisplayQuestInfo(true)
    quest:AddQuestInfoBarHealth(me, { R = 0, G = 255, B = 0, A = 255 }, "HUD_QUEST_ICON_GUARD", 1.0)
    if hero and not hero:IsNull() then
        quest:EntityFollowThing(me, hero, 6.0, true)
        quest:SetEntityAsRegionFollowing(hero, me, true)
    end
    quest:EntitySetInFaction(me, "FACTION_HERO")
    me:ReleaseControl()
    quest:EntitySetCutsceneBehaviour(me, CUTSCENE_BEHAVIOUR_PAUSED)

    local guardState = 0
    while true do
        hero = quest:GetHero()
        if S.RansomHelperStarted and not S.RansomHelperSpoken then
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end
            while not S.RansomHelperSpoken do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    me:ReleaseControl()
                    return
                end
            end
            me:ReleaseControl()
            quest:EntitySetCutsceneBehaviour(me, CUTSCENE_BEHAVIOUR_PAUSED)
        end

        if hero and not hero:IsNull() then
            if me:IsTalkedToByHero() then
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                local helper = quest:GetNearestWithScriptName(me, "RansomHelper")
                if S.ToldGuardToWaitOutside and not S.RescuedVictim and helper and not helper:IsNull() and helper:IsAlive() then
                    -- Original typo: WAITIING
                    quest:AddLineToConversation(cid, "TEXT_QST_B06_CHIEFSGUARD_WAITIING_OUTSIDE_10", me, hero, false)
                elseif S.ToldGuardToWaitOutside and not S.RescuedVictim and (not helper or helper:IsNull() or helper:IsDead()) then
                    quest:AddLineToConversation(cid, "TEXT_QST_B06_CHIEFSGUARD_WAITING_OUTSIDE_KILLED_GUARDS_10", me, hero, false)
                else
                    quest:AddLineToConversation(cid, "TEXT_QST_B06_CHIEFSGUARD_ON_TALK_10", me, hero, false)
                end
            end

            if S.HitByHero(me) then
                TimesHit = TimesHit + 1
                local key = GetHitKey(TimesHit)
                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
                end
                quest:EntitySetCutsceneBehaviour(me, CUTSCENE_BEHAVIOUR_NOT_PAUSED)
                quest:StartMovieSequence("")
                quest:PauseAllNonScriptedEntities(true)
                SpeakAndWait(quest, me, hero, key, GROUP_SELECT_NONE)
                me:ReleaseControl()
                quest:EntitySetCutsceneBehaviour(me, CUTSCENE_BEHAVIOUR_PAUSED)
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()

                if TimesHit >= 3 then
                    quest:EntityUnsetThingAsAllyOfThing(me, hero)
                    quest:EntityUnsetThingAsAllyOfThing(hero, me)
                    quest:EntityStopFollowing(me)
                    quest:SetEntityAsRegionFollowing(hero, me, false)
                    quest:GiveThingBestEnemyTarget(me, hero)
                    while quest:NewScriptFrame(me) do end
                    return
                else
                    quest:EntitySetThingAsAllyOfThing(me, hero)
                    quest:EntitySetThingAsAllyOfThing(hero, me)
                end
            end

            if guardState == 0 and S.ToldGuardToWaitOutside and not S.RescuedVictim then
                quest:EntityStopFollowing(me)
                quest:SetEntityAsRegionFollowing(hero, me, false)
                quest:EntitySetAsRespondingToFollowAndWaitExpressions(me, false)
                guardState = 1
            elseif guardState == 1 and S.RescuedVictim then
                quest:EntityFollowThing(me, hero, 1.0, true)
                quest:SetEntityAsRegionFollowing(hero, me, true)
                quest:EntitySetAsRespondingToFollowAndWaitExpressions(me, true)
                guardState = 2
            end
        end

        if not quest:NewScriptFrame(me) then return end
    end
end
