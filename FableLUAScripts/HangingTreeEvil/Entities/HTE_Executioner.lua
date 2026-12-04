-- HTE_Executioner.lua
-- Entity script for HTE_Executioner in Q_HangingTreeEvil
-- Ported from NScript::CQ_HangingTreeEvilScript::CHTE_Executioner

function Main(quest, me)
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end
    quest:SetIsThingForcePushable(me, false)
    while me:IsAlive() and quest:NewScriptFrame(me) do end
end
