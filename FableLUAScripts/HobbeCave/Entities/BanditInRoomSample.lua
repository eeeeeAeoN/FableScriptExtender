-- BanditInRoomSample.lua
-- Entity script for BanditInRoomSample in Q_HobbeCave
-- Port of NScript::CQ_HobbeCaveScript::CBanditInRoomSample

local HC_BANDIT_CALLS_FOR_HELP_DELAY = 10

function Init(quest, me)
end

function Main(quest, me)
    local timerId = quest:RegisterTimer()

    while not quest:GetStateBool("KilledSideRoomHobbes") do
        if (quest:GetTimer(timerId) or 0) <= 0 then
            local hero = quest:GetHero()
            if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 5.0) then
                quest:SetTimer(timerId, HC_BANDIT_CALLS_FOR_HELP_DELAY)
                local convoId = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(convoId, hero)
                quest:AddLineToConversation(convoId, "TEXT_QST_036_BANDIT_HEAR_HIM_TRAPPED", me, hero, false)
            end
        end

        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(timerId)
            return
        end
    end

    quest:RemoveThing(me, false, true)
    quest:DeregisterTimer(timerId)
end
