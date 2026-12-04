-- InvisibleCage.lua
-- Entity script for InvisibleCage in Q_MinionClifftopChase
-- Ported from NScript::CQ_MinionClifftopChaseScript::CInvisibleCage (Init & Main COMDAT-merged)

function Init(quest, me)
    quest:EntitySetAsDrawable(me, false)
end

function Main(quest, me)
    while me:IsAlive() do
        if not quest:NewScriptFrame(me) then return end
    end
end
