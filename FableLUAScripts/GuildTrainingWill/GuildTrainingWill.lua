-- GuildTrainingWill.lua
-- Main quest script for GuildTrainingWill (Will Training)
-- Functional parity port of NScript::CQ_GuildTrainingWillScript (Q_GuildTrainingWill.c)

local QUEST_NAME = "Q_GuildTrainingWill"

function Init(quest)
    quest:Log("GuildTrainingWill: Init() started.")

    -- Reset all runtime state variables (Rule 6: reset non-persisted states)
    quest:SetStateInt("TargetsHit", 0)
    quest:SetStateInt("TutorialState", 1)
    quest:SetStateInt("TotalTrainingDummiesCounter", 0)
    quest:SetStateInt("GenericTutorialCounter", 0)
    quest:SetStateBool("TestFinished", false)
    quest:SetStateBool("BanditsDefeated", false)

    quest:Log("GuildTrainingWill: Init() completed.")
end

function OnPersist(quest, context)
    -- Rule 6: Strictly only persist variables transferred in C++ OnPersist
    local testFinished = quest:GetStateBool("TestFinished") or false
    testFinished = quest:PersistTransferBool(context, "TestFinished", testFinished)
    quest:SetStateBool("TestFinished", testFinished)

    local banditsDefeated = quest:GetStateBool("BanditsDefeated") or false
    banditsDefeated = quest:PersistTransferBool(context, "BanditsDefeated", banditsDefeated)
    quest:SetStateBool("BanditsDefeated", banditsDefeated)
end

function Main(quest)
    quest:Log("GuildTrainingWill: Main() started.")

    -- Bind entity scripts
    quest:AddEntityBinding("TheRealGuildmaster", "GuildTrainingWill/Entities/TheRealGuildmaster")
    quest:FinalizeEntityBindings()

    -- Quest thread idle pump (NScript::CQ_GuildTrainingWillScript::Main)
    while true do
        if not quest:NewScriptFrame() then
            break
        end
    end

    quest:Log("GuildTrainingWill: Main() ended.")
end
