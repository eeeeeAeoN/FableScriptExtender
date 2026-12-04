-- NOVI_Guard.lua
-- Entity script for NOVI_Guard (Oakvale guards during intro)
-- Functional parity port of NScript::CQ_NewOakValeIntroScript::CNOVI_Guard (Q_NewOakValeIntro.c)

local BD_BARREL_BREAKING     = 0
local BD_DERELICTION_OF_DUTY = 1
local BD_VIOLENCE            = 2
local BD_TEDDY_TO_BULLY      = 3
local BD_CONCEALED_AFFAIR    = 4

local approach_ranges = { 0.0, 5.0, 10.0, 15.0 }
local close_range = 3.0

local function SpeakLine(quest, me, hero, key)
    if not key or key == "" then return end
    if quest:GetHealth(me) > 0.0 then
        me:Speak(hero, key, 0, false, true, false)
        while me:IsPerformingTask() do
            if not quest:NewScriptFrame(me) then break end
        end
    end
end

local function ReadBadDeeds(quest, me, hero)
    if quest:GetStateBool("WhichBadDeedsPerformed_" .. BD_BARREL_BREAKING) then
        SpeakLine(quest, me, hero, "TEXT_QST_048_GUARD_CRIME_BARREL_BREAKING")
    end
    if quest:GetStateBool("WhichBadDeedsPerformed_" .. BD_DERELICTION_OF_DUTY) then
        SpeakLine(quest, me, hero, "TEXT_QST_048_GUARD_CRIME_DERELICTION_OF_DUTY")
    end
    if quest:GetStateBool("WhichBadDeedsPerformed_" .. BD_VIOLENCE) then
        SpeakLine(quest, me, hero, "TEXT_QST_048_GUARD_CRIME_VIOLENCE")
    end
    if quest:GetStateBool("WhichBadDeedsPerformed_" .. BD_TEDDY_TO_BULLY) then
        SpeakLine(quest, me, hero, "TEXT_QST_048_GUARD_CRIME_TEDDY_TO_BULLY")
    end
    if quest:GetStateBool("WhichBadDeedsPerformed_" .. BD_CONCEALED_AFFAIR) then
        SpeakLine(quest, me, hero, "TEXT_QST_048_GUARD_CRIME_CONCEALED_AFFAIR")
    end
end

function Init(quest, me)
    quest:Log("NOVI_Guard: Init() started.")
    quest:EntitySetAsDamageable(me, false)
    quest:EntitySetAsKillable(me, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)

    local homePos = me:GetPos()
    if homePos then
        quest:SetWanderCentrePoint(me, homePos)
    end
    quest:SetWanderMinDistance(me, 0.0)
    quest:SetWanderMaxDistance(me, 6.0)
    quest:SetScriptingStateGroup(me, 4)
    quest:EntitySheatheWeapons(me, false)
end

function Main(quest, me)
    quest:Log("NOVI_Guard: Main() started.")

    if not quest:NewScriptFrame(me) then return end

    local hero = quest:GetHero()

    while true do
        if not me:IsAlive() or quest:GetHealth(me) <= 0 then
            me:ReleaseControl()
            return
        end

        local badDeeds = quest:GetStateInt("BadDeedsPerformed") or 0
        local guardsDealt = quest:GetStateInt("GuardsDealtWithBadDeeds") or 0

        if badDeeds - guardsDealt > 0 and hero then
            local idx = badDeeds
            if idx > 3 then idx = 3 end
            local approachDist = approach_ranges[idx + 1]

            if quest:GetDistanceBetweenThings(me, hero) < approachDist then
                quest:EntitySetThingAsAllyOfThing(me, hero)
                quest:EntitySetThingAsAllyOfThing(hero, me)

                me:AcquireControl()

                if quest:GetDistanceBetweenThings(me, hero) >= close_range then
                    quest:EntitySetFacingAngleTowardsThing(me, hero)
                    local convoID = quest:StartAmbientConversation(me, hero)
                    quest:AddLineToConversation(convoID, "TEXT_QST_048_SCRMSG_GUARD_GOING_AFTER", me, hero)
                    me:FollowThing(hero, 1.0, true)
                end

                while quest:GetDistanceBetweenThings(me, hero) >= close_range do
                    if not me:IsAlive() or quest:GetHealth(me) <= 0 then
                        me:ReleaseControl()
                        return
                    end
                    if not quest:NewScriptFrame(me) then
                        me:ReleaseControl()
                        return
                    end
                end

                quest:EntitySetCutsceneBehaviour(me, 2) -- CUTSCENE_BEHAVIOUR_NOT_PAUSED

                badDeeds = quest:GetStateInt("BadDeedsPerformed") or 0
                guardsDealt = quest:GetStateInt("GuardsDealtWithBadDeeds") or 0

                if badDeeds - guardsDealt > 0 then
                    quest:SetStateInt("GuardsDealtWithBadDeeds", badDeeds)

                    me:ReleaseControl()
                    while not me:AcquireControl(5) do
                        if not quest:NewScriptFrame(me) then return end
                    end
                    me:ClearCommands()

                    while not quest:IsHeroControlledByPlayer() do
                        if not me:IsAlive() or quest:GetHealth(me) <= 0 then
                            me:ReleaseControl()
                            return
                        end
                        if not quest:NewScriptFrame(me) then
                            me:ReleaseControl()
                            return
                        end
                    end

                    quest:StartMovieSequence()
                    quest:PauseAllNonScriptedEntities(true)
                    quest:EntitySetFacingAngleTowardsThing(me, hero)

                    if quest:GetStateBool("GuardsSpokenOnce") then
                        SpeakLine(quest, me, hero, "TEXT_QST_048_GUARD_CAUGHT_YOU_AGAIN")
                        ReadBadDeeds(quest, me, hero)
                        SpeakLine(quest, me, hero, "TEXT_QST_048_GUARD_AFTER_READ_LIST")
                    else
                        SpeakLine(quest, me, hero, "TEXT_QST_048_GUARD_CAUGHT_YOU_10")
                        SpeakLine(quest, me, hero, "TEXT_QST_048_GUARD_CAUGHT_YOU_20")
                        ReadBadDeeds(quest, me, hero)
                        SpeakLine(quest, me, hero, "TEXT_QST_048_GUARD_CAUGHT_YOU_30")
                        SpeakLine(quest, me, hero, "TEXT_QST_048_GUARD_CAUGHT_YOU_40")
                        SpeakLine(quest, me, hero, "TEXT_QST_048_GUARD_CAUGHT_YOU_50")
                        SpeakLine(quest, me, hero, "TEXT_QST_048_GUARD_CAUGHT_YOU_60")
                        quest:SetStateBool("GuardsSpokenOnce", true)
                    end

                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                end

                me:ReleaseControl()
            end
        end

        if me:IsTalkedToByHero() then
            me:ReleaseControl()
            me:AcquireControl(5)
            me:ClearCommands()
            if hero then
                quest:EntitySetFacingAngleTowardsThing(me, hero)
            end

            local convoID = quest:StartAmbientConversation(me, hero)
            local currentBad = quest:GetStateInt("BadDeedsPerformed") or 0
            local currentGood = quest:GetStateInt("GoodDeedsPerformed") or 0

            if currentBad == 0 and currentGood > 0 then
                quest:AddLineToConversation(convoID, "TEXT_QST_048_GUARD_ON_TALK_GOOD", me, hero)
            elseif currentBad > 0 then
                quest:AddLineToConversation(convoID, "TEXT_QST_048_GUARD_ON_TALK_BAD", me, hero)
            else
                quest:AddLineToConversation(convoID, "TEXT_QST_048_GUARD_ON_TALK_NEUTRAL", me, hero)
            end

            while quest:IsConversationActive(convoID) do
                if not me:IsAlive() or quest:GetHealth(me) <= 0 then
                    me:ReleaseControl()
                    return
                end
                if not quest:NewScriptFrame(me) then
                    me:ReleaseControl()
                    return
                end
            end
            me:ReleaseControl()

        else
            local wasHit = me:MsgIsHitByHero() or me:MsgIsHitByAnySpecialAbilityFromHero()
            if wasHit and not me:MsgIsHitByHealLifeFromHero() then
                if hero then
                    quest:EntitySetThingAsAllyOfThing(me, hero)
                    quest:EntitySetThingAsAllyOfThing(hero, me)
                end

                me:AcquireControl()
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)

                if quest:GetHealth(me) > 0.0 then
                    me:Speak(hero, "TEXT_QST_048_GUARD_ON_HIT", 0, false, true, false)
                end

                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                me:ReleaseControl()
            end
        end

        if not quest:NewScriptFrame(me) then break end
    end
end
