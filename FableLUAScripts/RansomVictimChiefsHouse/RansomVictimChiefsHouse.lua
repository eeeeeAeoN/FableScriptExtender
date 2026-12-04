-- RansomVictimChiefsHouse.lua
-- Ported from NScript::CQ_RansomVictimChiefsHouseScript

local SetChiefsHut = false

function Init(quest)
    SetChiefsHut = false
end

function OnPersist(quest, context)
    SetChiefsHut = quest:PersistTransferBool(context, "SetChiefsHut", SetChiefsHut)
end

function Main(quest)
    if not SetChiefsHut then
        while not quest:IsRegionLoaded("KnotholeGlade") do
            if not quest:NewScriptFrame() then return end
        end

        local chiefsHouse = quest:GetThingWithScriptName("ChiefsHut")
        if chiefsHouse and not chiefsHouse:IsNull() then
            local secondary = quest:SetResidency(chiefsHouse, false)
            if secondary and not secondary:IsNull() and secondary:IsAlive() then
                quest:SetResidency(secondary, false)
            end
            quest:OverrideAutomaticHouseLocking(chiefsHouse, true)
            quest:OpenHouseDoors(chiefsHouse)
        end
        SetChiefsHut = true
    end

    while not quest:IsQuestCompleted("Q_RansomVictim") do
        if not quest:NewScriptFrame() then return end

        if quest:IsRegionLoaded("KnotholeGlade") then
            local chiefsHouse = quest:GetThingWithScriptName("ChiefsHut")
            if chiefsHouse and not chiefsHouse:IsNull() then
                quest:OverrideAutomaticHouseLocking(chiefsHouse, true)
                quest:OpenHouseDoors(chiefsHouse)
            end
            while quest:IsRegionLoaded("KnotholeGlade") and not quest:IsQuestCompleted("Q_RansomVictim") do
                if not quest:NewScriptFrame() then return end
            end
        end
    end

    while not quest:IsRegionLoaded("KnotholeGlade") do
        if not quest:NewScriptFrame() then return end
    end

    local chiefsHouse = quest:GetThingWithScriptName("ChiefsHut")
    if chiefsHouse and not chiefsHouse:IsNull() then
        quest:SetResidency(chiefsHouse, true)
        local secondaryHouse = quest:SetResidency(chiefsHouse, false)
        if secondaryHouse and not secondaryHouse:IsNull() and secondaryHouse:IsAlive() then
            quest:SetResidency(secondaryHouse, false)
        end
    end
end
