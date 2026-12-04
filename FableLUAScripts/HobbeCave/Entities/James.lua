-- James.lua
-- Entity script for James in Q_HobbeCave
-- Port of NScript::CQ_HobbeCaveScript::CJames

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_WALK           = 0
local ENTITY_MOVE_RUN            = 1
local GROUP_SELECT_NONE          = 0

local jamesHealthID       = 0
local jamesHealthAdded    = false
local shoutForHelpTimerId = -1
local reachedGrannysHouse = false

local function acquireControlHighest(quest, me)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            return false
        end
    end
    return true
end

local function ensureJamesHealthBar(quest, me)
    if not jamesHealthAdded then
        quest:DisplayQuestInfo(true)
        jamesHealthID = quest:AddQuestInfoBarHealth(me, { r = 255, g = 0, b = 0, a = 255 }, "HUD_QUEST_ICON_GRANDSON", 1.0)
        jamesHealthAdded = true
    end
end

function Init(quest, me)
    quest:SetIsPushableByHero(me, false)
    quest:SetIsThingForcePushable(me, false)
    quest:EntitySetAsRespondToHit(me, false)
    quest:EntitySetAsDamageable(me, false)
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:EntitySetWillBeUsingNarrator(me, "JAMES")

    shoutForHelpTimerId = quest:RegisterTimer()
    quest:SetTimer(shoutForHelpTimerId, 0)
    reachedGrannysHouse = false
    jamesHealthID       = 0
    jamesHealthAdded    = false
end

function OnPredicateFail(quest, me)
    if me:MsgIsKilledBy("") or quest:IsDead(me) then
        quest:SetStateInt("ReasonForFailure", 1)
        quest:SetStateBool("MissionFailed", true)
        if jamesHealthID > 0 then
            quest:RemoveQuestInfoElement(jamesHealthID)
            jamesHealthID = 0
        end
    end
end

local function cleanupTimer(quest)
    if shoutForHelpTimerId >= 0 then
        quest:DeregisterTimer(shoutForHelpTimerId)
        shoutForHelpTimerId = -1
    end
end

function Main(quest, me)
    if not quest:NewScriptFrame() then cleanupTimer(quest); return end
    if not quest:IsAlive(me) then OnPredicateFail(quest, me); cleanupTimer(quest); return end

    if not acquireControlHighest(quest, me) then
        OnPredicateFail(quest, me)
        cleanupTimer(quest)
        return
    end

    quest:MiniMapAddMarker(me, "HUD_ORB_GREEN_SMALL")
    quest:CreateThread("CheckJamesKilled")

    local imprisonedFX = quest:CreateEffectAtPos("NYMPH_CAGE_IDLE", me:GetPos(), 0.0, false, false)
    quest:ActivateQuest("Q_HobbeCaveBarrier")

    if not quest:GetStateBool("DoneIntro") then
        while not quest:GetStateBool("ReleaseBrat") do
            if not quest:NewScriptFrame() or not quest:IsAlive(me) then
                OnPredicateFail(quest, me)
                cleanupTimer(quest)
                return
            end

            if quest:GetStateBool("BratInCutscene") then
                me:ReleaseControl()
                while quest:GetStateBool("BratInCutscene") do
                    if not quest:NewScriptFrame() or not quest:IsAlive(me) then
                        OnPredicateFail(quest, me)
                        cleanupTimer(quest)
                        return
                    end
                end
                if not acquireControlHighest(quest, me) then
                    OnPredicateFail(quest, me)
                    cleanupTimer(quest)
                    return
                end
            elseif (quest:GetTimer(shoutForHelpTimerId) or 0) <= 0 then
                local hero = quest:GetHero()
                if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 40.0) then
                    quest:SetTimer(shoutForHelpTimerId, 7)
                    local convoId = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(convoId, hero)
                    quest:AddLineToConversation(convoId, "TEXT_QST_036_JAMES_SHOUTS_FOR_HELP", me, hero, false)
                end
            end

            if quest:GetStateBool("DoneIntro") then
                break
            end
        end
    end

    if quest:GetStateBool("NymphAngry") then
        ensureJamesHealthBar(quest, me)
    end

    while not quest:GetStateBool("ReleaseBrat") do
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            OnPredicateFail(quest, me)
            cleanupTimer(quest)
            return
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            local hero = quest:GetHero()
            if (quest:GetHealth(me) or 0) > 0.0 and hero and not hero:IsNull() then
                me:Speak(hero, "TEXT_QST_036_JAMES_SPEAKS_WHILE_IMPRISONED_10", GROUP_SELECT_NONE, false, true, false)
            end
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        elseif (quest:GetTimer(shoutForHelpTimerId) or 0) <= 0 then
            local hero = quest:GetHero()
            if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 40.0) then
                quest:SetTimer(shoutForHelpTimerId, 7)
                local convoId = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(convoId, hero)
                quest:AddLineToConversation(convoId, "TEXT_QST_036_JAMES_SHOUTS_FOR_HELP", me, hero, false)
            end
        end

        if quest:GetStateBool("NymphAngry") then
            ensureJamesHealthBar(quest, me)
        end
    end

    cleanupTimer(quest)

    quest:SetStateInt("HobbesToSpawn", 8)
    local activeQuest = quest:GetActiveQuestName()
    if activeQuest == "" then activeQuest = "Q_HobbeCave" end
    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_HOBBE_CAVE_OBJECTIVE_04", "GrannysHouse", "Greatwood")

    if imprisonedFX and not imprisonedFX:IsNull() then
        quest:RemoveThing(imprisonedFX, false, true)
    end
    quest:DeactivateQuest("Q_HobbeCaveBarrier", 0)
    quest:CreateEffectAtPos("NYMPH_CAGE_FADE", me:GetPos(), 0.0, false, false)

    quest:SetIsPushableByHero(me, true)
    quest:SetIsThingForcePushable(me, true)
    quest:EntitySetAsRespondToHit(me, true)
    quest:EntitySetAsDamageable(me, true)
    quest:EntitySetAsKillable(me, true, true)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, true)
    if not quest:Pause(0.4) then return end

    local hero = quest:GetHero()
    if not quest:GetStateBool("BratReturned") then
        if hero and not hero:IsNull() then
            quest:EntityFollowThing(me, hero, 1.0, true)
            quest:SetEntityAsRegionFollowing(hero, me, true)
        end
        quest:EntitySetOpinionReactionsEnabled(me, false)
        me:ReleaseControl()

        if not quest:GetStateBool("NymphAngry") then
            ensureJamesHealthBar(quest, me)
        end

        if not quest:Pause(3.0) then return end
        quest:EntitySetOpinionReactionsEnabled(me, true)
    end

    local pointToLeadTo = nil
    local setOnce = false

    while not quest:GetStateBool("BratReturned") do
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            OnPredicateFail(quest, me)
            return
        end

        hero = quest:GetHero()

        if quest:MsgOnRegionLoaded() then
            pointToLeadTo = quest:GetThingWithScriptName("BoyLeadsHero")
            if pointToLeadTo and not pointToLeadTo:IsNull() and quest:IsAlive(pointToLeadTo) then
                quest:EntityStopFollowing(me)
            else
                me:ReleaseControl()
                if hero and not hero:IsNull() then
                    quest:EntityFollowThing(me, hero, 1.0, true)
                end
            end
            if hero and not hero:IsNull() then
                quest:SetEntityAsRegionFollowing(hero, me, true)
            end
        end

        if not reachedGrannysHouse and quest:IsRegionLoaded("GrannysHouse") then
            reachedGrannysHouse = true
            quest:SheatheHeroWeapons()
            local jamesOutroPos = quest:GetThingWithScriptName("M_JamesJamesOutro")
            local heroOutroPos  = quest:GetThingWithScriptName("M_HeroJamesOutro")
            if jamesOutroPos and not jamesOutroPos:IsNull() then
                quest:EntityTeleportToThing(me, jamesOutroPos, false)
            end
            if heroOutroPos and not heroOutroPos:IsNull() and hero and not hero:IsNull() then
                quest:EntityTeleportToThing(hero, heroOutroPos, false)
            end

            me:ReleaseControl()
            quest:PauseAllNonScriptedEntities(true)
            quest:RunCutsceneWithSetup("CS_HOBBE_CAVE_JAMES_OUTRO", { James = me, Hero = hero }, nil, false, true, false, nil)
            pointToLeadTo = quest:GetThingWithScriptName("BoyLeadsHero")
            quest:PauseAllNonScriptedEntities(false)
        end

        if not setOnce and quest:IsRegionLoaded("Greatwood") then
            pointToLeadTo = quest:GetThingWithScriptName("BoyLeadsHero")
            setOnce = true
        end

        if pointToLeadTo and not pointToLeadTo:IsNull() and quest:IsAlive(pointToLeadTo) then
            if not acquireControlHighest(quest, me) then
                OnPredicateFail(quest, me)
                return
            end

            local bLeadHeroToPointLatch = false
            local currentlyRunning = false
            me:ClearCommands()
            me:MoveToPosition_NonBlocking(pointToLeadTo:GetPos(), 1.0, ENTITY_MOVE_RUN)

            while pointToLeadTo and not pointToLeadTo:IsNull() and quest:IsAlive(pointToLeadTo)
                and quest:IsDistanceBetweenThingsOver(me, pointToLeadTo, 2.0) do
                if not quest:NewScriptFrame() or not quest:IsAlive(me) then
                    OnPredicateFail(quest, me)
                    return
                end

                if quest:GetStateInt("WaitForJamesReleased") == 1 then
                    me:ReleaseControl()
                    quest:SetStateInt("WaitForJamesReleased", 2)
                    while quest:GetStateInt("WaitForJamesReleased") ~= 3 do
                        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
                            OnPredicateFail(quest, me)
                            return
                        end
                    end
                    if not acquireControlHighest(quest, me) then
                        OnPredicateFail(quest, me)
                        return
                    end
                end

                hero = quest:GetHero()
                local pointPos = pointToLeadTo:GetPos()
                local jamesToPt = quest:GetDistanceBetweenThingAndPos(me, pointPos)
                local heroToPt  = (hero and not hero:IsNull()) and quest:GetDistanceBetweenThingAndPos(hero, pointPos) or 0.0
                local jamesAhead = heroToPt > jamesToPt

                if (hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 9.0)) or not jamesAhead then
                    if (hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 6.5)) or not jamesAhead then
                        if not currentlyRunning then
                            me:ClearCommands()
                            me:MoveToPosition_NonBlocking(pointPos, 1.0, ENTITY_MOVE_RUN)
                            currentlyRunning = true
                        end
                    elseif hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 8.0) then
                        if currentlyRunning then
                            me:ClearCommands()
                            me:MoveToPosition_NonBlocking(pointPos, 1.0, ENTITY_MOVE_WALK)
                            currentlyRunning = false
                        end
                    end
                    bLeadHeroToPointLatch = false
                else
                    me:ClearCommands()
                    me:ClearAllActions()
                    if not bLeadHeroToPointLatch then
                        if hero and not hero:IsNull() then
                            quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                        end
                        local convoId = quest:AddNewConversation(me, false, false)
                        quest:AddPersonToConversation(convoId, hero)
                        quest:AddLineToConversation(convoId, pointToLeadTo:GetDataString(), me, hero, false)
                        if not quest:Pause(1.0) then return end
                        bLeadHeroToPointLatch = true
                    end
                end
            end

            local exitKey = (pointToLeadTo and not pointToLeadTo:IsNull()) and (pointToLeadTo:GetDataString() .. "_REACHED_EXIT") or ""
            if exitKey ~= "" and exitKey ~= "_REACHED_EXIT" then
                local convoId = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(convoId, hero)
                quest:AddLineToConversation(convoId, exitKey, me, hero, false)
            end
            pointToLeadTo = nil
        end
    end

    quest:EntityStopFollowing(me)
    hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:SetEntityAsRegionFollowing(hero, me, false)
    end
    if jamesHealthID > 0 then
        quest:RemoveQuestInfoElement(jamesHealthID)
        jamesHealthID = 0
    end

    while not quest:GetStateBool("MissionSucceeded") do
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            OnPredicateFail(quest, me)
            return
        end
    end

    local inHouse = quest:GetThingWithScriptName("M_InHouse")
    local leaving = quest:GetThingWithScriptName("M_JamesLeaves")

    me:ReleaseControl()
    if not acquireControlHighest(quest, me) then
        OnPredicateFail(quest, me)
        return
    end

    if inHouse and not inHouse:IsNull() then
        local inHousePos = inHouse:GetPos()
        while quest:IsDistanceBetweenThingsOver(me, inHouse, 2.0) do
            me:MoveToPosition_NonBlocking(inHousePos, 0.0, ENTITY_MOVE_RUN)
            while me:IsPerformingScriptTask() do
                if not quest:NewScriptFrame() or not quest:IsAlive(me) then
                    return
                end
            end
            if not quest:NewScriptFrame() or not quest:IsAlive(me) then
                return
            end
        end
    end

    if not quest:Pause(5.0) then return end

    if leaving and not leaving:IsNull() then
        local leavingPos = leaving:GetPos()
        while quest:IsDistanceBetweenThingsOver(me, leaving, 2.0) do
            me:MoveToPosition_NonBlocking(leavingPos, 0.0, ENTITY_MOVE_RUN)
            while me:IsPerformingScriptTask() do
                if not quest:NewScriptFrame() or not quest:IsAlive(me) then
                    return
                end
            end
            if not quest:NewScriptFrame() or not quest:IsAlive(me) then
                return
            end
        end
    end

    quest:FadeOutAndKillEntity(me, true, 1.0, true)
end
