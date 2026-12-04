-- M_BanditLeader entity script for BanditToll (ported from NScript::CV_BanditTollScript::CM_BanditLeader)

function Init(quest, me)
end

function Main(quest, me)
    if quest:GetStateBool("LeaderDead") then return end
    local leader = quest:GetThingWithScriptName("BanditLeader")
    if not leader or leader:IsNull() then
        local spawned = quest:CreateCreature(me:GetDataString(), me:GetPos(), "BanditLeader")
        local village = quest:GetThingWithScriptName("BanditTollVillage")
        if spawned and not spawned:IsNull() and village and not village:IsNull() then
            quest:EntityAttachToVillage(spawned, village)
        end
    end
end
