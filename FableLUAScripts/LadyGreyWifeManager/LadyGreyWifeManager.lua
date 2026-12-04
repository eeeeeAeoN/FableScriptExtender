-- LadyGreyWifeManager.lua
-- Core manager script for LadyGreyWifeManager
-- Port of NScript::CLadyGreyWifeManagerScript

Quest = nil

local QUEST_NAME = "LadyGreyWifeManager"
local EXTERIOR_REGION = "BowerstonePosh"
local INTERIOR_REGION = "MayorsHouseBedroom"

local function teleportToHeroPos(thing)
    local hero = Quest:GetHero()
    if hero and not hero:IsNull() then
        local pos = hero:GetPos()
        if pos and pos.x then
            Quest:EntityTeleportToPosition(thing, pos, 0.0, false, false)
        end
    end
end

function Init(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Init()")

    local ladyGrey = Quest:GetThingWithScriptName("LadyGrey")
    if ladyGrey and not ladyGrey:IsNull() and ladyGrey:IsAlive() then
        if not Quest:IsEntityInLimbo(ladyGrey) then
            Quest:EntitySetInLimbo(ladyGrey, true, false)
        end
        teleportToHeroPos(ladyGrey)
        Quest:SetThingPersistent(ladyGrey, true)
    end
end

function Main(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Main()")

    local ladyGrey = Quest:GetThingWithScriptName("LadyGrey")
    while not ladyGrey or ladyGrey:IsNull() or ladyGrey:IsDead() do
        if not Quest:NewScriptFrame() then return end
        ladyGrey = Quest:GetThingWithScriptName("LadyGrey")
    end

    while true do
        for _ = 1, 3 do
            if not Quest:NewScriptFrame() then return end
        end

        ladyGrey = Quest:GetThingWithScriptName("LadyGrey")
        local inExterior = Quest:IsLevelLoaded(EXTERIOR_REGION)
        local inInterior = Quest:IsLevelLoaded(INTERIOR_REGION)

        if (inExterior or inInterior) and ladyGrey and not ladyGrey:IsNull() and ladyGrey:IsAlive() then
            if Quest:IsEntityMarriedToHero(ladyGrey) then
                if Quest:IsEntityInLimbo(ladyGrey) then
                    teleportToHeroPos(ladyGrey)
                    Quest:SetThingPersistent(ladyGrey, true)

                    if inExterior then
                        local t = Quest:GetTimeOfDay() or 0
                        if t > 800 and t < 2000 then
                            local appearPoint = Quest:GetRandomThingWithScriptName("LadyGreyAppearPoint")
                            if appearPoint and not appearPoint:IsNull() then
                                local pos = appearPoint:GetPos()
                                if pos and pos.x then
                                    Quest:EntityTeleportToPosition(ladyGrey, pos, 0.0, false, false)
                                end
                            end
                            Quest:EntitySetInLimbo(ladyGrey, false, true)
                            local hero = Quest:GetHero()
                            if hero and not hero:IsNull() then
                                local village = Quest:GetNearestWithDefName(hero, "VILLAGE_BOWERSTONE_POSH")
                                if village and not village:IsNull() then
                                    Quest:EntityAttachToVillage(ladyGrey, village)
                                end
                            end
                        end
                    elseif inInterior then
                        local t = Quest:GetTimeOfDay() or 0
                        if t <= 800 or t >= 2000 then
                            local appearPoint = Quest:GetRandomThingWithScriptName("LadyGreyAppearPoint")
                            if appearPoint and not appearPoint:IsNull() then
                                local pos = appearPoint:GetPos()
                                if pos and pos.x then
                                    Quest:EntityTeleportToPosition(ladyGrey, pos, 0.0, false, false)
                                end
                            end
                            Quest:EntitySetInLimbo(ladyGrey, false, true)
                            local bedroomVillage = Quest:GetThingWithScriptName("MayorsBedroomVillage")
                            local bedroom = Quest:GetThingWithScriptName("MayorsBedroom")
                            if bedroomVillage and not bedroomVillage:IsNull() then
                                Quest:EntityAttachToVillage(ladyGrey, bedroomVillage)
                            end
                            if bedroom and not bedroom:IsNull() then
                                Quest:SetThingHomeBuilding(ladyGrey, bedroom)
                            end
                        end
                    end
                else
                    local t = Quest:GetTimeOfDay() or 0
                    if inExterior and (t <= 800 or t >= 2000) then
                        Quest:EntitySetInLimbo(ladyGrey, true, false)
                    elseif inInterior and (t > 800 and t < 2000) then
                        Quest:EntitySetInLimbo(ladyGrey, true, false)
                    end
                end
            else
                local activeQuest = Quest:GetActiveQuestName()
                if activeQuest == "" then
                    activeQuest = QUEST_NAME
                end
                Quest:DeactivateQuestLater(activeQuest, 0)
            end
        elseif not inExterior and not inInterior and ladyGrey and not ladyGrey:IsNull() and Quest:IsEntityInLimbo(ladyGrey) then
            teleportToHeroPos(ladyGrey)
            Quest:SetThingPersistent(ladyGrey, true)
        end

        local currentRegion = Quest:GetRegionName()
        while currentRegion and currentRegion ~= "" and Quest:IsRegionLoaded(currentRegion) do
            if not Quest:NewScriptFrame() then return end
        end

        if not Quest:NewScriptFrame() then return end
    end
end
