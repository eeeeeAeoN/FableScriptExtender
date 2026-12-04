-- NOVI_BarrelThug.lua
-- Entity script for NOVI_BarrelThug (Thug bribing Hero to smash the barrels)
-- Functional parity port of NScript::CQ_NewOakValeIntroScript::CNOVI_BarrelThug (Q_NewOakValeIntro.c)

local BD_VIOLENCE = 2
local MORALITY_CHANGE_PER_DEED = 0.001

local GROUP_SELECT_NONE = 0
local GROUP_SELECT_RANDOM_NO_REPEAT = 2

local function AddBadDeed(quest, whichDeed)
    local badDeeds = (quest:GetStateInt("BadDeedsPerformed") or 0) + 1
    quest:SetStateInt("BadDeedsPerformed", badDeeds)
    local goodDeeds = quest:GetStateInt("GoodDeedsPerformed") or 0

    quest:GiveHeroMorality(-MORALITY_CHANGE_PER_DEED)

    local alreadyDone = quest:GetStateBool("WhichBadDeedsPerformed_" .. whichDeed) or false

    if badDeeds == 1 and goodDeeds == 0 then
        quest:DisplayGameInfo("TEXT_QST_048_SCRMSG_DID_FIRST_BAD_DEED")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame() then return end
        end
        quest:AddLogbookTutorialEntry("TEXT_QST_LOG_BASICS_MAP")
        quest:SetStateBool("WhichBadDeedsPerformed_" .. whichDeed, true)
        return
    end

    if not alreadyDone then
        quest:DisplayGameInfo("TEXT_QST_048_SCRMSG_DID_BAD_DEED")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame() then return end
        end
        quest:SetStateBool("WhichBadDeedsPerformed_" .. whichDeed, true)
    end
end

local function DoSpeak(quest, me, hero, speechKey, method)
    if not speechKey or speechKey == "" then return end
    method = method or GROUP_SELECT_NONE
    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    if quest:GetHealth(me) > 0.0 then
        me:Speak(hero, speechKey, method, false, true, false)
        while me:IsPerformingScriptTask() do
            if not quest:NewScriptFrame(me) then break end
        end
    end
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
end

function Init(quest, me)
    quest:Log("NOVI_BarrelThug: Init() started.")
    quest:EntitySetAsDamageable(me, false)
    quest:EntitySetAsKillable(me, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
end

function Main(quest, me)
    quest:Log("NOVI_BarrelThug: Main() started.")

    if not quest:NewScriptFrame(me) then return end

    local hero = quest:GetHero()
    local lastTimeSpoken = 9999

    -- Wait until BarrelMan leaves Hero in charge
    while not quest:GetStateBool("BarrelManLeftHeroInCharge") do
        if not quest:NewScriptFrame(me) then return end
    end

    local startMarker = quest:GetThingWithScriptName("M_WHouse_ManStart")
    if startMarker then
        quest:EntityTeleportToThing(me, startMarker)
    end

    if hero then
        quest:EntitySetFacingAngleTowardsThing(me, hero)
    end

    quest:Pause(3.0)

    me:AcquireControl(5)
    DoSpeak(quest, me, hero, "TEXT_QST_048_BARRELTHUG_EXPLAIN", GROUP_SELECT_NONE)

    if hero then
        me:FollowThing(hero, 1.0, false)
    end

    while true do
        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end

        -- Check if attacked by hero
        local wasHit = me:MsgIsHitByHero() or me:MsgIsHitByAnySpecialAbilityFromHero()
        if wasHit and not me:MsgIsHitByHealLifeFromHero() then
            if hero then
                quest:EntitySetThingAsAllyOfThing(me, hero)
                quest:EntitySetThingAsAllyOfThing(hero, me)
            end
            AddBadDeed(quest, BD_VIOLENCE)
            DoSpeak(quest, me, hero, "TEXT_QST_048_BARRELTHUG_WHY_HIT", GROUP_SELECT_NONE)
        end

        -- Check if talked to by hero
        if me:IsTalkedToByHero() then
            -- Release and re-acquire control to stop active FollowThing task
            me:ReleaseControl()
            while not me:AcquireControl(5) do
                if not quest:NewScriptFrame(me) then return end
            end
            me:ClearCommands()

            if hero then
                quest:EntitySetFacingAngleTowardsThing(me, hero)
            end

            local barrelManReturned = quest:GetStateBool("BarrelManSpokenToHeroOnReturn")
            local barrelsBroken = quest:GetStateBool("BarrelBrokenPersistent")

            if barrelManReturned then
                if barrelsBroken then
                    DoSpeak(quest, me, hero, "TEXT_QST_048_BARRELTHUG_OUTRO", GROUP_SELECT_NONE)
                else
                    DoSpeak(quest, me, hero, "TEXT_QST_048_BARRELTHUG_WHY_NOT_SMASH", GROUP_SELECT_NONE)
                end
                me:ClearCommands()
                me:ReleaseControl()
                break
            else
                if barrelsBroken then
                    DoSpeak(quest, me, hero, "TEXT_QST_048_BARRELTHUG_SCRMSG_WELLDONE", GROUP_SELECT_RANDOM_NO_REPEAT)
                else
                    DoSpeak(quest, me, hero, "TEXT_QST_048_BARRELTHUG_SCRMSG_TEMPT", GROUP_SELECT_RANDOM_NO_REPEAT)
                end

                if hero then
                    me:AcquireControl(5)
                    me:FollowThing(hero, 1.0, false)
                else
                    me:ReleaseControl()
                end
            end
        else
            -- Ambient countdown lines during barrel watching
            local watchTimer = quest:GetStateInt("WatchTimer")
            local timerVal = (watchTimer and quest:GetTimer(watchTimer)) or 0
            local barrelManReturned = quest:GetStateBool("BarrelManSpokenToHeroOnReturn")
            local barrelsBroken = quest:GetStateBool("BarrelBrokenPersistent")

            if not barrelManReturned and timerVal > 0 then
                local lineToSay = nil
                if barrelsBroken then
                    if timerVal < 10 and lastTimeSpoken > 10 then
                        lineToSay = "TEXT_QST_048_BARRELTHUG_SCRMSG_WELLDONE_10"
                    elseif timerVal < 25 and lastTimeSpoken > 25 then
                        lineToSay = "TEXT_QST_048_BARRELTHUG_SCRMSG_WELLDONE_20"
                    elseif timerVal < 35 and lastTimeSpoken > 35 then
                        lineToSay = "TEXT_QST_048_BARRELTHUG_SCRMSG_WELLDONE_30"
                    elseif timerVal < 45 and lastTimeSpoken > 45 then
                        lineToSay = "TEXT_QST_048_BARRELTHUG_SCRMSG_WELLDONE_40"
                    end
                else
                    if timerVal < 10 and lastTimeSpoken > 10 then
                        lineToSay = "TEXT_QST_048_BARRELTHUG_SCRMSG_TEMPT_10"
                    elseif timerVal < 20 and lastTimeSpoken > 20 then
                        lineToSay = "TEXT_QST_048_BARRELTHUG_SCRMSG_TEMPT_20"
                    elseif timerVal < 25 and lastTimeSpoken > 25 then
                        lineToSay = "TEXT_QST_048_BARRELTHUG_SCRMSG_TEMPT_30"
                    elseif timerVal < 30 and lastTimeSpoken > 30 then
                        lineToSay = "TEXT_QST_048_BARRELTHUG_SCRMSG_TEMPT_40"
                    elseif timerVal < 34 and lastTimeSpoken > 34 then
                        lineToSay = "TEXT_QST_048_BARRELTHUG_SCRMSG_TEMPT_50"
                    elseif timerVal < 38 and lastTimeSpoken > 38 then
                        lineToSay = "TEXT_QST_048_BARRELTHUG_SCRMSG_TEMPT_60"
                    elseif timerVal < 45 and lastTimeSpoken > 45 then
                        lineToSay = "TEXT_QST_048_BARRELTHUG_SCRMSG_TEMPT_70"
                    end
                end

                if lineToSay and hero then
                    local convID = quest:AddNewConversation(me, 0, 0)
                    quest:AddPersonToConversation(convID, hero)
                    quest:AddLineToConversation(convID, lineToSay, false, me, hero)
                    lastTimeSpoken = timerVal
                end
            end
        end

        local barrelManReturned = quest:GetStateBool("BarrelManSpokenToHeroOnReturn")
        if barrelManReturned then
            me:ClearCommands()
            me:ReleaseControl()
            break
        end
    end
end


