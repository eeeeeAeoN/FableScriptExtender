-- M_TollBandit entity script for BanditToll (ported from NScript::CV_BanditTollScript::CM_TollBandit)

local TOLL_BANDIT_CREATURE_TYPE = "CREATURE_BANDIT_GRUNT_LEVEL1_D"

function Init(quest, me)
end

function Main(quest, me)
    if quest:GetStateBool("LeaderDead") then return end
    local bandit = quest:GetThingWithScriptName("TollBandit")
    if not bandit or bandit:IsNull() then
        quest:CreateCreature(TOLL_BANDIT_CREATURE_TYPE, me:GetPos(), "TollBandit")
    end
end
