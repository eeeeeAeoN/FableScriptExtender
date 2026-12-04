-- TalkingTrader1.lua
-- Entity script for TalkingTrader1 in FisherCreek
-- Port of NScript::CV_SickChildScript::CTalkingTrader1

local HERO_ABILITY_HEAL_LIFE_SPELL = 14
local GROUP_SELECT_NONE            = 0
local SCRIPT_AI_PRIORITY_HIGHEST   = 5

local timesTalkedTo = 0
local timesHit      = 0

function Init(quest, me)
    quest:SetIsPushableByHero(me, false)
    quest:EntitySetAsAllowedToFollowHero(me, false)
    quest:SetThingHasInformation(me, false, false, false)
    quest:SetThingPersistent(me, true)
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    timesTalkedTo = 0
    timesHit = 0
end

function Main(quest, me)
    if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then return end
    end

    local saySomethingTimer = quest:RegisterTimer()

    local function cleanup()
        quest:DeregisterTimer(saySomethingTimer)
        me:ReleaseControl()
    end

    local talkToThisGuy = quest:GetThingWithScriptName("TalkingTrader2")
    local initialAngle = me:GetAngleXY()
    local thingsSaid = 0
    local lineNumber = 10

    if quest:GetStateBool("GotFishingSpotMushroom") then
        if quest:IsActiveThreadTerminating() then
            cleanup()
            return
        end
        quest:RemoveThing(me, false, true)
        cleanup()
        return
    end

    while not quest:IsActiveThreadTerminating() do
        if (quest:GetTimer(saySomethingTimer) or 0) <= 0 then
            local hero = quest:GetHero()
            if hero and talkToThisGuy
                and quest:IsDistanceBetweenThingsUnder(me, hero, 20.0)
                and quest:IsDistanceBetweenThingsUnder(me, talkToThisGuy, 10.0)
            then
                if quest:IsActiveThreadTerminating() then
                    cleanup()
                    return
                end

                local convoID = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(convoID, talkToThisGuy)

                if thingsSaid == 0 then
                    quest:AddLineToConversation(convoID, "TEXT_QST_B10_TRADERA_CHAT1_10", me, talkToThisGuy, false)
                    quest:AddLineToConversation(convoID, "TEXT_QST_B10_TRADERB_CHAT1_20", talkToThisGuy, me, false)
                    thingsSaid = thingsSaid + 1
                elseif thingsSaid == 1 then
                    quest:AddLineToConversation(convoID, "TEXT_QST_B10_TRADERA_CHAT2_10", me, talkToThisGuy, false)
                    quest:AddLineToConversation(convoID, "TEXT_QST_B10_TRADERB_CHAT2_20", talkToThisGuy, me, false)
                    thingsSaid = thingsSaid + 1
                elseif thingsSaid == 2 then
                    quest:AddLineToConversation(convoID, "TEXT_QST_B10_TRADERA_CHAT3_10", me, talkToThisGuy, false)
                    quest:AddLineToConversation(convoID, "TEXT_QST_B10_TRADERB_CHAT3_20", talkToThisGuy, me, false)
                    quest:AddLineToConversation(convoID, "TEXT_QST_B10_TRADERA_CHAT3_30", talkToThisGuy, me, false)
                    thingsSaid = thingsSaid + 1
                elseif thingsSaid == 3 then
                    quest:AddLineToConversation(convoID, "TEXT_QST_B10_TRADERA_CHAT4_10", me, talkToThisGuy, false)
                    quest:AddLineToConversation(convoID, "TEXT_QST_B10_TRADERB_CHAT4_20", talkToThisGuy, me, false)
                    thingsSaid = 0
                else
                    thingsSaid = thingsSaid + 1
                end

                if quest:IsActiveThreadTerminating() then
                    cleanup()
                    return
                end
                quest:SetTimer(saySomethingTimer, 16)
            end
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if quest:IsActiveThreadTerminating() then
                cleanup()
                return
            end

            local talkString = ""
            if timesTalkedTo == 0 then
                talkString = "TEXT_QST_B10_TRADERA_INTRO"
            elseif timesTalkedTo == 1 then
                talkString = "TEXT_QST_B10_TRADERA_REPEATA"
            elseif timesTalkedTo == 2 then
                talkString = "TEXT_QST_B10_TRADERA_REPEATB_10"
                timesTalkedTo = -1
            end
            timesTalkedTo = timesTalkedTo + 1

            local curTimer = quest:GetTimer(saySomethingTimer) or 0
            quest:SetTimer(saySomethingTimer, curTimer + 5)

            local otherAlive = talkToThisGuy and quest:IsAlive(talkToThisGuy)
            if quest:IsActiveThreadTerminating() then
                cleanup()
                return
            end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if (quest:GetHealth(me) or 0.0) > 0.0 then
                local hero = quest:GetHero()
                if hero then
                    local key = otherAlive and talkString or "TEXT_QST_B10_TRADERA_OTHERTRADERDEAD_10"
                    if key ~= "" then
                        me:Speak(hero, key, GROUP_SELECT_NONE, false, true, false)
                    end
                end
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if talkToThisGuy and not talkToThisGuy:IsNull() and quest:IsAlive(talkToThisGuy) then
                quest:EntitySetFacingAngleTowardsThing(me, talkToThisGuy, false)
            else
                quest:EntitySetFacingAngle(me, initialAngle, false)
            end

            if quest:IsActiveThreadTerminating() then
                cleanup()
                return
            end
        end

        local hitByHero = (me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO")))
            and (quest:GetHealth(me) or 0.0) > 0.0

        if hitByHero then
            if quest:IsActiveThreadTerminating() then
                cleanup()
                return
            end

            if timesHit > 2 then
                quest:EntitySetAsKillable(me, true, true)
                quest:EntitySetAsToAddToComboMultiplierWhenHit(me, true)
            end

            local fullText = "TEXT_QST_B10_TRADERA_ONHIT_" .. tostring(lineNumber)
            if not quest:TextEntryExists(fullText) then
                lineNumber = 10
                fullText = "TEXT_QST_B10_TRADERA_ONHIT_10"
            end
            lineNumber = lineNumber + 10

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if (quest:GetHealth(me) or 0.0) > 0.0 then
                local hero = quest:GetHero()
                if hero then
                    me:Speak(hero, fullText, GROUP_SELECT_NONE, false, true, false)
                end
            end

            timesHit = timesHit + 1
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if talkToThisGuy and not talkToThisGuy:IsNull() and quest:IsAlive(talkToThisGuy) then
                quest:EntitySetFacingAngleTowardsThing(me, talkToThisGuy, false)
            else
                quest:EntitySetFacingAngle(me, initialAngle, false)
            end

            if quest:IsActiveThreadTerminating() then
                cleanup()
                return
            end
        end

        if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then
            cleanup()
            return
        end
    end

    cleanup()
end
