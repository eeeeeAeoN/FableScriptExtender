-- AS_Trickster entity script (ported from NScript::CV_AmbushScamScript::CAS_Trickster)

local GROUP_SELECT_NONE             = 0
local GROUP_SELECT_RANDOM           = 1
local GROUP_SELECT_RANDOM_NO_REPEAT = 2
local ENTITY_MOVE_RUN               = 1

local APPROACH_TRIGGER_PROX  = 4.0
local APPROACH_PROXIMITY_LOW = 5.0
local RUN_AWAY_PROXIMITY     = 2.0
local TRICKSTER_WANDER_MAX   = 5.0
local GOLD_REWARD            = 100
local BONUS_OBJECT           = "OBJECT_RESURRECTION_PHIAL"

local LastRandomSpeechIdx1 = 5
local LastRandomSpeechIdx2 = 5

function Init(quest, me)
    local hero = quest:GetHero()
    quest:EntitySetThingAsAllyOfThing(me, hero)
    quest:EntitySetThingAsAllyOfThing(hero, me)

    local pos = me:GetPos()
    quest:SetWanderCentrePoint(me, pos)
    quest:SetWanderMinDistance(me, 0.0)
    quest:SetWanderMaxDistance(me, TRICKSTER_WANDER_MAX)
    quest:SetScriptingStateGroup(me, 4)

    LastRandomSpeechIdx1 = 5
    LastRandomSpeechIdx2 = 5
    quest:SetThingHasInformation(me, true, false, false)
end

function OnPredicateFail(quest, me)
    AmbushScamState.TricksterDeadOrLeft = true
end

local function GetRandomSpeech(quest)
    while true do
        local idx = math.random(0, 4)
        if idx ~= LastRandomSpeechIdx1 and idx ~= LastRandomSpeechIdx2 then
            LastRandomSpeechIdx2 = LastRandomSpeechIdx1
            LastRandomSpeechIdx1 = idx
            return AmbushScamState.RandomSpeech[idx]
        end
        if not quest:NewScriptFrame() then return "" end
    end
end

local function FaceHeroEachOther(quest, me, hero)
    if not quest:NewScriptFrame() then return false end
    if not quest:NewScriptFrame() then return false end
    quest:EntitySetFacingAngleTowardsThing(me, hero, false)
    if not quest:NewScriptFrame() then return false end
    if not quest:NewScriptFrame() then return false end
    quest:EntitySetFacingAngleTowardsThing(hero, me, false)
    if not quest:NewScriptFrame() then return false end
    if not quest:NewScriptFrame() then return false end
    return true
end

local function SpeakInCutscene(quest, me, key, method)
    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    local hero = quest:GetHero()
    if quest:GetHealth(me) > 0.0 then
        me:Speak(hero, key, method, false, true, false)
    end
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame() then
            if not me:IsAlive() then OnPredicateFail(quest, me) end
            return
        end
    end

    table.insert(AmbushScamState.WatchHeroAttackQueue, me)
    quest:CreateThread("WatchForHeroAttack")

    local approachMkr1 = quest:GetThingWithScriptName("M_AS_ApproachTrigger1")
    local approachMkr2 = quest:GetThingWithScriptName("M_AS_ApproachTrigger2")
    local approachMkr3 = quest:GetThingWithScriptName("M_AS_ApproachTrigger3")

    while true do
        local hero = quest:GetHero()
        if (approachMkr1 and not approachMkr1:IsNull() and quest:IsDistanceBetweenThingsUnder(approachMkr1, hero, APPROACH_TRIGGER_PROX))
           or (approachMkr2 and not approachMkr2:IsNull() and quest:IsDistanceBetweenThingsUnder(approachMkr2, hero, APPROACH_TRIGGER_PROX))
           or (approachMkr3 and not approachMkr3:IsNull() and quest:IsDistanceBetweenThingsUnder(approachMkr3, hero, APPROACH_TRIGGER_PROX)) then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame() then
            if not me:IsAlive() then OnPredicateFail(quest, me) end
            return
        end
    end

    me:FollowThing_NonBlocking(quest:GetHero(), 1.0, true)
    local noEntry = quest:GetThingWithScriptName("M_AS_TricksterNoEntry")

    while not AmbushScamState.DoTricksterIntro do
        local hero = quest:GetHero()
        local nearNoEntry = (noEntry and not noEntry:IsNull() and quest:IsDistanceBetweenThingsUnder(noEntry, me, 2.0))
        if not nearNoEntry or AmbushScamState.TricksterWaitHere then
            if noEntry and not noEntry:IsNull()
               and quest:IsDistanceBetweenThingsUnder(noEntry, hero, 2.0)
               and AmbushScamState.TricksterWaitHere then
                quest:SetScriptingStateGroup(me, 0)
                me:ReleaseControl()
                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not me:IsAlive() or not quest:NewScriptFrame() then
                        if not me:IsAlive() then OnPredicateFail(quest, me) end
                        return
                    end
                end
                me:FollowThing_NonBlocking(hero, 1.0, true)
                AmbushScamState.TricksterWaitHere = false
            end
        else
            AmbushScamState.TricksterApproachProximity = APPROACH_PROXIMITY_LOW
            me:StopFollowingThing(hero)
            me:ReleaseControl()
            quest:SetWanderCentrePoint(me, me:GetPos())
            quest:SetWanderMinDistance(me, 0.0)
            quest:SetWanderMaxDistance(me, 2.0)
            quest:SetScriptingStateGroup(me, 4)
            AmbushScamState.TricksterWaitHere = true
            quest:SetThingHasInformation(me, true, true, false)
        end

        if not me:IsAlive() or not quest:NewScriptFrame() then
            if not me:IsAlive() then OnPredicateFail(quest, me) end
            return
        end
    end

    local hero = quest:GetHero()
    if me:IsFollowActionRunning(hero) then
        me:StopFollowingThing(hero)
    end
    me:ReleaseControl()
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame() then
            if not me:IsAlive() then OnPredicateFail(quest, me) end
            return
        end
    end

    if not AmbushScamState.TricksterSpeechComplete then
        if not FaceHeroEachOther(quest, me, quest:GetHero()) then
            if not me:IsAlive() then OnPredicateFail(quest, me) end
            return
        end
        local introKey = AmbushScamState.MoralitySwitch
            and "TEXT_QST_002_TRICKSTER_HELP_WIFE"
            or  "TEXT_QST_002_TRICKSTER_ATTACK"
        SpeakInCutscene(quest, me, introKey, GROUP_SELECT_NONE)
        AmbushScamState.TricksterSpeechComplete = true
    end

    local runAwayMkr = quest:GetThingWithScriptName("M_AS_TricksterRunAway")
    if runAwayMkr and not runAwayMkr:IsNull() then
        me:MoveToPosition(runAwayMkr:GetPos(), 1.0, ENTITY_MOVE_RUN)
        while not quest:IsDistanceBetweenThingsUnder(runAwayMkr, me, RUN_AWAY_PROXIMITY) do
            if not me:IsAlive() or not quest:NewScriptFrame() then
                if not me:IsAlive() then OnPredicateFail(quest, me) end
                return
            end
        end
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame() then
                if not me:IsAlive() then OnPredicateFail(quest, me) end
                return
            end
        end
    end

    if not quest:NewScriptFrame() then return end
    if not quest:NewScriptFrame() then return end
    quest:EntitySetFacingAngleTowardsThing(me, quest:GetHero(), false)
    if not quest:NewScriptFrame() then return end
    if not quest:NewScriptFrame() then return end

    hero = quest:GetHero()
    local overHereCid = quest:AddNewConversation(me, false, false)
    quest:AddPersonToConversation(overHereCid, hero)
    quest:AddLineToConversation(overHereCid, "TEXT_QST_002_VILLAGER_OVER_HERE", me, hero, false)

    while me:IsAlive() do
        local S = AmbushScamState

        if quest:GetTimer(S.RandomSpeechTimer) == 0 and S.GetRandomSpeechEnabled() then
            local randomLine = GetRandomSpeech(quest)
            if not quest:NewScriptFrame() then return end
            if not quest:NewScriptFrame() then return end
            quest:EntitySetFacingAngleTowardsThing(me, quest:GetHero(), false)
            if not quest:NewScriptFrame() then return end
            if not quest:NewScriptFrame() then return end

            hero = quest:GetHero()
            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            quest:AddLineToConversation(cid, randomLine, me, hero, false)
            S.ResetRandomSpeechTime(quest)
        end

        if S.HeroAttachOnTricksterWarning then
            me:ReleaseControl()
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame() then
                    if not me:IsAlive() then OnPredicateFail(quest, me) end
                    return
                end
            end
            SpeakInCutscene(quest, me, "TEXT_QST_002_HERO_ATTACK_ON_TRICKSTER_WARNING", GROUP_SELECT_RANDOM_NO_REPEAT)
            me:ReleaseControl()
            S.HeroAttachOnTricksterWarning = false
        elseif S.HeroAttackOnTricksterBeforeAmbush then
            me:ReleaseControl()
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame() then
                    if not me:IsAlive() then OnPredicateFail(quest, me) end
                    return
                end
            end
            SpeakInCutscene(quest, me, "TEXT_QST_002_HERO_ATTACK_ON_TRICKSTER", GROUP_SELECT_RANDOM_NO_REPEAT)
            me:ReleaseControl()
            S.HeroAttackOnTricksterBeforeAmbush = false
        elseif S.HeroAttackOnTricksterAfterAmbush then
            if not S.TricksterWhiningComplete then
                me:ReleaseControl()
                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not me:IsAlive() or not quest:NewScriptFrame() then
                        if not me:IsAlive() then OnPredicateFail(quest, me) end
                        return
                    end
                end
                SpeakInCutscene(quest, me, "TEXT_QST_002_VILLAGER_ENDING_EVIL", GROUP_SELECT_RANDOM)
                S.TricksterWhiningComplete = true
                quest:EntitySetAsScared(me, false)
                hero = quest:GetHero()
                quest:EntityUnsetThingAsAllyOfThing(me, hero)
                quest:EntityUnsetThingAsAllyOfThing(hero, me)
                quest:EntitySetThingAsEnemyOfThing(me, hero)
                quest:EntitySetThingAsEnemyOfThing(hero, me)
                quest:ClearThingHasInformation(me)
                quest:MiniMapRemoveMarker(me)
                S.TricksterComplete = true
                me:ReleaseControl()
                while me:IsAlive() and quest:NewScriptFrame() do
                end
                if not me:IsAlive() then OnPredicateFail(quest, me) end
                return
            end
        elseif S.DoAmbush and not S.TricksterRetreatComplete then
            quest:MiniMapRemoveMarker(me)
            me:ReleaseControl()
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame() then
                    if not me:IsAlive() then OnPredicateFail(quest, me) end
                    return
                end
            end

            quest:EntitySetAsScared(me, true)
            quest:EntitySetPersonalityOverrideByString(me, "OPINION_PERSONALITY_AS_TRICKSTER")
            quest:EntityGiveGold(me, GOLD_REWARD)
            quest:AddItemToContainer(me, BONUS_OBJECT)

            local retreatMkr = quest:GetThingWithScriptName("M_AS_TricksterRetreat")
            if retreatMkr and not retreatMkr:IsNull() then
                me:MoveToPosition(retreatMkr:GetPos(), 1.0, ENTITY_MOVE_RUN)
                while not quest:IsDistanceBetweenThingsUnder(me, retreatMkr, 2.0) do
                    if not me:IsAlive() or not quest:NewScriptFrame() then
                        if not me:IsAlive() then OnPredicateFail(quest, me) end
                        return
                    end
                end
                me:ReleaseControl()
                quest:SetWanderCentrePoint(me, retreatMkr:GetPos())
            else
                me:ReleaseControl()
            end
            quest:SetWanderMinDistance(me, 0.0)
            quest:SetWanderMaxDistance(me, TRICKSTER_WANDER_MAX)
            quest:SetScriptingStateGroup(me, 4)
            S.TricksterRetreatComplete = true
        elseif S.AllAmbushersDead and not S.TricksterQuestComplete then
            S.TricksterQuestComplete = true
        else
            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                if S.AllAmbushersDead then
                    quest:EntityClearPersonalityOverride(me)
                    quest:EntitySetAsScared(me, false)
                    me:ReleaseControl()
                    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                        if not me:IsAlive() or not quest:NewScriptFrame() then
                            if not me:IsAlive() then OnPredicateFail(quest, me) end
                            return
                        end
                    end
                    quest:MiniMapRemoveMarker(me)

                    if not FaceHeroEachOther(quest, me, quest:GetHero()) then
                        if not me:IsAlive() then OnPredicateFail(quest, me) end
                        return
                    end

                    if S.HitCount > 0 then
                        SpeakInCutscene(quest, me, "TEXT_QST_002_VILLAGER_ENDING_SEMI", GROUP_SELECT_NONE)
                        quest:EntityGiveGold(me, -GOLD_REWARD)
                        quest:GiveHeroGold(GOLD_REWARD)
                    else
                        SpeakInCutscene(quest, me, "TEXT_QST_002_VILLAGER_ENDING_GOOD", GROUP_SELECT_NONE)
                        quest:EntityGiveGold(me, -GOLD_REWARD)
                        quest:GiveHeroGold(GOLD_REWARD)
                        quest:RemoveItemFromContainer(me, BONUS_OBJECT)
                        quest:GiveHeroObject(BONUS_OBJECT, -1, false)
                    end

                    S.TricksterComplete = true
                    S.HeroTalkToTrickster = true
                    table.insert(S.WatchTricksterKilledQueue, me)
                    quest:CreateThread("WatchForTricksterKilledAfterBeingSpared")

                    local exitMkr = quest:GetThingWithScriptName("M_AS_TricksterExitPoint")
                    if exitMkr and not exitMkr:IsNull() and exitMkr:IsAlive() then
                        me:MoveToPosition(exitMkr:GetPos(), 1.0, ENTITY_MOVE_RUN)
                        while not quest:IsDistanceBetweenThingsUnder(me, exitMkr, 2.0) do
                            local loaded = quest:MsgOnRegionLoaded()
                            if type(loaded) == "string" and loaded ~= "" then
                                break
                            end
                            if not me:IsAlive() or not quest:NewScriptFrame() then
                                if not me:IsAlive() then OnPredicateFail(quest, me) end
                                return
                            end
                        end
                        quest:MiniMapRemoveMarker(me)
                        quest:FadeOutAndKillEntity(me, true, 1.0, true)
                        S.TricksterDeadOrLeft = true
                    end
                elseif S.DoAmbush then
                    if not FaceHeroEachOther(quest, me, quest:GetHero()) then
                        if not me:IsAlive() then OnPredicateFail(quest, me) end
                        return
                    end
                    me:ReleaseControl()
                    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                        if not me:IsAlive() or not quest:NewScriptFrame() then
                            if not me:IsAlive() then OnPredicateFail(quest, me) end
                            return
                        end
                    end
                    SpeakInCutscene(quest, me, "TEXT_QST_002_VILLAGER_HELP", GROUP_SELECT_RANDOM_NO_REPEAT)
                    me:ReleaseControl()
                else
                    me:ReleaseControl()
                    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                        if not me:IsAlive() or not quest:NewScriptFrame() then
                            if not me:IsAlive() then OnPredicateFail(quest, me) end
                            return
                        end
                    end
                    local key = S.MoralitySwitch
                        and "TEXT_QST_002_VILLAGER_HELP_GOOD"
                        or  "TEXT_QST_002_VILLAGER_HELP_EVIL"
                    SpeakInCutscene(quest, me, key, GROUP_SELECT_RANDOM_NO_REPEAT)
                    me:ReleaseControl()
                end
            end
        end

        if not me:IsAlive() or not quest:NewScriptFrame() then
            if not me:IsAlive() then OnPredicateFail(quest, me) end
            return
        end
    end

    OnPredicateFail(quest, me)
end
