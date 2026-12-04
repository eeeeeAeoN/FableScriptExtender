-- ArcheryCompetitionSignpost.lua
-- Entity script for ArcheryCompetitionSignpost in PersonalScript_GlobalThings

local ARCHERY_STATE_OPEN   = 0
local ARCHERY_STATE_CLOSED = 1
local ARCHERY_STATE_LATER  = 2

local TAG_BY_STATE = {
    [ARCHERY_STATE_OPEN]   = "TEXT_QST_004_SIGNPOST_OPEN",
    [ARCHERY_STATE_CLOSED] = "TEXT_QST_004_SIGNPOST_CLOSED",
    [ARCHERY_STATE_LATER]  = "TEXT_QST_004_SIGNPOST_COME_BACK_LATER",
}

function Init(quest, me)
end

function Main(quest, me)
    quest:SetReadableObjectTextTag(me, TAG_BY_STATE[ARCHERY_STATE_LATER])
    quest:SetMasterGameState("ArcheryStateRequired", ARCHERY_STATE_LATER)

    while quest:NewScriptFrame() do
        local current = quest:GetMasterGameState("ArcheryStateCurrent")
        local required = quest:GetMasterGameState("ArcheryStateRequired")
        if current ~= required then
            quest:SetMasterGameState("ArcheryStateCurrent", required)
            local tag = TAG_BY_STATE[required]
            if tag then
                quest:SetReadableObjectTextTag(me, tag)
            end
        end
    end
end
