-- M_TauntingBandit entity script for BanditToll (ported from NScript::CV_BanditTollScript::CM_TauntingBandit)

local BANDIT_COUNT_FOR_TOLL = 9

function Init(quest, me)
end

function Main(quest, me)
    if quest:GetStateBool("LeaderDead") then return end
    local bandits = quest:GetAllThingsWithScriptName("TauntingBandit")
    if #bandits < BANDIT_COUNT_FOR_TOLL then
        local spawned = quest:CreateCreature(me:GetDataString(), me:GetPos(), "TauntingBandit")
        local village = quest:GetThingWithScriptName("BanditTollVillage")
        if spawned and not spawned:IsNull() and village and not village:IsNull() then
            quest:EntityAttachToVillage(spawned, village)
        end
    end
end
