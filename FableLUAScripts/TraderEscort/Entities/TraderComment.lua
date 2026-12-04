-- TraderComment.lua
-- Entity script for TraderComment trigger markers in Darkwood (TraderEscort)
-- Port of NScript::CQ_TraderEscortScript::CTraderComment

local TE_TRADER_COMMENT_DISTANCE = 8.0
local TE_TRADER_COMMENT_DELAY    = 5

local function MakeTraderCommentMultiple(quest, commentToMake, speaker)
    if not speaker or speaker:IsNull() or not speaker:IsAlive() then
        speaker = quest:GetNearestWithScriptName(quest:GetHero(), "DarkwoodTrader")
    end
    if not speaker or speaker:IsNull() or not speaker:IsAlive() then
        return false
    end

    local timerID = quest:GetStateInt("CommentTimerID") or -1
    if timerID < 0 or (quest:GetTimer(timerID) or 0) > 0 then
        return false
    end

    local hero = quest:GetHero()
    local convID = quest:AddNewConversation(speaker, false, false)
    quest:AddPersonToConversation(convID, hero)
    quest:AddLineToConversation(convID, "TEXT_QST_067_" .. speaker:GetDataString() .. "_" .. commentToMake, speaker, hero, false)

    local nearTrader = quest:GetNearestWithScriptName(speaker, "DarkwoodTrader")
    if nearTrader and not nearTrader:IsNull() and nearTrader:IsAlive() and not nearTrader:IsEqualTo(speaker) then
        local respKey = "TEXT_QST_067_" .. nearTrader:GetDataString() .. "_" .. commentToMake .. "_RESPONSE"
        if quest:TextEntryExists(respKey) then
            quest:AddPersonToConversation(convID, nearTrader)
            quest:AddLineToConversation(convID, respKey, nearTrader, hero, false)
        end
    end

    quest:SetTimer(timerID, TE_TRADER_COMMENT_DELAY)
    return true
end

function Init(quest, me)
end

function Main(quest, me)
    if not quest:NewScriptFrame(me) or not me:IsAlive() then return end

    local comment = me:GetDataString()
    local traders = quest:GetAllThingsWithScriptName("DarkwoodTrader")

    while true do
        for _, trader in ipairs(traders) do
            if trader and not trader:IsNull() and trader:IsAlive() then
                if quest:IsDistanceBetweenThingsUnder(me, trader, TE_TRADER_COMMENT_DISTANCE) then
                    if MakeTraderCommentMultiple(quest, comment, trader) then
                        quest:RemoveThing(me, false, true)
                        return
                    end
                end
            end
        end

        if not quest:NewScriptFrame(me) or not me:IsAlive() then return end
    end
end
