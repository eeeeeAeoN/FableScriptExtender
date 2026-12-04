-- SickChildFishingSpot.lua
-- Entity script for SickChildFishingSpot (blue mushroom in Oakvale?)
-- Port of NScript::CV_SickChildScript::CSickChildFishingSpot

function Init(quest, me)
end

function Main(quest, me)
    if not quest:NewScriptFrame(me) or not me:IsAlive() then return end

    while quest:IsFishingSpotEnabled(me) do
        if not quest:NewScriptFrame(me) or not me:IsAlive() then return end
    end

    quest:SetStateBool("GotFishingSpotMushroom", true)
end
