-- CheckTheSilverKeyChest.lua
-- Entity script for CheckTheSilverKeyChest in Q_HobbeCave
-- Port of NScript::CQ_HobbeCaveScript::CCheckTheSilverKeyChest

local HC_BANDIT_COMMENT_TIME = 3

local function makeBanditComment(quest, commentKey, person)
    local timerId = quest:GetStateInt("BanditCommentTimer")
    if timerId and timerId >= 0 and (quest:GetTimer(timerId) or 0) <= 0 and person and not person:IsNull() then
        quest:SetTimer(timerId, HC_BANDIT_COMMENT_TIME)
        local convoId = quest:AddNewConversation(person, false, false)
        local hero = quest:GetHero()
        quest:AddPersonToConversation(convoId, hero)
        quest:AddLineToConversation(convoId, commentKey, person, hero, false)
        return true
    end
    return false
end

function Init(quest, me)
end

function Main(quest, me)
    while true do
        local rewardFrom = quest:MsgOnHeroRewardedWithItemsFrom()
        if rewardFrom == "FiveKeyChest" then
            break
        end
        if not quest:NewScriptFrame() then
            return
        end
    end

    local bandit = quest:GetThingWithScriptName("BanditSacrifice")
    if bandit and not bandit:IsNull() and quest:IsAlive(bandit) then
        makeBanditComment(quest, "TEXT_QST_036_BANDIT_OPENED_SILVER_KEY_CHEST", bandit)
    end
end
