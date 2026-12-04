-- ExpressionPickpocket.lua
-- Expression script for Pickpocket
-- Functional parity port of NScript::CExpression_PickpocketScript (CExpression_Pickpocket.c)

Quest = nil

local QUEST_NAME = "Expression_Pickpocket"

local MINIGAME_PICKPOCKET = 3
local HERO_STAT_SKILL_STEALTH = 5
local CUTSCENE_BEHAVIOUR_DEFAULT = 0
local CUTSCENE_BEHAVIOUR_PAUSED = 1
local EVENT_ENTITY_PICKPOCKETED_SPOTTED = 19

-- Game def constants
local PICKPOCKET_DURATION_SECONDS = 2.0
local PICKPOCKET_SPOTTED_DURATION_SECONDS = 1.0
local PICKPOCKET_SPOTTED_CHANCE_PER_SECOND = 10

function Init(questObject)
    Quest = questObject
    Quest:Log("ExpressionPickpocket: Init phase started.")
end

function Main(questObject)
    Quest = questObject
    Quest:Log("ExpressionPickpocket: Main() started.")

    local hero = Quest:GetHero()
    if not hero then
        Quest:Log("!!! ERROR: ExpressionPickpocket - Hero is nil.")
        return
    end

    if not Quest:NewScriptFrame() then
        return
    end

    local activeQuestName = Quest:GetActiveQuestName()
    Quest:SetQuestAsPersistent(activeQuestName, false)

    local targetedThing = Quest:GetHeroTargetedThing()
    if not targetedThing or not Quest:IsEntityPickPocketable(targetedThing) then
        Quest:DeactivateQuestLater(activeQuestName, 0)
        return
    end

    if Quest:IsInMovieSequence() then
        Quest:DeactivateQuestLater(activeQuestName, 0)
        return
    end

    Quest:StartMovieSequence()
    Quest:PauseAllNonScriptedEntities(true)
    Quest:DisplayMiniGameInfo(true, MINIGAME_PICKPOCKET)
    Quest:EntitySetCutsceneBehaviour(targetedThing, CUTSCENE_BEHAVIOUR_PAUSED)
    Quest:PauseAllNonScriptedEntities(true)

    local stealthLevel = Quest:GetHeroStatLevel(HERO_STAT_SKILL_STEALTH) or 0
    local stealthMax = Quest:GetHeroStatMax(HERO_STAT_SKILL_STEALTH) or 7
    if stealthMax <= 0 then
        stealthMax = 7
    end

    local percentile = (stealthLevel + 1.0) / (stealthMax + 1.0)
    local timerDurationSeconds = PICKPOCKET_DURATION_SECONDS / percentile
    local fps = Quest:GetConstantFPS()
    if not fps or fps <= 0 then
        fps = 30
    end

    local timerDuration = fps * timerDurationSeconds
    if timerDuration <= 0 then
        timerDuration = 1.0
    end
    local pickpocketTimer = math.floor(timerDuration)
    local lastPickpocketTimer = pickpocketTimer

    local finished = false
    local beenSpotted = false
    local terminated = false
    local spottedTimer = 0
    local percentage = 0.0

    while true do
        if not Quest:NewScriptFrame() then
            break
        end

        if not Quest:IsDPadButtonHeldForExpression("EXPRESSION_PICKPOCKET") then
            if beenSpotted and spottedTimer > 0 then
                beenSpotted = false
            end
            finished = true
        end

        if hero:MsgIsHitBy("") then
            finished = true
            terminated = true
        end

        if beenSpotted and spottedTimer <= 0 then
            finished = true
        end

        percentage = 1.0 - (pickpocketTimer / timerDuration)
        if percentage > 1.0 then
            percentage = 1.0
        elseif percentage < 0.0 then
            percentage = 0.0
        end

        Quest:UpdateMiniGameInfoBar(percentage)

        local currentTarget = Quest:GetHeroTargetedThing()
        if currentTarget then
            targetedThing = currentTarget
        end

        if targetedThing and targetedThing:IsAlive() then
            if percentage < 1.0 then
                if pickpocketTimer < lastPickpocketTimer then
                    if math.random(0, 99) < PICKPOCKET_SPOTTED_CHANCE_PER_SECOND then
                        beenSpotted = true
                        spottedTimer = math.floor(fps * PICKPOCKET_SPOTTED_DURATION_SECONDS)
                        Quest:EntitySetFacingAngleTowardsThing(targetedThing, hero)
                    end
                    lastPickpocketTimer = pickpocketTimer
                end
            else
                finished = true
            end
        else
            finished = true
        end

        if pickpocketTimer > 0 then
            pickpocketTimer = pickpocketTimer - 1
        end

        if spottedTimer > 0 then
            spottedTimer = spottedTimer - 1
        end

        if finished then
            break
        end
    end

    Quest:PauseAllNonScriptedEntities(false)
    if targetedThing and targetedThing:IsAlive() then
        Quest:EntitySetCutsceneBehaviour(targetedThing, CUTSCENE_BEHAVIOUR_DEFAULT)
    end
    Quest:DisplayMiniGameInfo(false, MINIGAME_PICKPOCKET)
    Quest:EndMovieSequence()

    if not terminated and targetedThing and targetedThing:IsAlive() then
        Quest:EntitySetCutsceneBehaviour(targetedThing, CUTSCENE_BEHAVIOUR_DEFAULT)
        if beenSpotted then
            Quest:SendEntityEvent(EVENT_ENTITY_PICKPOCKETED_SPOTTED, hero, targetedThing)
        else
            local roll = math.random(0, 99)
            if (percentage * 100.0) > roll then
                Quest:EntitySetAsPickPocketed(targetedThing)
            end
        end
    end

    activeQuestName = Quest:GetActiveQuestName()
    Quest:DeactivateQuestLater(activeQuestName, 0)
    Quest:Log("ExpressionPickpocket: Finished.")
end

function OnPersist(questObject, context)
    Quest = questObject
end
