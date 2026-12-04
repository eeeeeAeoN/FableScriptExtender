-- PicnicAreaAfterWaspBoss.lua
-- Main quest script for V_PicnicAreaAfterWaspBoss
-- Port of NScript::CV_PicnicAreaAfterWaspBossScript

Quest = nil

local QUEST_NAME = "V_PicnicAreaAfterWaspBoss"

function Init(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Init()")
end

function Main(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Main()")

    Quest:AddEntityBinding("PAAWB_Villager", "PicnicAreaAfterWaspBoss/Entities/PAAWB_Villager")
    Quest:AddEntityBinding("PAAWB_Guard",    "PicnicAreaAfterWaspBoss/Entities/PAAWB_Guard")
    Quest:FinalizeEntityBindings()
end
