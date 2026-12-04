-- GlobalDebugCycleThroughSpeech.lua
-- Global quest script for Global_DebugCycleThroughSpeech
-- Port of NScript::CGlobal_DebugCycleThroughSpeechScript

Quest = nil

local QUEST_NAME = "Global_DebugCycleThroughSpeech"
local SCRIPT_AI_PRIORITY_HIGHEST = 5
local GROUP_SELECT_NONE = 0

function Init(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Init()")
end

function Main(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Main()")

    local hero = Quest:GetHero()
    if hero and not hero:IsNull() and hero:IsAlive() then
        local entries = Quest:DebugGetAllTextEntriesForTargetedThing()
        if entries and #entries > 0 then
            Quest:FixMovieSequenceCamera(true)
            if hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) then
                for _, entryId in ipairs(entries) do
                    if not Quest:NewScriptFrame() then
                        hero:ReleaseControl()
                        Quest:FixMovieSequenceCamera(false)
                        return
                    end
                    Quest:AddScreenTitleMessage(tostring(entryId), 0.0, true)
                    local curHero = Quest:GetHero()
                    hero:SpeakWithID(curHero, entryId, GROUP_SELECT_NONE, false, true, false)
                end
                hero:ReleaseControl()
            end
            Quest:FixMovieSequenceCamera(false)
        end
    end

    local activeQuest = Quest:GetActiveQuestName()
    if activeQuest == "" then
        activeQuest = QUEST_NAME
    end
    Quest:DeactivateQuestLater(activeQuest, 0)
end
