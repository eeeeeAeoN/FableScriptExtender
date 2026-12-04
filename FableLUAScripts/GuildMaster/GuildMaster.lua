-- GuildMaster.lua
-- Main quest script for V_GuildMaster
-- Port of NScript::CV_GuildMasterScript

Quest = nil

local QUEST_NAME = "V_GuildMaster"

function Init(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Init()")

    Quest:SetStateString("LastDialogueSaid", "")
    Quest:SetStateBool("InfoGivenHeroTitle", false)
    Quest:SetStateBool("InfoGivenTeleporters", false)
    Quest:SetStateBool("InfoGivenWeapons", false)
    Quest:SetStateBool("InfoGivenLogBook", false)
end

function OnPersist(questObject, context)
    Quest = questObject

    local boolKeys = {
        "InfoGivenHeroTitle",
        "InfoGivenTeleporters",
        "InfoGivenWeapons",
        "InfoGivenLogBook",
    }
    for _, key in ipairs(boolKeys) do
        local val = Quest:GetStateBool(key) or false
        val = Quest:PersistTransferBool(context, key, val)
        Quest:SetStateBool(key, val)
    end

    local last = Quest:GetStateString("LastDialogueSaid") or ""
    last = Quest:PersistTransferString(context, "LastDialogueSaid", last)
    Quest:SetStateString("LastDialogueSaid", last or "")
end

function Main(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Main()")

    Quest:AddEntityBinding("GuildMasterGameFlow", "GuildMaster/Entities/GuildMasterGameFlow")
    Quest:FinalizeEntityBindings()

    while Quest:NewScriptFrame() do
    end
end
