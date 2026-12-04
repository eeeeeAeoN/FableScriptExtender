-- InvisibleCage.lua
-- Entity script for InvisibleCage in Q_HobbeCave
-- Port of NScript::CQ_HobbeCaveScript::CInvisibleCage

function Init(quest, me)
    quest:EntitySetAsDrawable(me, false)
end

function Main(quest, me)
    while quest:NewScriptFrame() do
    end
end
