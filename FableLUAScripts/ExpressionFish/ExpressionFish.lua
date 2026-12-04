-- ExpressionFish.lua
-- Expression script for Fish
-- Functional parity port of NScript::CExpression_FishScript (CExpression_Fish.c)

Quest = nil

local QUEST_NAME = "Expression_Fish"

local FISHING_MAX_DISTANCE_SQ = 100.0 -- 10.0^2, FishingMaxDistanceFromSpot = 10.0

function Init(questObject)
    Quest = questObject
    Quest:Log("ExpressionFish: Init phase started.")
    Quest:SetStateInt("LastFishingLevel", 1)
end

function Main(questObject)
    Quest = questObject
    Quest:Log("ExpressionFish: Main() started.")

    local hero = Quest:GetHero()
    if not hero then
        Quest:Log("!!! ERROR: ExpressionFish - Hero is nil.")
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

    Quest:SetEnvironmentalEffectsAlwaysUpdate(true)
    Quest:StartMovieSequence()
    Quest:SetToDisplayTutorialsDuringCutscenes(true)
    Quest:EntityForceToLookAtNothing(hero)
    Quest:PauseAllEntities(true)
    Quest:FadeScreenOut(0.5, 0.5)
    Quest:Pause(1.0)

    Quest:SheatheHeroWeapons()
    hero:ClearAllActionsIncludingLoopingAnimations()

    local fishingRod = Quest:GetMostRecentValidUsedTargetName()
    if fishingRod and fishingRod ~= "" then
        Quest:MakeHeroCarryItemInHand(fishingRod)
    else
        if Quest:IsObjectInHeroPossession("OBJECT_FISHING_ROD_UPGRADED") then
            Quest:MakeHeroCarryItemInHand("OBJECT_FISHING_ROD_UPGRADED")
        else
            Quest:MakeHeroCarryItemInHand("OBJECT_FISHING_ROD")
        end
    end

    hero:PlayLoopingAnimation("ST_FISHING_IDLE", -1)

    local usingFishingSpot = false
    local chosenSpot = nil
    local spots = Quest:GetAllThingsWithDefNameByDistanceFrom(hero, "MARKER_FISHING_SPOT")

    if spots and #spots > 0 then
        for _, spot in ipairs(spots) do
            if spot and spot:IsAlive() and Quest:IsFishingSpotEnabled(spot) then
                chosenSpot = spot
                break
            end
        end

        if chosenSpot and chosenSpot:IsAlive() then
            local spotPos = chosenSpot:GetPos()
            if spotPos then
                local waterZ = Quest:GetWaterHeightAtPosition({ x = spotPos.x, y = spotPos.y, z = spotPos.z })
                local heroPos = hero:GetPos()
                if heroPos then
                    local dx = heroPos.x - spotPos.x
                    local dy = heroPos.y - spotPos.y
                    local dz = heroPos.z - waterZ
                    local distSq = dx * dx + dy * dy + dz * dz
                    if distSq < FISHING_MAX_DISTANCE_SQ then
                        usingFishingSpot = true
                        Quest:EntitySetFacingAngleTowardsThing(hero, chosenSpot)
                    end
                end
            end
        end
    end

    local camera1 = Quest:GetThingWithScriptName("GlobalFishingCamera1")
    local camera2 = Quest:GetThingWithScriptName("GlobalFishingCamera2")

    Quest:Pause(1.0)
    if camera1 and camera1:IsAlive() then
        Quest:CameraUseCameraPoint(camera1, hero, -1.0, 0, -1)
    end

    Quest:FadeScreenIn()
    Quest:Pause(2.0)

    Quest:HeroGoFishing(usingFishingSpot)

    local fish = nil
    while true do
        fish = Quest:MsgOnFishingGameFinished()
        if fish ~= nil then
            break
        end
        if not Quest:NewScriptFrame() then
            Quest:PauseAllEntities(false)
            Quest:EndMovieSequence()
            hero:ReleaseControl()
            return
        end
    end

    if camera2 and camera2:IsAlive() then
        Quest:CameraUseCameraPoint(camera2, hero, -1.0, 0, -1)
    end

    local success = false
    local caughtValid = (fish and type(fish) ~= "boolean" and not fish:IsNull() and fish:IsAlive())
    if caughtValid then
        success = true
        hero:PlayAnimation("ST_FISHING_SUCCESS", false, false, false, true, false, true, false)
        Quest:Pause(0.2)
    else
        hero:PlayAnimation("ST_FISHING_FAILURE", false, false, false, true, false, true, false)
    end

    Quest:Pause(3.75)
    Quest:FadeScreenOut(0.5, 0.5)
    Quest:Pause(1.0)

    if success and usingFishingSpot and chosenSpot and chosenSpot:IsAlive() then
        Quest:DisableFishingSpot(chosenSpot)
    end

    Quest:MakeHeroCarryItemInHand("")
    Quest:EntityResetForceToLookAt(hero)
    Quest:CameraResetToViewBehindHero(0.0)
    Quest:CameraDefault()
    Quest:Pause(1.0)
    Quest:PauseAllEntities(false)
    Quest:FadeScreenIn()
    Quest:Pause(0.5)

    if success and usingFishingSpot and chosenSpot and chosenSpot:IsAlive() then
        Quest:GiveHeroItemsFromContainer(chosenSpot, false)
        if caughtValid then
            Quest:UpdateFishWeight(fish)
            Quest:RemoveThing(fish, false, true)
        end
    elseif caughtValid then
        Quest:UpdateFishWeight(fish)
        Quest:GiveHeroItem(fish)
    end

    Quest:SetEnvironmentalEffectsAlwaysUpdate(false)
    Quest:SetToDisplayTutorialsDuringCutscenes(false)
    Quest:EndMovieSequence()
    hero:ReleaseControl()

    activeQuestName = Quest:GetActiveQuestName()
    Quest:DeactivateQuestLater(activeQuestName, 0)
    Quest:Log("ExpressionFish: Finished.")
end

function OnPersist(questObject, context)
    Quest = questObject
    local lastFishingLevel = Quest:GetStateInt("LastFishingLevel") or 1
    lastFishingLevel = Quest:PersistTransferInt(context, "LastFishingLevel", lastFishingLevel)
    Quest:SetStateInt("LastFishingLevel", lastFishingLevel)
end
