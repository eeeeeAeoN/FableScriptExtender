-- SickChild.lua
-- Main quest script for V_SickChild (Blue Mushroom quest)
-- Port of NScript::CV_SickChildScript

Quest = nil

local QUEST_NAME = "V_SickChild"

function Init(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Init()")

    Quest:SetStateBool("FinishedQuest", false)
    Quest:SetStateBool("GotFishingSpotMushroom", false)
    Quest:SetStateBool("MotherIntroDone", false)
    Quest:SetStateInt("MansLoverState", 0)
    Quest:SetStateBool("OwnerAlive", true)
    Quest:SetStateBool("LaughingWomanKilled", false)
    Quest:SetStateBool("Witch_IntroDone", false)
    Quest:SetStateInt("Witch_ThingsForPotionGot", 0)
end

function OnPersist(questObject, context)
    Quest = questObject

    local boolKeys = {
        "FinishedQuest",
        "GotFishingSpotMushroom",
        "MotherIntroDone",
        "OwnerAlive",
        "LaughingWomanKilled",
    }
    for _, key in ipairs(boolKeys) do
        local val = Quest:GetStateBool(key) or false
        val = Quest:PersistTransferBool(context, key, val)
        Quest:SetStateBool(key, val)
    end

    local mansLoverState = Quest:GetStateInt("MansLoverState") or 0
    mansLoverState = Quest:PersistTransferInt(context, "MansLoverState", mansLoverState)
    Quest:SetStateInt("MansLoverState", mansLoverState)
end

function Main(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Main() starting.")

    Quest:AddEntityBinding("SickChildsMother",     "SickChild/Entities/SickChildsMother")
    Quest:AddEntityBinding("SickChild",            "SickChild/Entities/SickChild")
    Quest:AddEntityBinding("SickChildsSister",     "SickChild/Entities/SickChildsSister")
    Quest:AddEntityBinding("Witch",                "SickChild/Entities/Witch")
    Quest:AddEntityBinding("ManInLove",            "SickChild/Entities/ManInLove")
    Quest:AddEntityBinding("MansLover",            "SickChild/Entities/MansLover")
    Quest:AddEntityBinding("IngredientOwner",      "SickChild/Entities/IngredientOwner")
    Quest:AddEntityBinding("TalkingTrader1",       "SickChild/Entities/TalkingTrader1")
    Quest:AddEntityBinding("TalkingTrader2",       "SickChild/Entities/TalkingTrader2")
    Quest:AddEntityBinding("WomanToAttract",       "SickChild/Entities/WomanToAttract")
    Quest:AddEntityBinding("SickChildFishingSpot", "SickChild/Entities/SickChildFishingSpot")
    Quest:FinalizeEntityBindings()

    while not (Quest:IsQuestCompleted("QS_GuardianSisterInfo") or Quest:IsQuestCompleted("QS_GuardianSisterInfo")) do
        if not Quest:NewScriptFrame() then return end
    end

    Quest:ActivateQuest("V_SickChild_Activate")
    Quest:ActivateQuest("V_SickChildBarrowFields")

    while not Quest:GetStateBool("FinishedQuest") do
        if not Quest:NewScriptFrame() then return end
    end

    Quest:SetQuestAsCompleted(Quest:GetActiveQuestName(), false, false, false)

    while Quest:IsRegionLoaded("BowerstoneSlums") do
        if not Quest:NewScriptFrame() then return end
    end

    Quest:DeactivateQuestLater("V_SickChildBarrowFields", 0)
    Quest:DeactivateQuestLater("V_SickChild_Activate", 0)
    Quest:DeactivateQuestLater(Quest:GetActiveQuestName(), 0)
end
