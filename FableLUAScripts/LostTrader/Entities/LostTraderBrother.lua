-- LostTraderBrother entity script (ported from NScript::CV_LostTraderScript::CLostTraderBrother)

local GROUP_SELECT_NONE           = 0
local ENTITY_MOVE_WALK            = 0
local ENTITY_MOVE_RUN             = 1
local SCRIPT_AI_PRIORITY_HIGH     = 3
local SCRIPT_AI_PRIORITY_HIGHEST  = 5

local stateBrain               = 1
local HasToldHeroWhereBrotherIs = false
local TalkCounter              = 0
local DoneIntro                = false
local PredicateFailed          = false

function Init(quest, me)
    stateBrain                = 1
    HasToldHeroWhereBrotherIs = false
    TalkCounter               = 0
    DoneIntro                 = false
    PredicateFailed           = false

    quest:EntitySetAsAllowedToFollowHero(me, true)
    quest:SetIsThingForcePushable(me, false)
end

function OnPersist(quest, me, context)
    stateBrain                = quest:PersistTransferInt(context,  "stateBrain",                stateBrain)
    HasToldHeroWhereBrotherIs = quest:PersistTransferBool(context, "HasToldHeroWhereBrotherIs", HasToldHeroWhereBrotherIs)
end

function OnPredicateFail(quest, me)
    if PredicateFailed then return end
    PredicateFailed = true
    local S = LostTraderState
    if me:MsgIsKilledBy("") then
        S.ReasonForFailure       = 1
        S.g_bTraderBrotherKilled = true
    end
end

local function CheckAlive(quest, me)
    if me:MsgIsKilledBy("") then
        OnPredicateFail(quest, me)
        return false
    end
    return me:IsAlive()
end

local function Acquire(quest, thing, priority)
    while not thing:AcquireControl(priority) do
        if not quest:NewScriptFrame() then return false end
    end
    return true
end

local function SayConvoLine(quest, me, target, key)
    if not target or target:IsNull() then return end
    local cid = quest:AddNewConversation(me, false, false)
    quest:AddPersonToConversation(cid, target)
    quest:AddLineToConversation(cid, key, me, target, false)
end

local function SpeakExclusive(quest, me, key)
    local hero = quest:GetHero()
    me:ReleaseControl()
    if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then return false end

    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
        me:Speak(hero, key, GROUP_SELECT_NONE, false, true, false)
        while me:IsPerformingScriptTask() do
            if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                return false
            end
        end
    end
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()

    me:ReleaseControl()
    return Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGH)
end

function Main(quest, me)
    local S = LostTraderState
    local C = LostTraderConstants

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not CheckAlive(quest, me) or not quest:NewScriptFrame() then return end
    end
    if not quest:NewScriptFrame() then me:ReleaseControl(); return end
    if not CheckAlive(quest, me) then me:ReleaseControl(); return end

    if not S.WatchForFailureStateStarted then
        S.WatchForFailureStateStarted = true
        quest:CreateThread("WatchForQuestFailureState")
    end

    if not DoneIntro then
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if not Acquire(quest, hero, SCRIPT_AI_PRIORITY_HIGHEST) then
                me:ReleaseControl()
                return
            end
        end

        local actors = { TRADER = me }
        if hero and not hero:IsNull() then actors.HERO = hero end

        quest:StartMovieSequence()
        quest:PauseAllNonScriptedEntities(true)
        quest:FixMovieSequenceCamera(true)
        quest:PlayCutscene("CS_LOST_TRADER_INTRO", actors, {}, {}, true)
        quest:FixMovieSequenceCamera(false)

        stateBrain = 3
        quest:KickOffQuestStartScreen(S.GetQuestName(quest), true, false)
        quest:AddCreatureScriptedMode(me, "SAD")
        DoneIntro = true

        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
        if hero and not hero:IsNull() then hero:ReleaseControl() end
    end

    if stateBrain == 3 then
        local homePos = quest:GetThingWithScriptName("TomHomePos")
        local waited   = false
        local moveMode = 0

        me:ClearCommands()
        if homePos and not homePos:IsNull() then
            me:MoveToPosition(homePos:GetPos(), 1.0, ENTITY_MOVE_RUN)
        end

        while homePos and not homePos:IsNull() and not quest:IsDistanceBetweenThingsUnder(me, homePos, 2.0) do
            if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
                me:ReleaseControl()
                return
            end

            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                local meNearer = quest:GetDistanceBetweenThings(hero, homePos) > quest:GetDistanceBetweenThings(me, homePos)
                if quest:IsDistanceBetweenThingsUnder(me, hero, 9.0) or not meNearer then
                    if quest:IsDistanceBetweenThingsUnder(me, hero, 5.0) or not meNearer then
                        if moveMode ~= 0 then
                            me:ClearCommands()
                            me:MoveToPosition(homePos:GetPos(), 1.0, ENTITY_MOVE_RUN)
                            moveMode = 0
                        end
                    else
                        if moveMode ~= 1 then
                            me:ClearCommands()
                            me:MoveToPosition(homePos:GetPos(), 1.0, ENTITY_MOVE_WALK)
                            moveMode = 1
                        end
                    end
                    waited = false
                else
                    me:ClearCommands()
                    me:ClearAllActions()
                    if not waited then
                        quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                        SayConvoLine(quest, me, hero, "TEXT_QST_042_TRADERBROTHER_FOLLOW_ME")
                        quest:Pause(1.0)
                        waited = true
                        moveMode = 2
                    end
                end
            end
        end

        me:ClearCommands()
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            quest:EntitySetFacingAngleTowardsThing(me, hero, false)
        end
        stateBrain = 4
    end

    if stateBrain == 4 then
        while true do
            local hero = quest:GetHero()
            if (hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 5.0)) or S.ReachedTrader then
                break
            end
            if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
                me:ReleaseControl()
                return
            end
        end

        local hero = quest:GetHero()
        if not HasToldHeroWhereBrotherIs or math.random(0, C.BrotherWaitCommentRandomValue - 1) == 0 then
            if HasToldHeroWhereBrotherIs then
                SayConvoLine(quest, me, hero, "TEXT_QST_042_TRADERBROTHER_PLEASE")
            else
                SayConvoLine(quest, me, hero, "TEXT_QST_042_TRADERBROTHER_DEEPER")
                HasToldHeroWhereBrotherIs = true
            end
        end

        quest:ClearThingHasInformation(me)
        if hero and not hero:IsNull() then
            quest:EntitySetFacingAngleTowardsThing(me, hero, false)
        end

        -- Phase 4a: wait until hero reaches the lost trader
        while not S.ReachedTrader do
            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                local tag
                if TalkCounter == 0 then
                    tag = "TEXT_QST_042_TRADERBROTHER_PLEASE"
                elseif TalkCounter == 1 then
                    tag = "TEXT_QST_042_TRADERBROTHER_TALK_SECOND"
                elseif TalkCounter == 2 then
                    tag = "TEXT_QST_042_TRADERBROTHER_TALK_THIRD"
                elseif TalkCounter == 3 then
                    tag = "TEXT_QST_042_TRADERBROTHER_TALK_REPEAT_10"
                else
                    tag = "TEXT_QST_42_TRADERBROTHER_TALK_REPEAT"
                end
                if not SpeakExclusive(quest, me, tag) then me:ReleaseControl(); return end
                TalkCounter = TalkCounter + 1
            end

            if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
                me:ReleaseControl()
                return
            end
        end

        -- Phase 4b: wait until trader reunites with brother
        quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_OPTIONAL")
        local traderBrother = quest:GetThingWithScriptName("LostTraderTrader")
        TalkCounter = 0

        while traderBrother and not traderBrother:IsNull()
              and not quest:IsDistanceBetweenThingsUnder(me, traderBrother, C.DistanceForBrotherToReunite) do
            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                local tag
                if TalkCounter == 0 then
                    tag = "TEXT_QST_042_TRADERBROTHER_PLEASE"
                elseif TalkCounter == 1 then
                    tag = "TEXT_QST_042_TRADERBROTHER_FOUND_NOT_RETURNED_10"
                else
                    tag = "TEXT_QST_42_TRADERBROTHER_FOUND_NOT_RETURNED"
                end
                if not SpeakExclusive(quest, me, tag) then me:ReleaseControl(); return end
                TalkCounter = TalkCounter + 1
            end

            if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
                me:ReleaseControl()
                return
            end
            traderBrother = quest:GetThingWithScriptName("LostTraderTrader")
        end

        -- Reunion cutscene & completion
        hero          = quest:GetHero()
        traderBrother = quest:GetThingWithScriptName("LostTraderTrader")

        me:ReleaseControl()
        if hero and not hero:IsNull() then
            Acquire(quest, hero, SCRIPT_AI_PRIORITY_HIGHEST)
        end
        if traderBrother and not traderBrother:IsNull() then
            Acquire(quest, traderBrother, SCRIPT_AI_PRIORITY_HIGHEST)
        end
        Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST)

        local actors = { TRADER = me }
        if traderBrother and not traderBrother:IsNull() then actors.LOST = traderBrother end
        if hero and not hero:IsNull() then actors.HERO = hero end

        quest:StartMovieSequence()
        quest:PauseAllNonScriptedEntities(true)
        quest:FixMovieSequenceCamera(true)
        quest:PlayCutscene("CS_LOST_TRADER_WON", actors, {}, {}, true)
        quest:FixMovieSequenceCamera(false)
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()

        if traderBrother and not traderBrother:IsNull() then traderBrother:ReleaseControl() end
        if hero and not hero:IsNull() then hero:ReleaseControl() end
        me:ReleaseControl()

        local activeQuest = S.GetQuestName(quest)
        quest:SetQuestAsCompleted(activeQuest, true, true, false)
        quest:DeactivateQuestLater(activeQuest, 0)
        quest:GiveHeroMorality(C.HeroGoodMoralityValue)
        quest:FadeScreenIn()

        traderBrother = quest:GetThingWithScriptName("LostTraderTrader")
        if traderBrother and not traderBrother:IsNull() then
            quest:RemoveThing(traderBrother, false, true)
        end
        quest:RemoveThing(me, false, true)
    end
end
