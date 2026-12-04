-- GlobalToggleTimeDisplay.lua
-- Global quest script for Global_ToggleTimeDisplay
-- Port of NScript::CGlobal_ToggleTimeDisplayScript

Quest = nil

local QUEST_NAME = "Global_ToggleTimeDisplay"

function Init(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Init()")
    Quest:SetStateBool("TimeDisplayActive", false)
end

function OnPersist(questObject, context)
    Quest = questObject
    local val = Quest:GetStateBool("TimeDisplayActive") or false
    val = Quest:PersistTransferBool(context, "TimeDisplayActive", val)
    Quest:SetStateBool("TimeDisplayActive", val)
end

function Main(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Main()")

    local nextState = not (Quest:GetStateBool("TimeDisplayActive") or false)
    Quest:SetStateBool("TimeDisplayActive", nextState)
    Quest:DisplayTime(nextState)

    local activeQuest = Quest:GetActiveQuestName()
    if activeQuest == "" then
        activeQuest = QUEST_NAME
    end
    Quest:DeactivateQuestLater(activeQuest, 0)
end
