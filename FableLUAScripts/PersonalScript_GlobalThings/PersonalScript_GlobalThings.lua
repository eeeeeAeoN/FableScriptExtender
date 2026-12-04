-- PersonalScript_GlobalThings.lua
-- Global entity script bindings for PersonalScript_GlobalThings
-- Port of NScript::CPersonalScript_GlobalThingsScript

Quest = nil

local QUEST_NAME = "PersonalScript_GlobalThings"

function Init(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Init()")
end

function Main(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Main()")

    Quest:AddEntityBinding("ClickableDoor",                 "PersonalScript_GlobalThings/Entities/ClickableDoor")
    Quest:AddEntityBinding("TeleportPoint",                 "PersonalScript_GlobalThings/Entities/TeleportPoint")
    Quest:AddEntityBinding("HERO_GUILD_TELEPORT_MARKER",    "PersonalScript_GlobalThings/Entities/HERO_GUILD_TELEPORT_MARKER")
    Quest:AddEntityBinding("BowerstoneTeleportPointMarker", "PersonalScript_GlobalThings/Entities/BowerstoneTeleportPointMarker")
    Quest:AddEntityBinding("OF_MainGates",                  "PersonalScript_GlobalThings/Entities/OF_MainGates")
    Quest:AddEntityBinding("KG_Gate",                       "PersonalScript_GlobalThings/Entities/KG_Gate")
    Quest:AddEntityBinding("DragonGate",                    "PersonalScript_GlobalThings/Entities/DragonGate")
    Quest:AddEntityBinding("TestGateSwitch",                "PersonalScript_GlobalThings/Entities/TestGateSwitch")
    Quest:AddEntityBinding("InvisibleBarrier",              "PersonalScript_GlobalThings/Entities/InvisibleBarrier")
    Quest:AddEntityBinding("BSGateGuard",                   "PersonalScript_GlobalThings/Entities/BSGateGuard")
    Quest:AddEntityBinding("TargetForKey",                  "PersonalScript_GlobalThings/Entities/TargetForKey")
    Quest:AddEntityBinding("EndGameBarrier",                "PersonalScript_GlobalThings/Entities/EndGameBarrier")
    Quest:AddEntityBinding("LadyGreysBed",                  "PersonalScript_GlobalThings/Entities/LadyGreysBed")
    Quest:AddEntityBinding("ArcheryCompetitionSignpost",    "PersonalScript_GlobalThings/Entities/ArcheryCompetitionSignpost")
    Quest:AddEntityBinding("MK_HS2_SOUL",                   "PersonalScript_GlobalThings/Entities/MK_HS2_SOUL")
    Quest:AddEntityBinding("MK_HS3_SOUL",                   "PersonalScript_GlobalThings/Entities/MK_HS3_SOUL")
    Quest:AddEntityBinding("MK_HSE_SOUL",                   "PersonalScript_GlobalThings/Entities/MK_HSE_SOUL")
    Quest:FinalizeEntityBindings()

    if Quest:NewScriptFrame() and Quest:NewScriptFrame() then
        if Quest:IsQuestActive("Q_HobbeCaveBarrier") and not Quest:IsQuestActive("Q_HobbeCave") then
            Quest:DeactivateQuest("Q_HobbeCaveBarrier", 0)
        end
    end
end
