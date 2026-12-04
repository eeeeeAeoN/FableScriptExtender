-- HiddenBooty quest script (ported from NScript::CV_HiddenBootyScript)

local HIDDEN_BOOTY_TREASURE_FAKE = "OBJECT_FAKE_FRYING_PAN"
local HIDDEN_BOOTY_TREASURE_REAL = "OBJECT_FRYING_PAN"
local HIDDEN_BOOTY_RENOWN_REAL   = 100
local HIDDEN_BOOTY_RENOWN_FAKE   = 100

local CLUE_OBJECTS = {
    "OBJECT_TREASURE_CLUE_1",
    "OBJECT_TREASURE_CLUE_2",
    "OBJECT_TREASURE_CLUE_3",
    "OBJECT_TREASURE_CLUE_4",
    "OBJECT_TREASURE_CLUE_5",
    "OBJECT_TREASURE_CLUE_6",
}

HiddenBootyState = HiddenBootyState or {
    FakeBootyAddedToDiggingSpot = false,
    RealBootyAddedToDiggingSpot = false,
    QuestActivated              = false,
    QuestComplete               = false,
}

local function GetQuestName(quest)
    local name = quest:GetActiveQuestName()
    if not name or name == "" then
        return "V_HiddenBooty"
    end
    return name
end

local function HeroHasAnyClue(quest, hero)
    if not hero or hero:IsNull() then
        return false
    end
    for _, clue in ipairs(CLUE_OBJECTS) do
        if quest:IsObjectInThingsPossession(clue, hero) then
            return true
        end
    end
    return false
end

function Init(quest)
    local S = HiddenBootyState
    S.FakeBootyAddedToDiggingSpot = false
    S.RealBootyAddedToDiggingSpot = false
    S.QuestActivated              = false
    S.QuestComplete               = false
end

function OnPersist(quest, context)
    local S = HiddenBootyState
    S.FakeBootyAddedToDiggingSpot = quest:PersistTransferBool(context, "FakeBootyAddedToDiggingSpot", S.FakeBootyAddedToDiggingSpot)
    S.RealBootyAddedToDiggingSpot = quest:PersistTransferBool(context, "RealBootyAddedToDiggingSpot", S.RealBootyAddedToDiggingSpot)
    S.QuestActivated              = quest:PersistTransferBool(context, "QuestActivated",              S.QuestActivated)
    S.QuestComplete               = quest:PersistTransferBool(context, "QuestComplete",               S.QuestComplete)
end

function Main(quest)
    local S = HiddenBootyState

    quest:AddEntityBinding("M_HiddenBooty", "HiddenBooty/Entities/M_HiddenBooty")
    quest:FinalizeEntityBindings()

    while not S.QuestActivated do
        local hero = quest:GetHero()
        local shouldCheck = HeroHasAnyClue(quest, hero)
        if not shouldCheck and hero and not hero:IsNull() and hero:MsgReceivedInventoryItem() then
            shouldCheck = HeroHasAnyClue(quest, hero)
        end

        if shouldCheck then
            local activeQuest = GetQuestName(quest)
            quest:ActivateQuest("V_HiddenBooty_Activate")
            quest:HeroReceiveMessageFromGuildMaster("TEXT_QST_033_GM_INTRO", "", true, true)
            quest:GiveHeroQuestCardDirectly("OBJECT_QUEST_CARD_HIDDEN_BOOTY", activeQuest, true)
            S.QuestActivated = true
            break
        end

        if not quest:NewScriptFrame() then return end
    end

    while not S.QuestComplete do
        if not quest:NewScriptFrame() then return end
    end

    if S.RealBootyAddedToDiggingSpot then
        quest:GiveHeroRenownPoints(HIDDEN_BOOTY_RENOWN_REAL)
        quest:HeroReceiveMessageFromGuildMaster("TEXT_QST_033_GM_OUTRO", "", true, true)
    elseif S.FakeBootyAddedToDiggingSpot then
        quest:GiveHeroRenownPoints(HIDDEN_BOOTY_RENOWN_FAKE)
        quest:HeroReceiveMessageFromGuildMaster("TEXT_QST_033_GM_OUTRO_FAKE", "", true, true)
    end

    local activeQuest = GetQuestName(quest)
    quest:DeactivateQuestLater("V_HiddenBooty_Activate", 0)
    quest:DeactivateQuestLater(activeQuest, 0)
    quest:SetQuestAsCompleted(activeQuest, false, false, false)
end
