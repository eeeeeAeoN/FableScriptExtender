-- PersonalScriptMain.lua
-- Core manager script for PersonalScriptMain
-- Port of NScript::CPersonalScriptMainScript

Quest = nil

local QUEST_NAME = "PersonalScriptMain"

function Init(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Init()")
end

function Main(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Main()")

    while Quest:NewScriptFrame() do
        local loadedLevels = Quest:MsgOnLevelLoaded()
        if loadedLevels then
            for _, levelName in ipairs(loadedLevels) do
                if type(levelName) == "string" and levelName ~= "" then
                    local scriptName = "PersonalScript_" .. levelName
                    if Quest:IsQuestRegistered(scriptName) and not Quest:IsQuestActive(scriptName) then
                        Quest:ActivateQuest(scriptName)
                    end
                end
            end
        end

        local unloadedRegion = Quest:MsgOnRegionUnloaded()
        if unloadedRegion then
            Quest:SetMasterGameState("RandomEntityVillagerMax", 0)
            Quest:SetMasterGameState("RandomEntityGuardMax", 0)
            Quest:SetMasterGameState("RandomEntityBanditMax", 0)
            Quest:SetMasterGameState("RandomEntityVillagerCount", 0)
            Quest:SetMasterGameState("RandomEntityGuardCount", 0)
            Quest:SetMasterGameState("RandomEntityBanditCount", 0)
        end

        local loadedRegion = Quest:MsgOnRegionLoaded()
        if type(loadedRegion) == "string" and loadedRegion ~= "" then
            Quest:SetMasterGameState("RandomEntityVillagerCount", 0)
            Quest:SetMasterGameState("RandomEntityGuardCount", 0)
            Quest:SetMasterGameState("RandomEntityBanditCount", 0)
            Quest:SetMasterGameState("RandomEntityVillagerPercentage", 1.0)

            local regionScript = "RegionScript_" .. loadedRegion
            if Quest:IsQuestRegistered(regionScript) and not Quest:IsQuestActive(regionScript) then
                Quest:ActivateQuest(regionScript)
            end
        end
    end
end
