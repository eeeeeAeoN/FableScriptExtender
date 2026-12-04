-- WBWW_SoldierBalverine entity script (ported from NScript::CQ_WhiteBalverineWWScript::CWBWW_SoldierBalverine)

function Main(quest, me)
    while me:IsAlive() do
        if not quest:NewScriptFrame() then return end
    end
end
