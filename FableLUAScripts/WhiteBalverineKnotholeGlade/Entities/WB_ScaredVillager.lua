-- WB_ScaredVillager entity script (ported from NScript::CQ_WhiteBalverineKnotholeGladeScript::CWB_ScaredVillager)

function Main(quest, me)
    if not quest:NewScriptFrame() then return end
    while me:IsAlive() do
        if not quest:NewScriptFrame() then return end
    end
end
