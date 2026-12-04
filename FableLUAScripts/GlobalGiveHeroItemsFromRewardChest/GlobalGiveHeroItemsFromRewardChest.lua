-- GlobalGiveHeroItemsFromRewardChest.lua
-- Global quest script for Global_GiveHeroItemsFromRewardChest
-- Port of NScript::CGlobal_GiveHeroItemsFromRewardChestScript

Quest = nil

local QUEST_NAME = "Global_GiveHeroItemsFromRewardChest"
local TUTORIAL_CATEGORY_CREATURE_DROP = 10 -- 0xA

local function isHeroConscious()
    local hero = Quest:GetHero()
    return hero and not hero:IsNull() and hero:IsAlive() and not hero:IsUnconscious()
end

function Init(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Init()")
end

function Main(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Main()")

    if not Quest:NewScriptFrame() or not isHeroConscious() then
        return
    end

    local activeQuest = Quest:GetActiveQuestName()
    if activeQuest == "" then
        activeQuest = QUEST_NAME
    end
    Quest:SetQuestAsPersistent(activeQuest, false)

    local isRewardOnDeath = false
    local target = Quest:GetMostRecentValidUsedTarget()
    if target and not target:IsNull() and target:IsAlive() then
        if target:GetDefName() == "OBJECT_CHEST_REWARD_ON_DEATH" then
            isRewardOnDeath = true
        end
        Quest:GiveHeroItemsFromContainer(target, false)
        Quest:RemoveThing(target, false, true)
    end

    while not Quest:IsHeroControlledByPlayer() do
        if not Quest:NewScriptFrame() or not isHeroConscious() then
            return
        end
    end

    if isRewardOnDeath and not Quest:IsHeroChild() then
        if Quest:DisplayTutorial(TUTORIAL_CATEGORY_CREATURE_DROP) then
            while not Quest:MsgIsTutorialClickedPast() do
                if not Quest:NewScriptFrame() or not isHeroConscious() then
                    return
                end
            end
        end
    end

    Quest:DeactivateQuestLater(activeQuest, 0)
end
