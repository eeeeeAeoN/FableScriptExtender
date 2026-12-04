-- HeroBed.lua
-- Functional parity implementation of NScript::CQ_GuildTrainingScript::CHeroBed
-- Guild Training Hero Bed: disables bed interaction during training so hero cannot sleep.

local MY_NAME = "HeroBed"

local BED_DEF_NAMES = {
    "OBJECT_GUILD_BED_FLOOR_PALLET_01",
    "OBJECT_GUILD_BED_APPRENTICE_01",
    "OBJECT_BS_SLUM_BED_BROWN_01"
}

function Init(quest, me)
    quest:Log(MY_NAME .. ": Init() called.")
end

function Main(quest, me)
    quest:Log(MY_NAME .. ": Main() started.")

    quest:SetThingAsUsable(me, false)
    quest:SetThingPersistent(me, true)

    for _, defName in ipairs(BED_DEF_NAMES) do
        local beds = quest:GetAllThingsWithDefName(defName)
        if beds then
            for _, bed in ipairs(beds) do
                quest:SetThingAsUsable(bed, false)
                quest:SetThingPersistent(bed, true)
            end
        end
    end
end

