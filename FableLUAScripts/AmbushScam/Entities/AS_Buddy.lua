-- AS_Buddy entity script (ported from NScript::CV_AmbushScamScript::CAS_Buddy)

local GROUP_SELECT_NONE             = 0
local GROUP_SELECT_RANDOM_NO_REPEAT = 2
local ENTITY_MOVE_WALK              = 0
local BUDDY_WANDER_MAX              = 5.0

local BuddyStartPos = nil
local BuddyHeroApproachComplete = false
local BuddyHeroApproachSpeechComplete = false
local BuddyFollowSpeechComplete = false

function Init(quest, me)
    local hero = quest:GetHero()
    quest:EntitySetThingAsAllyOfThing(me, hero)
    quest:EntitySetThingAsAllyOfThing(hero, me)
    quest:EntitySetAsAllowedToFollowHero(me, true)

    BuddyHeroApproachComplete = false
    BuddyHeroApproachSpeechComplete = false
    BuddyFollowSpeechComplete = false

    quest:SetThingHasInformation(me, true, false, false)
    BuddyStartPos = me:GetPos()
    quest:SetWanderCentrePoint(me, BuddyStartPos)
    quest:SetWanderMinDistance(me, 0.0)
    quest:SetWanderMaxDistance(me, BUDDY_WANDER_MAX)
    quest:SetScriptingStateGroup(me, 4)
end

function OnPersist(quest, me, context)
    BuddyHeroApproachComplete       = quest:PersistTransferBool(context, "BuddyHeroApproachComplete", BuddyHeroApproachComplete)
    BuddyHeroApproachSpeechComplete = quest:PersistTransferBool(context, "BuddyHeroApproachSpeechComplete", BuddyHeroApproachSpeechComplete)
    BuddyFollowSpeechComplete       = quest:PersistTransferBool(context, "BuddyFollowSpeechComplete", BuddyFollowSpeechComplete)
end

local function SpeakInCutscene(quest, me, lineKeys, groupSelectMethod)
    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    local hero = quest:GetHero()
    if quest:GetHealth(me) > 0.0 then
        for _, key in ipairs(lineKeys) do
            if quest:GetHealth(me) > 0.0 then
                me:Speak(hero, key, groupSelectMethod, false, true, false)
            end
        end
    end
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
end

function Main(quest, me)
    if not BuddyStartPos then
        BuddyStartPos = me:GetPos()
    end

    table.insert(AmbushScamState.WatchExpressionsQueue, me)
    quest:CreateThread("WatchForExpressions")
    table.insert(AmbushScamState.WatchHeroAttackQueue, me)
    quest:CreateThread("WatchForHeroAttack")
    table.insert(AmbushScamState.WatchTricksterCompleteQueue, me)
    quest:CreateThread("WatchForTricksterComplete")

    local trickster = AmbushScamState.GetTrickster(quest)
    while not trickster or trickster:IsNull() or not trickster:IsAlive() do
        if not quest:NewScriptFrame() then return end
        trickster = AmbushScamState.GetTrickster(quest)
    end

    quest:EntitySetThingAsAllyOfThing(me, trickster)
    quest:EntitySetThingAsAllyOfThing(trickster, me)

    while quest:NewScriptFrame() do
        local S = AmbushScamState
        local hero = quest:GetHero()

        if not BuddyFollowSpeechComplete and quest:IsEntityFollowingHero(me) then
            BuddyFollowSpeechComplete = true
            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            local key = S.MoralitySwitch and "TEXT_QST_002_GUARD_FOLLOW" or "TEXT_QST_002_BANDIT_FOLLOW"
            quest:AddLineToConversation(cid, key, me, hero, false)
        end

        if S.TricksterComplete and me:IsFollowingThing() then
            me:ReleaseControl()
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame() then return end
            end
            me:StopFollowingThing(hero)
            me:ReleaseControl()
        end

        if S.DoAmbush and not BuddyHeroApproachComplete then
            local ambushers = quest:GetAllThingsWithScriptName("AS_Ambusher")
            for _, a in ipairs(ambushers) do
                if a and not a:IsNull() then
                    quest:EntitySetThingAsEnemyOfThing(me, a)
                    quest:EntitySetThingAsEnemyOfThing(a, me)
                end
            end

            me:ReleaseControl()
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame() then return end
            end
            me:FollowThing_NonBlocking(hero, 1.0, true)
            BuddyHeroApproachComplete = true
        else
            if BuddyHeroApproachComplete and not BuddyHeroApproachSpeechComplete
               and quest:IsDistanceBetweenThingsUnder(me, hero, 3.0) then
                BuddyHeroApproachSpeechComplete = true
                me:StopFollowingThing(hero)
                me:ReleaseControl()

                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                local suffix = 10
                if S.BuddyCounter <= 1 then
                    S.BuddyCounter = S.BuddyCounter + 1
                else
                    suffix = 20
                end
                local role = S.MoralitySwitch and "GUARD_ASSIST_" or "BANDIT_ASSIST_"
                quest:AddLineToConversation(cid, "TEXT_QST_002_" .. role .. tostring(suffix), me, hero, false)
            elseif S.AllAmbushersDead and BuddyHeroApproachSpeechComplete then
                quest:SetWanderCentrePoint(me, BuddyStartPos)
                quest:SetWanderMinDistance(me, 0.0)
                quest:SetWanderMaxDistance(me, BUDDY_WANDER_MAX)
                quest:SetScriptingStateGroup(me, 4)
            end
        end

        if S.HeroAttackOnTricksterAfterAmbush and trickster and not trickster:IsNull()
           and trickster:IsAlive() and not S.TricksterResetAllegience then
            quest:EntityUnsetThingAsAllyOfThing(me, trickster)
            quest:EntityUnsetThingAsAllyOfThing(trickster, me)
            quest:EntitySetThingAsEnemyOfThing(me, trickster)
            quest:EntitySetThingAsEnemyOfThing(trickster, me)
            S.TricksterResetAllegience = true
        else
            if S.HeroAttackOnBuddy then
                quest:SetScriptingStateGroup(me, 0)
                quest:EntityUnsetThingAsAllyOfThing(me, hero)
                quest:EntityUnsetThingAsAllyOfThing(hero, me)
                quest:EntitySetThingAsEnemyOfThing(me, hero)
                quest:EntitySetThingAsEnemyOfThing(hero, me)
                quest:GiveThingBestEnemyTarget(me, hero)
                me:ReleaseControl()
                while quest:NewScriptFrame() do
                end
                return
            end

            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                me:ReleaseControl()
                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not quest:NewScriptFrame() then return end
                end

                local good = S.MoralitySwitch
                if S.TricksterComplete then
                    if S.BuddyHelped then
                        SpeakInCutscene(quest, me, { good and "TEXT_QST_002_GUARD_HELPED" or "TEXT_QST_002_BANDIT_HELPED" }, GROUP_SELECT_RANDOM_NO_REPEAT)
                    else
                        SpeakInCutscene(quest, me, { good and "TEXT_QST_002_GUARD_END" or "TEXT_QST_002_BANDIT_END" }, GROUP_SELECT_RANDOM_NO_REPEAT)
                    end
                elseif S.DoAmbush then
                    if S.AllAmbushersDead then
                        SpeakInCutscene(quest, me, { good and "TEXT_QST_002_GUARD_AMBUSH_FINISHED" or "TEXT_QST_002_BANDIT_AMBUSH_FINISHED" }, GROUP_SELECT_RANDOM_NO_REPEAT)
                    else
                        SpeakInCutscene(quest, me, { good and "TEXT_QST_002_GUARD_AMBUSH_STARTED" or "TEXT_QST_002_BANDIT_AMBUSH_STARTED" }, GROUP_SELECT_RANDOM_NO_REPEAT)
                    end
                elseif S.TricksterApproachComplete then
                    SpeakInCutscene(quest, me, { good and "TEXT_QST_002_GUARD_CAUTION" or "TEXT_QST_002_BANDIT_CAUTION" }, GROUP_SELECT_RANDOM_NO_REPEAT)
                elseif not S.BuddyIntroComplete then
                    local keys = good
                        and { "TEXT_QST_002_GUARD_NOTHING", "TEXT_QST_002_GUARD_BORED" }
                        or  { "TEXT_QST_002_BANDIT_NOTHING", "TEXT_QST_002_BANDIT_BORED" }
                    SpeakInCutscene(quest, me, keys, GROUP_SELECT_NONE)
                    S.BuddyIntroComplete = true
                else
                    SpeakInCutscene(quest, me, { good and "TEXT_QST_002_GUARD_OFFER" or "TEXT_QST_002_BANDIT_OFFER" }, GROUP_SELECT_RANDOM_NO_REPEAT)
                end

                me:ReleaseControl()
            end
        end

        if S.QuestFinished or S.TricksterKilledBeforeAmbush then
            local exitMkr = quest:GetThingWithScriptName("M_AS_BuddyExitPoint")
            me:ReleaseControl()
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame() then return end
            end
            quest:ClearThingHasInformation(me)
            if me:IsFollowActionRunning(hero) then
                me:StopFollowingThing(hero)
            end
            if exitMkr and not exitMkr:IsNull() and exitMkr:IsAlive() then
                me:MoveToPosition(exitMkr:GetPos(), 1.0, ENTITY_MOVE_WALK)
                while not quest:IsDistanceBetweenThingsUnder(me, exitMkr, 2.0) do
                    if not quest:NewScriptFrame() then return end
                end
                quest:ClearThingHasInformation(me)
                quest:FadeOutAndKillEntity(me, true, 1.0, true)
            end
        else
            if S.ExpressionDetectedWait then
                S.ExpressionDetectedWait = false
                quest:SetScriptingStateGroup(me, 4)
            elseif S.ExpressionDetectedFollow then
                S.ExpressionDetectedFollow = false
                quest:SetScriptingStateGroup(me, 0)
            end
        end
    end
end
