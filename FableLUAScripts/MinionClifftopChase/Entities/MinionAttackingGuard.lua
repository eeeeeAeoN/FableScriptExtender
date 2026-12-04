-- MinionAttackingGuard.lua
-- Entity script for MinionAttackingGuard in Q_MinionClifftopChase
-- Ported from NScript::CQ_MinionClifftopChaseScript::CMinionAttackingGuard (Main COMDAT-merged)

function Main(quest, me)
    while me:IsAlive() do
        if not quest:NewScriptFrame(me) then return end
    end
end
