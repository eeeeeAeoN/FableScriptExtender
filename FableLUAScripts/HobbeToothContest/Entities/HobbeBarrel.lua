-- HobbeBarrel.lua
-- Entity script for HobbeBarrel in OrchardFarmEast (HobbeToothContest)
-- Port of NScript::CQ_HobbeToothContestScript::CHobbeBarrel

function Init(quest, me)
end

function Main(quest, me)
    if not quest:NewScriptFrame(me) or me:IsUnconscious() then return end

    while quest:GetStateBool("DrinkingHobbesNotHit") do
        if not quest:NewScriptFrame(me) or me:IsUnconscious() then return end
        if me:MsgIsHitBy("") then
            quest:SetStateBool("DrinkingHobbesNotHit", false)
            return
        end
    end
end
