-- GuildTrainingSkill.lua
-- Main quest script for GuildTrainingSkill (Guild Archery / Skill Training)
-- Functional parity port of NScript::CQ_GuildTrainingSkillScript (DECOMPILED-CODE/Q_GuildTrainingSkill.c)

local QUEST_NAME = "Q_GuildTrainingSkill"

function Init(quest)
    quest:Log("GuildTrainingSkill: Init() started.")

    -- Reset all quest-scoped variables (Rule 6: no OnPersist in original C++)
    quest:SetStateInt("TargetsHit", 0)
    quest:SetStateInt("TutorialState", 1)
    quest:SetStateInt("GenericTutorialCounter", 0)
    quest:SetStateInt("TotalTrainingDummiesCounter", 3)

    quest:Log("GuildTrainingSkill: Init() completed.")
end

function Main(quest)
    quest:Log("GuildTrainingSkill: Main() started. Registering entity bindings...")

    -- Bind entities (lines 10-39)
    quest:AddEntityBinding("TheRealGuildmaster", "GuildTrainingSkill/Entities/TheRealGuildmaster")
    quest:FinalizeEntityBindings()

    quest:Log("GuildTrainingSkill: Entity bindings finalized. Entering quest loop.")

    -- Keep main quest thread running while entities execute
    while quest:NewScriptFrame() do
        -- Idle loop
    end

    quest:Log("GuildTrainingSkill: Main() finished.")
end
