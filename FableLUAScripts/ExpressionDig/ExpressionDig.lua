-- ExpressionDig.lua
-- Expression script for Dig
-- Functional parity port of NScript::CExpression_DigScript (CExpression_Dig.c)

Quest = nil

local QUEST_NAME = "Expression_Dig"

local DIGGING_MAX_DISTANCE = 3.0

function Init(questObject)
    Quest = questObject
    Quest:Log("ExpressionDig: Init phase started.")
end

function Main(questObject)
    Quest = questObject
    Quest:Log("ExpressionDig: Main() started.")

    local hero = Quest:GetHero()
    if not hero then
        Quest:Log("!!! ERROR: ExpressionDig - Hero is nil.")
        return
    end

    if not Quest:NewScriptFrame() then
        return
    end

    local activeQuestName = Quest:GetActiveQuestName()
    Quest:SetQuestAsPersistent(activeQuestName, false)

    while not Quest:IsHeroControlledByPlayer() do
        if not Quest:NewScriptFrame() then
            return
        end
    end

    while not hero:AcquireControl(5) do
        if not Quest:NewScriptFrame() then
            return
        end
    end

    Quest:SetCutsceneMode(true, false)
    Quest:StartMovieSequence()
    Quest:PauseAllEntities(true)
    Quest:FadeScreenOut(0.25, 0.25)
    Quest:Pause(0.5)

    Quest:EntityForceToLookAtNothing(hero)

    local wieldingMelee = Quest:IsEntityWieldingMeleeWeapon(hero)
    local wieldingRanged = Quest:IsEntityWieldingRangedWeapon(hero)

    Quest:SheatheHeroWeapons()
    hero:ClearAllActionsIncludingLoopingAnimations()
    Quest:MakeHeroCarryItemInHand("OBJECT_SPADE")

    Quest:FadeScreenIn()
    Quest:Pause(0.5)

    hero:PlayLoopingAnimation("ST_DIGGING_IDLE", 2)

    local diggingSpot = Quest:GetNearestEnabledDiggingSpot(hero)
    local success = false

    if diggingSpot and diggingSpot:IsAlive() and Quest:IsDistanceBetweenThingsUnder(hero, diggingSpot, DIGGING_MAX_DISTANCE) then
        success = true
        Quest:EntitySetFacingAngleTowardsThing(hero, diggingSpot)
    else
        success = false
    end

    Quest:HeroGoDigging()
    Quest:Pause(0.25)

    hero:ClearCommands()

    if success then
        hero:PlayAnimation("ST_DIGGING_SUCCESS")
        Quest:Pause(0.55)
    else
        hero:PlayAnimation("ST_DIGGING_FAILURE")
        Quest:Pause(1.5)
    end

    Quest:Pause(2.0)
    Quest:HeroStopDigging()

    Quest:FadeScreenOut(0.25, 0.25)
    Quest:Pause(0.25)

    Quest:MakeHeroCarryItemInHand("")

    if wieldingMelee then
        Quest:EntityUnsheatheMeleeWeapon(hero)
    elseif wieldingRanged then
        Quest:EntityUnsheatheRangedWeapon(hero)
    end

    Quest:EntityResetForceToLookAt(hero)
    Quest:Pause(0.25)
    Quest:FadeScreenIn()
    Quest:SetCutsceneMode(false, true)
    Quest:CameraDefault()

    if success then
        Quest:GiveHeroItemsFromContainer(diggingSpot, false)
    end

    Quest:PauseAllEntities(false)
    Quest:EndMovieSequence()
    hero:ReleaseControl()

    activeQuestName = Quest:GetActiveQuestName()
    Quest:DeactivateQuestLater(activeQuestName, 0)
    Quest:Log("ExpressionDig: Finished.")
end

function OnPersist(questObject, context)
    Quest = questObject
end
