-- M_HiddenBooty entity script (ported from NScript::CV_HiddenBootyScript::CM_HiddenBooty)

local HIDDEN_BOOTY_TREASURE_FAKE = "OBJECT_FAKE_FRYING_PAN"
local HIDDEN_BOOTY_TREASURE_REAL = "OBJECT_FRYING_PAN"

local CLUE_OBJECTS = {
    "OBJECT_TREASURE_CLUE_1",
    "OBJECT_TREASURE_CLUE_2",
    "OBJECT_TREASURE_CLUE_3",
    "OBJECT_TREASURE_CLUE_4",
    "OBJECT_TREASURE_CLUE_5",
    "OBJECT_TREASURE_CLUE_6",
}

local HasHeroGotAllClues = false
local HasHeroGotAnyClues = false
local PlayedIntroduction = false

local function CheckClues(quest)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then
        return
    end

    local count = 0
    for _, clue in ipairs(CLUE_OBJECTS) do
        if quest:IsObjectInThingsPossession(clue, hero) then
            count = count + 1
        end
    end

    HasHeroGotAnyClues = (count > 0)
    HasHeroGotAllClues = (count == #CLUE_OBJECTS)
end

function Init(quest, me)
    HasHeroGotAllClues = false
    HasHeroGotAnyClues = false
    PlayedIntroduction = false
    quest:SetDiggingSpotAsHidden(me, true)
end

function OnPersist(quest, me, context)
    HasHeroGotAllClues = quest:PersistTransferBool(context, "HasHeroGotAllClues", HasHeroGotAllClues)
    HasHeroGotAnyClues = quest:PersistTransferBool(context, "HasHeroGotAnyClues", HasHeroGotAnyClues)
    PlayedIntroduction = quest:PersistTransferBool(context, "PlayedIntroduction", PlayedIntroduction)
end

function OnPredicateFail(quest, me)
    quest:DeactivateQuestLater(me:GetName(), 0)
end

function Main(quest, me)
    local S = HiddenBootyState
    local myName = me:GetName()

    CheckClues(quest)

    while true do
        local hero = quest:GetHero()
        if not HasHeroGotAllClues and hero and not hero:IsNull() and hero:MsgReceivedInventoryItem() then
            CheckClues(quest)
        end

        if HasHeroGotAnyClues and not S.FakeBootyAddedToDiggingSpot then
            quest:AddItemToContainer(me, HIDDEN_BOOTY_TREASURE_FAKE)
            S.FakeBootyAddedToDiggingSpot = true
        end

        if HasHeroGotAllClues and not S.RealBootyAddedToDiggingSpot then
            if S.FakeBootyAddedToDiggingSpot then
                quest:RemoveItemFromContainer(me, HIDDEN_BOOTY_TREASURE_FAKE)
            end
            quest:AddItemToContainer(me, HIDDEN_BOOTY_TREASURE_REAL)
            S.RealBootyAddedToDiggingSpot = true
        end

        if quest:MsgOnHeroRewardedWithItemsFrom() == myName then
            S.QuestComplete = true
            break
        end

        if not quest:NewScriptFrame() then return end
    end
end
