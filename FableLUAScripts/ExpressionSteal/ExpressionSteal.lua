-- ExpressionSteal.lua
-- Expression script for Steal
-- Functional parity port of NScript::CExpression_StealScript (CExpression_Steal.c)

Quest = nil

local QUEST_NAME = "Expression_Steal"

local MINIGAME_STEAL = 5
local HERO_STAT_SKILL_STEALTH = 5
local OPINION_DEED_TYPE_CRIME_THEFT = 6
local DEFAULT_STEAL_DURATION_SECONDS = 2.0

function Init(questObject)
    Quest = questObject
    Quest:Log("ExpressionSteal: Init phase started.")
end

function Main(questObject)
    Quest = questObject
    Quest:Log("ExpressionSteal: Main() started.")

    local hero = Quest:GetHero()
    if not hero then
        Quest:Log("!!! ERROR: ExpressionSteal - Hero is nil.")
        return
    end

    if not Quest:NewScriptFrame() then
        return
    end

    local activeQuestName = Quest:GetActiveQuestName()
    Quest:SetQuestAsPersistent(activeQuestName, false)

    local targetedThing = Quest:GetHeroTargetedThing()
    if not targetedThing or not Quest:IsEntityStealable(targetedThing) then
        Quest:DeactivateQuestLater(activeQuestName, 0)
        return
    end

    if Quest:IsInMovieSequence() then
        Quest:DeactivateQuestLater(activeQuestName, 0)
        return
    end

    Quest:StartMovieSequence()
    Quest:DisplayMiniGameInfo(true, MINIGAME_STEAL)

    local rawStealDuration = Quest:GetStealDuration(targetedThing)
    local baseDuration = (rawStealDuration and rawStealDuration > 0) and rawStealDuration or DEFAULT_STEAL_DURATION_SECONDS

    local stealthLevel = Quest:GetHeroStatLevel(HERO_STAT_SKILL_STEALTH) or 0
    local stealthMax = Quest:GetHeroStatMax(HERO_STAT_SKILL_STEALTH) or 7
    if stealthMax <= 0 then
        stealthMax = 7
    end

    local percentile = (stealthLevel + 1.0) / (stealthMax + 1.0)
    local timerDurationSeconds = baseDuration / percentile
    local fps = Quest:GetConstantFPS()
    if not fps or fps <= 0 then
        fps = 30
    end

    local timerDuration = fps * timerDurationSeconds
    if timerDuration <= 0 then
        timerDuration = 1.0
    end
    local stealTimer = math.floor(timerDuration)

    local deedHandle = Quest:EntityPostOpinionDeedKeepSearchingForWitnesses(hero, OPINION_DEED_TYPE_CRIME_THEFT, targetedThing)

    local finished = false
    local terminated = false
    local percentage = 0.0

    while true do
        if not Quest:NewScriptFrame() then
            break
        end

        if not Quest:IsDPadButtonHeldForExpression("EXPRESSION_STEAL") then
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

        percentage = 1.0 - (stealTimer / timerDuration)
        if percentage > 1.0 then
            percentage = 1.0
        elseif percentage < 0.0 then
            percentage = 0.0
        end

        Quest:UpdateMiniGameInfoBar(percentage)

        if targetedThing and targetedThing:IsAlive() then
            if percentage >= 1.0 then
                finished = true
            end
        else
            terminated = true
            finished = true
        end

        if stealTimer > 0 then
            stealTimer = stealTimer - 1
        end

        if finished then
            break
        end
    end

    if deedHandle and deedHandle >= 0 then
        Quest:RemoveOpinionDeedStillSearchingForWitnesses(hero, deedHandle)
    end
    Quest:DisplayMiniGameInfo(false, MINIGAME_STEAL)
    Quest:EndMovieSequence()

    if not terminated and targetedThing and targetedThing:IsAlive() then
        local roll = math.random(0, 99)
        if (percentage * 100.0) > roll then
            Quest:EntitySetAsStolen(targetedThing)
            Quest:ChangeHeroMoralityDueToTheft()
        end
    end

    activeQuestName = Quest:GetActiveQuestName()
    Quest:DeactivateQuestLater(activeQuestName, 0)
    Quest:Log("ExpressionSteal: Finished.")
end

function OnPersist(questObject, context)
    Quest = questObject
end
