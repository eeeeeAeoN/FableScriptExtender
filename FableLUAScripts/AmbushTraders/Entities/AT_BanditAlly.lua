-- AT_BanditAlly entity script (ported from NScript::CQ_AmbushTradersScript::CAT_BanditAlly)

local GROUP_SELECT_RANDOM_NO_REPEAT = 2
local SCRIPT_AI_PRIORITY_HIGHEST    = 5
local ENTITY_MOVE_WALK              = 0
local ENTITY_MOVE_RUN               = 1
local ESSG_WANDER_NEAR              = 4

local banditHired                 = false
local banditFollowing             = false
local banditTeleported            = false
local banditSwitchedAllegience    = false
local banditRemovedFromPosh       = false
local resetInvalidRegionTimer     = true
local banditHealthBarID           = 0

function OnPersist(quest, me, context)
    banditHired     = quest:PersistTransferBool(context, "BanditHired", banditHired)
    banditFollowing = quest:PersistTransferBool(context, "BanditFollowing", banditFollowing)
end

function OnPredicateFail(quest, me)
    local S = AmbushTradersState
    local kc = tonumber(quest:GetMasterGameState("AmbushTradersKillCount")) or 0
    quest:SetMasterGameState("AmbushTradersKillCount", kc + 1)
    if banditHealthBarID > 0 then
        quest:RemoveQuestInfoElement(banditHealthBarID)
        banditHealthBarID = 0
    end
end

local function SwitchBanditAllegience(quest, me)
    quest:ClearThingHasInformation(me)
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntityUnsetThingAsAllyOfThing(me, hero)
        quest:EntityUnsetThingAsAllyOfThing(hero, me)
        quest:EntitySetThingAsEnemyOfThing(me, hero)
        quest:EntitySetThingAsEnemyOfThing(hero, me)
    end
    if banditHealthBarID > 0 then
        quest:RemoveQuestInfoElement(banditHealthBarID)
        banditHealthBarID = 0
    end
    quest:EntityStopFollowing(me)
    quest:EntitySetAsAllowedToFollowHero(me, false)
end

local function PlayConvLine(quest, me, tag)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return end
    local cid = quest:AddNewConversation(me, false, false)
    quest:AddPersonToConversation(cid, hero)
    quest:AddLineToConversation(cid, tag, me, hero, false)
end

local function SpeakWait(quest, me, key)
    local hero = quest:GetHero()
    if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
        me:Speak(hero, key, GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame() then return false end
        end
    end
    return true
end

local function Acquire(quest, me)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame() then return false end
    end
    return true
end

function Init(quest, me)
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetThingAsAllyOfThing(me, hero)
        quest:EntitySetThingAsAllyOfThing(hero, me)
    end
    quest:EntitySetAsAllowedToFollowHero(me, true)
    quest:SetThingHasInformation(me, true, false, false)
    AmbushTradersState.SetBanditAllegiences(quest, me)

    banditHired              = false
    banditFollowing          = false
    banditTeleported         = false
    banditSwitchedAllegience = false
    banditRemovedFromPosh    = false
    resetInvalidRegionTimer  = true
    banditHealthBarID        = 0

    quest:EntitySetStategroupEnabled(me, "SG_MINION_SIT_OUTSIDE", false)
end

function Main(quest, me)
    local S = AmbushTradersState
    local C = AmbushTradersConstants
    if S.BanditSwitchAllegienceComplete then return end
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then OnPredicateFail(quest, me); return end

    while not S.BanditIntroDone do
        if not me:IsAlive() then OnPredicateFail(quest, me); return end
        if not quest:NewScriptFrame() then return end
    end

    quest:SetWanderCentrePoint(me, me:GetPos())
    quest:SetWanderMinDistance(me, 0.0)
    quest:SetWanderMaxDistance(me, C.BanditWanderMax)
    quest:SetScriptingStateGroup(me, ESSG_WANDER_NEAR)

    local invalidRegionTimer = quest:RegisterTimer()
    quest:SetTimer(invalidRegionTimer, 0)
    local lastSpeechTick = -1

    local function Cleanup()
        quest:DeregisterTimer(invalidRegionTimer)
    end

    if banditHired and banditFollowing then
        banditHealthBarID = S.AddBanditHealthBar(quest, me)
        quest:EntitySetAsAllowedToFollowHero(me, true)
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            quest:EntityFollowThing(me, hero, 1.0, true)
            quest:SetEntityAsRegionFollowing(hero, me, true)
        end
    end

    while me:IsAlive() do
        local hero = quest:GetHero()

        if me:MsgIsHitBy("SCRIPT_NAME_HERO") or me:MsgIsHitByAnyAggressiveSpecialAbilityFrom("SCRIPT_NAME_HERO") then
            if quest:GetHealth(me) > 0.0001 then
                S.BanditAttackByHeroCount = S.BanditAttackByHeroCount + 1
                S.BanditAttackedByHero    = true
            end
        end

        if banditHired and banditFollowing and S.EnableSpeechBandit and S.SpeechBanditTick ~= lastSpeechTick then
            lastSpeechTick = S.SpeechBanditTick
            S.RunBanditSpeechMarker(quest, me)
        end

        -- Phase 3 teleport / Posh removal
        if S.ActivatedPhase3 and quest:IsRegionLoaded("BowerstoneJail") and not banditHired and not banditTeleported then
            local endPt = quest:GetThingWithScriptName("M_AT_QuestEndPoint")
            if endPt and not endPt:IsNull() then
                quest:EntityTeleportToThing(me, endPt, false)
            end
            banditTeleported = true
        elseif quest:IsRegionLoaded("BowerstonePosh") and banditHired and banditFollowing and not banditRemovedFromPosh then
            quest:RemoveThing(me, false, false)
            banditRemovedFromPosh = true
            Cleanup()
            return
        end

        -- Hero attack betrayal
        if S.BanditAttackByHeroCount > 2 and not banditSwitchedAllegience then
            if not S.BanditSwitchAllegienceComplete then
                PlayConvLine(quest, me, "TEXT_QST_003_BANDIT_ATTACK_SWITCH_ALLEGIENCE")
                S.BanditSwitchAllegienceComplete = true
            end
            SwitchBanditAllegience(quest, me)
            banditSwitchedAllegience = true
            Cleanup()
            return
        end

        if S.BanditAttackedByHero then
            PlayConvLine(quest, me, "TEXT_QST_003_BANDIT_ATTACK_WARNING")
            S.BanditAttackedByHero = false
        end

        -- Invalid region warning
        if S.RegionInvalid and banditFollowing then
            if S.QuestFinished then
                quest:DeactivateQuestLater("Q_AmbushTraders_ActivatePhase1", 0)
            else
                if resetInvalidRegionTimer then
                    quest:SetTimer(invalidRegionTimer, C.InvalidRegionTimerMax - math.random(0, C.InvalidRegionTimerVar - 1))
                    resetInvalidRegionTimer = false
                end
                if quest:GetTimer(invalidRegionTimer) == 0 then
                    local tag = S.SpyContactMade and "TEXT_QST_003_BANDIT_WRONG_WAY_BACK" or "TEXT_QST_003_BANDIT_WRONG_WAY"
                    PlayConvLine(quest, me, tag)
                    resetInvalidRegionTimer = true
                end
            end
        end

        -- Quest end exit
        if S.QuestFailed or S.QuestFinished then
            if Acquire(quest, me) then
                local exitMkr = quest:GetNearestWithDefName(me, "REGION_EXIT_POINT")
                if exitMkr and not exitMkr:IsNull() and exitMkr:IsAlive() then
                    me:MoveToPosition(exitMkr:GetPos(), 1.0, ENTITY_MOVE_RUN)
                    while not quest:IsDistanceBetweenThingsUnder(me, exitMkr, 2.0) do
                        if not me:IsAlive() then OnPredicateFail(quest, me); me:ReleaseControl(); Cleanup(); return end
                        if not quest:NewScriptFrame() then me:ReleaseControl(); Cleanup(); return end
                    end
                    quest:GiveHeroRenownPoints(C.Renown)
                    me:ReleaseControl()
                    me:FadeOutAndKillEntity(true, 1.0, true)
                    Cleanup()
                    return
                end
                me:ReleaseControl()
            end
        end

        -- Talked to by Hero
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if Acquire(quest, me) then
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                local ok = true
                if banditFollowing then
                    ok = SpeakWait(quest, me, "TEXT_QST_003_BANDIT_FOLLOWING")
                elseif banditHired then
                    ok = SpeakWait(quest, me, "TEXT_QST_003_BANDIT_WAITING")
                else
                    ok = SpeakWait(quest, me, "TEXT_QST_003_BANDIT_HIRE_OFFER")
                        and SpeakWait(quest, me, "TEXT_QST_003_BANDIT_HIRE_COST")
                    if ok and S.AskBanditHireQuestion(quest, me) then
                        banditHired       = true
                        banditHealthBarID = S.BanditHireSetup(quest, me)
                        quest:EntitySetAsAllowedToFollowHero(me, true)
                        if hero and not hero:IsNull() then
                            quest:EntityFollowThing(me, hero, 1.0, true)
                            quest:SetEntityAsRegionFollowing(hero, me, true)
                        end
                        banditFollowing   = true
                    else
                        if hero and not hero:IsNull() then
                            quest:EntityStopFollowing(hero)
                        end
                    end
                end
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                me:ReleaseControl()
                if not ok then OnPredicateFail(quest, me); Cleanup(); return end
            end
        end

        -- Expressions
        local expr = me:MsgExpressionPerformedTo()
        if expr and expr ~= "" then
            if Acquire(quest, me) then
                if expr == "EXPRESSION_FOLLOW" then
                    if banditHired then
                        PlayConvLine(quest, me, "TEXT_QST_003_BANDIT_FOLLOW_CONFIRM")
                        banditFollowing = true
                    else
                        quest:StartMovieSequence()
                        quest:PauseAllNonScriptedEntities(true)
                        if S.AskBanditHireQuestion(quest, me) then
                            quest:EntitySetAsAllowedToFollowHero(me, true)
                            banditHired       = true
                            banditHealthBarID = S.BanditHireSetup(quest, me)
                            quest:SetScriptingStateGroup(me, 0)
                            banditFollowing   = true
                        else
                            quest:EntitySetAsAllowedToFollowHero(me, false)
                            quest:NewScriptFrame(); quest:NewScriptFrame()
                            if hero and not hero:IsNull() then quest:EntityStopFollowing(hero) end
                            quest:NewScriptFrame(); quest:NewScriptFrame()
                        end
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                    end
                elseif expr == "EXPRESSION_WAIT" then
                    PlayConvLine(quest, me, "TEXT_QST_003_BANDIT_WAIT_CONFIRM")
                    banditFollowing = false
                    quest:SetWanderCentrePoint(me, me:GetPos())
                    quest:SetWanderMinDistance(me, 0.0)
                    quest:SetWanderMaxDistance(me, C.BanditWanderMax)
                    quest:SetScriptingStateGroup(me, ESSG_WANDER_NEAR)
                end
                me:ReleaseControl()
            end
        end

        -- Trader escaped exit
        if S.TraderEscaped and S.NoEnemiesLeft and not S.PhaseComplete then
            quest:EntityStopFollowing(me)
            if Acquire(quest, me) then
                local exitMkr = quest:GetNearestWithDefName(me, "REGION_EXIT_POINT")
                if exitMkr and not exitMkr:IsNull() and exitMkr:IsAlive() then
                    while quest:IsDistanceBetweenThingsOver(me, exitMkr, 3.0) do
                        me:MoveToPosition(exitMkr:GetPos(), 1.0, ENTITY_MOVE_WALK)
                        while me:IsPerformingScriptTask() do
                            if not me:IsAlive() then OnPredicateFail(quest, me); me:ReleaseControl(); Cleanup(); return end
                            if not quest:NewScriptFrame() then me:ReleaseControl(); Cleanup(); return end
                        end
                        if not me:IsAlive() then OnPredicateFail(quest, me); me:ReleaseControl(); Cleanup(); return end
                        if not quest:NewScriptFrame() then me:ReleaseControl(); Cleanup(); return end
                    end
                    me:ReleaseControl()
                    me:FadeOutAndKillEntity(true, 1.0, true)
                    Cleanup()
                    return
                end
                me:ReleaseControl()
            end
        end

        if not quest:NewScriptFrame() then Cleanup(); return end
    end

    OnPredicateFail(quest, me)
    Cleanup()
end
