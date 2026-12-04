-- MinionSpawnAdv.lua
-- Entity script for MinionSpawnAdv in Q_MinionClifftopChase
-- Ported from NScript::CQ_MinionClifftopChaseScript::CMinionSpawnAdv

function Main(quest, me)
    local S = MinionClifftopChaseState
    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull()
           and quest:IsDistanceBetweenThingsUnder(me, hero, 4.0)
           and S.MinionCount < S.MCC_MINION_COUNTER_MAX then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local myData = me:GetDataString() or ""

    local wardogPoints = quest:GetAllThingsWithScriptName("MinionHere") or {}
    for _, pt in ipairs(wardogPoints) do
        if pt and not pt:IsNull() and pt:IsAlive()
           and (pt:GetDataString() or "") == myData
           and S.MinionCount < S.MCC_MINION_COUNTER_MAX then
            local pos = pt:GetPos()
            quest:CreateEffectAtPos("SUMMON_CREATURE_SUMMON_EVIL", pos, 0.0, false, false)
            quest:Pause(0.1)
            quest:CreateCreature("CREATURE_MINION_WARDOG", pos, "MinionEscort", true)
        end
    end

    local dreadPoints = quest:GetAllThingsWithScriptName("MinionSummonerHere") or {}
    for _, pt in ipairs(dreadPoints) do
        if pt and not pt:IsNull() and pt:IsAlive()
           and (pt:GetDataString() or "") == myData
           and S.MinionCount < S.MCC_MINION_COUNTER_MAX then
            local pos = pt:GetPos()
            quest:CreateEffectAtPos("SUMMON_CREATURE_SUMMON_EVIL", pos, 0.0, false, false)
            quest:Pause(0.1)
            quest:CreateCreature("CREATURE_MINION_DREADWINGS", pos, "MinionEscort", true)
        end
    end

    quest:RemoveThing(me, false, true)
end
