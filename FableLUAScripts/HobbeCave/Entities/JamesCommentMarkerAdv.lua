-- JamesCommentMarkerAdv.lua
-- Entity script for JamesCommentMarkerAdv in Q_HobbeCave
-- Port of NScript::CQ_HobbeCaveScript::CJamesCommentMarkerAdv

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
    local james = quest:GetThingWithScriptName("James")
    local nymph = quest:GetThingWithScriptName("Nymph")
    if not quest:NewScriptFrame() then return end

    if not james or james:IsNull() or not quest:IsAlive(james) then
        return
    end

    local startFrame = quest:GetWorldFrame()
    local fps = quest:GetConstantFPS()
    if not fps or fps <= 0 then fps = 40 end

    while not james:IsNull() and quest:IsAlive(james) and not quest:GetStateBool("HobbesCloseby") do
        if quest:IsDistanceBetweenThingsUnder(me, james, HC_BANDIT_CLOSE_MARKER_DISTANCE) then
            local elapsedSec = (quest:GetWorldFrame() - startFrame) / fps
            local nymphDead = not nymph or nymph:IsNull() or not quest:IsAlive(nymph)
            if not quest:GetStateBool("HobbesCloseby") and elapsedSec > HC_BANDIT_TIME_BEFORE_COMMENT and nymphDead then
                local commentKey = me:GetDataString()
                if makeBanditComment(quest, commentKey, james) then
                    quest:RemoveThing(me, false, true)
                    return
                end
            end
            if elapsedSec > HC_BANDIT_TIME_BEFORE_COMMENT then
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
