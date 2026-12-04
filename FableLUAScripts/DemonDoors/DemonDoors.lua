-- DemonDoors.lua
-- Main quest script for V_DemonDoors
-- Port of NScript::CV_DemonDoorsScript

Quest = nil

local QUEST_NAME = "V_DemonDoors"

function Init(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Init()")
end

function Main(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Main() starting.")

    Quest:AddEntityBinding("DF_ShineLight",       "DemonDoors/Entities/DF_ShineLight")
    Quest:AddEntityBinding("DF_ThunderHelmet",    "DemonDoors/Entities/DF_ThunderHelmet")
    Quest:AddEntityBinding("DF_CombatMult",       "DemonDoors/Entities/DF_CombatMult")
    Quest:AddEntityBinding("DF_Dragon",           "DemonDoors/Entities/DF_Dragon")
    Quest:AddEntityBinding("DF_SummonsCreatures", "DemonDoors/Entities/DF_SummonsCreatures")
    Quest:AddEntityBinding("DF_BeEvil",           "DemonDoors/Entities/DF_BeEvil")
    Quest:AddEntityBinding("DF_DoDamage",         "DemonDoors/Entities/DF_DoDamage")
    Quest:AddEntityBinding("DF_EatPies",          "DemonDoors/Entities/DF_EatPies")
    Quest:AddEntityBinding("DF_GiveGift",         "DemonDoors/Entities/DF_GiveGift")
    Quest:AddEntityBinding("DF_DressAsBandit",    "DemonDoors/Entities/DF_DressAsBandit")
    Quest:AddEntityBinding("DF_ThreeSuits",       "DemonDoors/Entities/DF_ThreeSuits")
    Quest:AddEntityBinding("DF_MarryLadyGrey",    "DemonDoors/Entities/DF_MarryLadyGrey")
    Quest:AddEntityBinding("DF_SexMad",           "DemonDoors/Entities/DF_SexMad")
    Quest:AddEntityBinding("DF_KeyHoarder",       "DemonDoors/Entities/DF_KeyHoarder")
    Quest:FinalizeEntityBindings()

    Quest:Log(QUEST_NAME .. ": Entity bindings finalized.")
end
