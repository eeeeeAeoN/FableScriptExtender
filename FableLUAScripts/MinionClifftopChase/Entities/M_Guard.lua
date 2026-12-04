-- M_Guard.lua
-- Entity script for M_Guard in Q_MinionClifftopChase
-- Ported from NScript::CQ_MinionClifftopChaseScript::CM_Guard

function Main(quest, me)
    local S = MinionClifftopChaseState
    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 20.0) then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local guard = quest:CreateCreature("CREATURE_BS_GUARD", me:GetPos(), "GuardToLeadTheWay", false)
    if guard and not guard:IsNull() then
        if not S.MCC4Taken then
            guard:SetDataString("MCC4")
            S.MCC4Taken = true
        else
            guard:SetDataString("MCC5")
        end
    end

    quest:RemoveThing(me, false, true)
end
