-- NOVI_AffairWoman.lua
-- Entity script for NOVI_AffairWoman (Woman having an affair behind the houses)
-- Functional parity port of NScript::CQ_NewOakValeIntroScript::CNOVI_AffairWoman (Q_NewOakValeIntro.c)

local BD_VIOLENCE = 2
local MORALITY_CHANGE_PER_DEED = 0.001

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

function Init(quest, me)
    quest:Log("NOVI_AffairWoman: Init() started.")
    me:TakeExclusiveControl()
    quest:EntitySetAsDamageable(me, false)
    quest:EntitySetAsKillable(me, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:SetIsPushableByHero(me, false)
    quest:EntitySetAsUseMovementInActions(me, false)
end

function Main(quest, me)
    quest:Log("NOVI_AffairWoman: Main() started.")

    if not quest:NewScriptFrame(me) then return end

    me:TakeExclusiveControl()
    while not me:AcquireControl() do
        if not quest:NewScriptFrame(me) then return end
    end

    local hero = quest:GetHero()
    local affairWife = quest:GetThingWithScriptName("NOVI_AffairWife")
    local affairMan = quest:GetThingWithScriptName("NOVI_AffairMan")
    local homePos = me:GetPos()

    while true do
        if not affairWife then
            affairWife = quest:GetThingWithScriptName("NOVI_AffairWife")
        end
        if not affairMan then
            affairMan = quest:GetThingWithScriptName("NOVI_AffairMan")
        end

        -- Position tether (only walk back if moved > 2.0m away from home)
        if homePos and quest:GetDistanceBetweenThingAndPos(me, homePos) > 2.0 then
            while quest:GetDistanceBetweenThingAndPos(me, homePos) > 2.0 do
                me:MoveToPosition(homePos, 0.0)
                while me:IsPerformingTask() do
                    if not quest:NewScriptFrame(me) then
                        me:ReleaseControl()
                        return
                    end
                end
                if not quest:NewScriptFrame(me) then
                    me:ReleaseControl()
                    return
                end
            end
        end

        local wasHit = me:MsgIsHitByHero() or me:MsgIsHitByAnySpecialAbilityFromHero()
        if wasHit and not me:MsgIsHitByHealLifeFromHero() then
            me:ClearAllActions()
            me:ClearCommands()
            quest:SetStateBool("TalkingToWoman", true)
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if quest:GetHealth(me) > 0.0 and hero then
                me:Speak(hero, "TEXT_QST_048_AFFAIRWOMAN_ON_HIT", 0, false, true, false)
                while me:IsPerformingTask() do
                    if not quest:NewScriptFrame(me) then
                        quest:PauseAllNonScriptedEntities(false)
                        me:ReleaseControl()
                        return
                    end
                end
            end

            AddBadDeed(quest, BD_VIOLENCE)
            quest:SetStateBool("TalkingToWoman", false)
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

        elseif me:IsTalkedToByHero() then
            me:ClearAllActions()
            me:ClearCommands()
            quest:SetStateBool("TalkingToWoman", true)

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if affairMan and hero then
                quest:EntitySetFacingAngleTowardsThing(affairMan, hero, false)
            end

            if quest:GetHealth(me) > 0.0 and hero then
                me:Speak(hero, "TEXT_QST_048_AFFAIRWOMAN_BUSY", 0, false, true, false)
                while me:IsPerformingTask() do
                    if not quest:NewScriptFrame(me) then
                        quest:PauseAllNonScriptedEntities(false)
                        me:ReleaseControl()
                        return
                    end
                end
            end

            if affairMan then
                quest:EntitySetFacingAngleTowardsThing(me, affairMan, false)
                quest:EntitySetFacingAngleTowardsThing(affairMan, me, false)
            end

            quest:SetStateBool("TalkingToWoman", false)
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end

        -- Kiss & Hug response to AffairMan
        if quest:GetStateBool("ReceiveKiss") and not me:IsPerformingTask() then
            me:PlayAnimation("RECEIVE_KISS", false, false, true)
            quest:SetStateBool("ReceiveKiss", false)
        end

        if quest:GetStateBool("ReceiveHug") and not me:IsPerformingTask() then
            me:PlayAnimation("RECEIVE_HUG", false, false, true)
            quest:SetStateBool("ReceiveHug", false)
        end

        -- Wife catch confrontation: woman flees Oakvale
        if affairWife and quest:GetDistanceBetweenThings(me, affairWife) < 5.0 then
            local runOffPoint = quest:GetThingWithScriptName("AffairWomanRunOffPoint")
            quest:EntitySetAsUseMovementInActions(me, true)
            quest:SetIsPushableByHero(me, true)

            if runOffPoint then
                local runPos = runOffPoint:GetPos()
                if runPos then
                    while quest:GetDistanceBetweenThingAndPos(me, runPos) > 2.0 do
                        me:MoveToPosition(runPos, 0.0, 1)
                        while me:IsPerformingTask() do
                            if not quest:NewScriptFrame(me) then
                                me:ReleaseControl()
                                return
                            end
                        end
                        if not quest:NewScriptFrame(me) then
                            me:ReleaseControl()
                            return
                        end
                    end
                end
            end

            me:ReleaseControl()

            while quest:IsCameraPosOnScreen(me:GetPos()) do
                if not quest:NewScriptFrame(me) then return end
            end

            quest:RemoveThing(me, false, true)
            break
        end

        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            break
        end
    end
end
