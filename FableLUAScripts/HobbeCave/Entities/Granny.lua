-- Granny.lua
-- Entity script for Granny in Q_HobbeCave
-- Port of NScript::CQ_HobbeCaveScript::CGranny

local SCRIPT_AI_PRIORITY_HIGH    = 3
local SCRIPT_AI_PRIORITY_HIGHEST = 5
local GROUP_SELECT_NONE          = 0

local introducedMyself = false
local timesTalkedTo    = 0
local waitingOutside   = false

local function acquireControlHighest(quest, me)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            return false
        end
    end
    return true
end

function Init(quest, me)
    introducedMyself = false
    timesTalkedTo    = 0
    waitingOutside   = false

    quest:SetIsPushableByHero(me, false)
    quest:SetIsThingForcePushable(me, false)
    quest:EntitySetAsRespondToHit(me, false)
    quest:EntitySetAsDamageable(me, false)
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
end

function OnPersist(quest, me, context)
    introducedMyself = quest:PersistTransferBool(context, "IntroducedMyself", introducedMyself)
    timesTalkedTo    = quest:PersistTransferInt(context, "TimesTalkedTo", timesTalkedTo)
    waitingOutside   = quest:PersistTransferBool(context, "WaitingOutside", waitingOutside)
end

function OnPredicateFail(quest, me)
    if me:MsgIsKilledBy("") then
        quest:SetStateInt("ReasonForFailure", 0)
        quest:SetStateBool("MissionFailed", true)
    end
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end
    if not quest:IsAlive(me) then
        OnPredicateFail(quest, me)
        return
    end

    if not acquireControlHighest(quest, me) then
        OnPredicateFail(quest, me)
        return
    end

    local house      = quest:GetThingWithScriptName("GrannysHouse")
    local houseDoors = quest:GetThingWithScriptName("GrannysHouseDoor")
    if houseDoors and not houseDoors:IsNull() then
        quest:SetThingPersistent(houseDoors, true)
    end
    quest:MiniMapAddMarker(me, "HUD_ORB_GREEN_SMALL")

    while not quest:GetStateBool("BratReturned") do
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            me:ReleaseControl()
            OnPredicateFail(quest, me)
            return
        end

        if houseDoors and not houseDoors:IsNull() and quest:IsAlive(houseDoors) then
            while true do
                if houseDoors:MsgIsUsedByHero() then
                    break
                end
                if not houseDoors:IsAlive() then
                    break
                end
                if quest:GetStateBool("ReleaseBrat") then
                    local james = quest:GetThingWithScriptName("James")
                    if james and not james:IsNull() and quest:IsAlive(james) then
                        if not waitingOutside then
                            if houseDoors and not houseDoors:IsNull() and quest:IsAlive(houseDoors) then
                                quest:OpenDoor(houseDoors)
                            end
                            local talkPos = quest:GetThingWithScriptName("HeroTalkPos")
                            if talkPos and not talkPos:IsNull() then
                                quest:EntityTeleportToThing(me, talkPos, false)
                            end
                            local hero = quest:GetHero()
                            if hero and not hero:IsNull() then
                                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                            end
                            quest:MiniMapRemoveMarker(me)
                            quest:SetThingHasInformation(me, false, false, false)
                            waitingOutside = true
                        end

                        while not me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") do
                            if not quest:NewScriptFrame() or not quest:IsAlive(me) then
                                me:ReleaseControl()
                                OnPredicateFail(quest, me)
                                return
                            end
                            if not me:IsPerformingScriptTask() then
                                local hero = quest:GetHero()
                                if hero and not hero:IsNull() then
                                    quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                                end
                            end
                        end
                        break
                    end
                end
                if not quest:NewScriptFrame() or not quest:IsAlive(me) then
                    me:ReleaseControl()
                    OnPredicateFail(quest, me)
                    return
                end
            end
        else
            while not me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") do
                if not quest:NewScriptFrame() or not quest:IsAlive(me) then
                    me:ReleaseControl()
                    OnPredicateFail(quest, me)
                    return
                end
            end
        end

        me:ReleaseControl()
        if not acquireControlHighest(quest, me) then
            OnPredicateFail(quest, me)
            return
        end

        local hero = quest:GetHero()

        if not introducedMyself and not quest:GetStateBool("ReleaseBrat") then
            me:ReleaseControl()

            local actors = {
                Hero   = hero,
                Granny = me,
            }
            if hero and not hero:IsNull() and not quest:IsObjectInThingsPossession("OBJECT_HEXAGON_DOOR_KEY", hero) then
                quest:RunCutsceneWithSetup("CS_HOBBE_CAVE_GRANNY_INTRO_HERONOKEY", actors, nil, false, true, true, nil)
            else
                quest:RunCutsceneWithSetup("CS_HOBBE_CAVE_GRANNY_INTRO", actors, nil, false, true, true, nil)
            end

            if not acquireControlHighest(quest, me) then
                OnPredicateFail(quest, me)
                return
            end

            local activeQuest = quest:GetActiveQuestName()
            if activeQuest == "" then activeQuest = "Q_HobbeCave" end
            quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_HOBBE_CAVE_OBJECTIVE_02", "HobbeCaveEntranceTunnel", "Greatwood")
            introducedMyself = true
        else
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            local james = quest:GetThingWithScriptName("James")
            if quest:GetStateBool("ReleaseBrat") and james and not james:IsNull() and quest:IsAlive(james) then
                local endPos = quest:GetThingWithScriptName("HeroEndPos")
                if endPos and not endPos:IsNull() and hero and not hero:IsNull() then
                    quest:EntityTeleportToThing(hero, endPos, false)
                end
                if hero and not hero:IsNull() then
                    quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                end
                if (quest:GetHealth(me) or 0) > 0.0 and hero and not hero:IsNull() then
                    me:Speak(hero, "TEXT_QST_036_GRANNY_OUTRO_10", GROUP_SELECT_NONE, false, true, false)
                end
                quest:SetStateBool("BratReturned", true)
                quest:SetStateBool("MissionSucceeded", true)
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                break
            else
                local talkPos = quest:GetThingWithScriptName("HeroTalkPos")
                if talkPos and not talkPos:IsNull() and hero and not hero:IsNull() then
                    quest:EntityTeleportToThing(hero, talkPos, false)
                end
                if hero and not hero:IsNull() then
                    quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                end

                if timesTalkedTo == 0 then
                    if houseDoors and not houseDoors:IsNull() and quest:IsAlive(houseDoors) then
                        quest:OpenDoor(houseDoors)
                    end
                    if not quest:Pause(0.3) then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        return
                    end
                    if (quest:GetHealth(me) or 0) > 0.0 and hero and not hero:IsNull() then
                        me:Speak(hero, "TEXT_QST_036_GRANNY_TALK_SECOND_TIME_10", GROUP_SELECT_NONE, false, true, false)
                    end
                else
                    if (quest:GetHealth(me) or 0) > 0.0 and hero and not hero:IsNull() then
                        me:Speak(hero, "TEXT_QST_036_GRANNY_TALK_REPEATS_10", GROUP_SELECT_NONE, false, true, false)
                    end
                end

                timesTalkedTo = timesTalkedTo + 1
                quest:CameraResetToViewBehindHero(0.1)
                if houseDoors and not houseDoors:IsNull() and quest:IsAlive(houseDoors) then
                    quest:CloseDoor(houseDoors)
                end
                if not quest:Pause(0.4) then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    return
                end
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            end
        end
    end

    if not quest:IsAlive(me) then
        me:ReleaseControl()
        OnPredicateFail(quest, me)
        return
    end

    quest:ClearThingHasInformation(me)
    quest:SetIsPushableByHero(me, true)
    quest:SetIsThingForcePushable(me, true)
    quest:EntitySetAsRespondToHit(me, true)
    quest:EntitySetAsDamageable(me, true)
    quest:EntitySetAsKillable(me, true, true)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, true)
    quest:EntitySetAsAllowedToFollowHero(me, true)
    quest:EntitySetAsMarryable(me, true)

    me:ReleaseControl()
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGH) do
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            OnPredicateFail(quest, me)
            return
        end
    end

    local grandson = quest:GetThingWithScriptName("James")
    local runToPos = quest:GetThingWithScriptName("M_InHouse")
    local shoutDelayTimer = quest:RegisterTimer()
    quest:SetTimer(shoutDelayTimer, 0)

    local grandsonGotClose      = false
    local saidComingTowardsConv = false
    if grandson and not grandson:IsNull() then
        quest:EntityForceToLookAtThing(me, grandson)
    end

    while grandson and not grandson:IsNull() and quest:IsAlive(grandson) do
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            quest:DeregisterTimer(shoutDelayTimer)
            me:ReleaseControl()
            OnPredicateFail(quest, me)
            return
        end

        if not grandsonGotClose and runToPos and not runToPos:IsNull() and quest:IsDistanceBetweenThingsUnder(runToPos, grandson, 4.0) then
            quest:EntitySetFacingAngleTowardsThing(me, grandson, false)
            local convoId = quest:AddNewConversation(me, false, false)
            local hero = quest:GetHero()
            quest:AddPersonToConversation(convoId, hero)
            quest:AddPersonToConversation(convoId, grandson)
            quest:AddLineToConversation(convoId, "TEXT_QST_036_GRANNY_JAMES_IN_HOUSE_10", me, grandson, false)
            quest:AddLineToConversation(convoId, "TEXT_QST_036_GRANNY_JAMES_IN_HOUSE_30", me, grandson, false)
            quest:AddLineToConversation(convoId, "TEXT_QST_036_GRANNY_JAMES_IN_HOUSE_40", me, grandson, false)
            quest:AddLineToConversation(convoId, "TEXT_QST_036_GRANNY_JAMES_IN_HOUSE_20", me, grandson, false)
            while quest:IsConversationActive(convoId) do
                if not quest:NewScriptFrame() or not quest:IsAlive(me) then
                    quest:DeregisterTimer(shoutDelayTimer)
                    me:ReleaseControl()
                    OnPredicateFail(quest, me)
                    return
                end
            end
            grandsonGotClose = true
            quest:SetTimer(shoutDelayTimer, 1)
        elseif (quest:GetTimer(shoutDelayTimer) or 0) == 0 then
            if grandsonGotClose then
                quest:EntitySetFacingAngleTowardsThing(me, grandson, false)
                local convoId = quest:AddNewConversation(me, false, false)
                local hero = quest:GetHero()
                quest:AddPersonToConversation(convoId, hero)
                quest:AddPersonToConversation(convoId, grandson)
                quest:AddLineToConversation(convoId, "TEXT_QST_036_GRANNY_JAMES_LEAVING", me, grandson, false)
                quest:SetTimer(shoutDelayTimer, 8)
            elseif not saidComingTowardsConv then
                quest:EntitySetFacingAngleTowardsThing(me, grandson, false)
                local convoId = quest:AddNewConversation(me, false, false)
                local hero = quest:GetHero()
                quest:AddPersonToConversation(convoId, hero)
                quest:AddPersonToConversation(convoId, grandson)
                quest:AddLineToConversation(convoId, "TEXT_QST_036_GRANNY_JAMES_COMING_TOWARDS", me, grandson, false)
                quest:SetTimer(shoutDelayTimer, 4)
                saidComingTowardsConv = true
            end
        end
    end

    quest:EntityResetForceToLookAt(me)
    me:ReleaseControl()
    quest:DeregisterTimer(shoutDelayTimer)

    while quest:NewScriptFrame() do
        if not quest:IsAlive(me) then
            OnPredicateFail(quest, me)
            return
        end
    end
end
