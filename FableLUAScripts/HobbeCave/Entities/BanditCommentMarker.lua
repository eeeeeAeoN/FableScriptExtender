-- BanditCommentMarker.lua
-- Entity script for BanditCommentMarker in Q_HobbeCave
-- Port of NScript::CQ_HobbeCaveScript::CBanditCommentMarker

local HC_BANDIT_TIME_BEFORE_COMMENT   = 2
local HC_BANDIT_COMMENT_TIME          = 3
local HC_BANDIT_CLOSE_MARKER_DISTANCE = 8.0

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
    local bandit = quest:GetThingWithScriptName("BanditSacrifice")
    if not quest:NewScriptFrame() then return end

    if not bandit or bandit:IsNull() or not quest:IsAlive(bandit) then
        return
    end

    local startFrame = quest:GetWorldFrame()
    local fps = quest:GetConstantFPS()
    if not fps or fps <= 0 then fps = 40 end

    while not bandit:IsNull() and quest:IsAlive(bandit) do
        if (quest:GetStateInt("GotTreasure") > 1 and not quest:IsRegionLoaded("HobbeCaveNymphChamber"))
            or quest:GetStateBool("ReleaseBrat") then
            return
        end

        if quest:IsDistanceBetweenThingsUnder(me, bandit, HC_BANDIT_CLOSE_MARKER_DISTANCE) then
            local elapsedSec = (quest:GetWorldFrame() - startFrame) / fps
            if not quest:GetStateBool("HobbesCloseby") and elapsedSec > HC_BANDIT_TIME_BEFORE_COMMENT then
                local commentKey = me:GetDataString()
                if makeBanditComment(quest, commentKey, bandit) then
                    quest:RemoveThing(me, false, true)
                    return
                end
            end
            if elapsedSec > HC_BANDIT_TIME_BEFORE_COMMENT and quest:GetStateBool("HobbesCloseby") then
                startFrame = quest:GetWorldFrame() - math.floor((HC_BANDIT_TIME_BEFORE_COMMENT - 1) * fps)
            end
        else
            startFrame = quest:GetWorldFrame()
        end

        if not quest:NewScriptFrame() then
            return
        end
    end
end
