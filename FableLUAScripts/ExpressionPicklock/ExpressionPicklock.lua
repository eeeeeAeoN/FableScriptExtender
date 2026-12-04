-- ExpressionPicklock.lua
-- Expression script for Picklock
-- Functional parity port of NScript::CExpression_PicklockScript (CExpression_Picklock.c)

Quest = nil

local QUEST_NAME = "Expression_Picklock"

local MINIGAME_PICKLOCK = 4
local HERO_STAT_SKILL_STEALTH = 5
local OPINION_DEED_TYPE_CRIME_LOCKPICKING = 4

-- Game def constant
local PICKLOCK_DURATION_SECONDS = 8.0

function Init(questObject)
    Quest = questObject
    Quest:Log("ExpressionPicklock: Init phase started.")
end

function Main(questObject)
    Quest = questObject
    Quest:Log("ExpressionPicklock: Main() started.")

    local hero = Quest:GetHero()
    if not hero then
        Quest:Log("!!! ERROR: ExpressionPicklock - Hero is nil.")
        return
    end

    if not Quest:NewScriptFrame() then
        return
    end

    local activeQuestName = Quest:GetActiveQuestName()
    Quest:SetQuestAsPersistent(activeQuestName, false)

    local targetedThing = Quest:GetHeroTargetedThing()
    if not targetedThing or not Quest:IsEntityPickLockable(targetedThing) then
        Quest:DeactivateQuestLater(activeQuestName, 0)
        return
    end

    if Quest:IsInMovieSequence() then
        Quest:DeactivateQuestLater(activeQuestName, 0)
        return
    end

    Quest:StartMovieSequence()
    Quest:DisplayMiniGameInfo(true, MINIGAME_PICKLOCK)

    local stealthLevel = Quest:GetHeroStatLevel(HERO_STAT_SKILL_STEALTH) or 0
    local stealthMax = Quest:GetHeroStatMax(HERO_STAT_SKILL_STEALTH) or 7
    if stealthMax <= 0 then
        stealthMax = 7
    end

    local percentile = (stealthLevel + 1.0) / (stealthMax + 1.0)
    local timerDurationSeconds = PICKLOCK_DURATION_SECONDS / percentile
    local fps = Quest:GetConstantFPS()
    if not fps or fps <= 0 then
        fps = 30
    end

    local timerDuration = fps * timerDurationSeconds
    if timerDuration <= 0 then
        timerDuration = 1.0
    end
    local picklockTimer = math.floor(timerDuration)

    local deedHandle = Quest:EntityPostOpinionDeedKeepSearchingForWitnesses(hero, OPINION_DEED_TYPE_CRIME_LOCKPICKING, targetedThing)

    Quest:StartSneaking()
    Quest:EntitySetFacingAngleTowardsThing(hero, targetedThing)

    local finished = false
    local terminated = false
    local percentage = 0.0

    while true do
        if not Quest:NewScriptFrame() then
            break
        end

        if not Quest:IsDPadButtonHeldForExpression("EXPRESSION_PICKLOCK") then
            finished = true
            terminated = true
        end

        if hero:MsgIsHitBy("") then
            finished = true
            terminated = true
        end

        if deedHandle and deedHandle >= 0 and Quest:IsDeedWitnessed(deedHandle) then
            finished = true
            terminated = true
        end

        percentage = 1.0 - (picklockTimer / timerDuration)
        if percentage > 1.0 then
            percentage = 1.0
        elseif percentage < 0.0 then
            percentage = 0.0
        end

        Quest:UpdateMiniGameInfoBar(percentage)

        if not targetedThing or not targetedThing:IsAlive() then
            terminated = true
            finished = true
        elseif percentage >= 1.0 then
            finished = true
        end

        if picklockTimer > 0 then
            picklockTimer = picklockTimer - 1
        end

        if finished then
            break
        end
    end

    if deedHandle and deedHandle >= 0 then
        Quest:RemoveOpinionDeedStillSearchingForWitnesses(hero, deedHandle)
    end
    Quest:DisplayMiniGameInfo(false, MINIGAME_PICKLOCK)
    Quest:EndMovieSequence()

    if not terminated and targetedThing and targetedThing:IsAlive() then
        local roll = math.random(0, 99)
        if (percentage * 100.0) > roll then
            Quest:EntitySetAsPickLocked(targetedThing)
            Quest:ChangeHeroMoralityDueToPicklock()
        end
    end

    activeQuestName = Quest:GetActiveQuestName()
    Quest:DeactivateQuestLater(activeQuestName, 0)
    Quest:Log("ExpressionPicklock: Finished.")
end

function OnPersist(questObject, context)
    Quest = questObject
end
