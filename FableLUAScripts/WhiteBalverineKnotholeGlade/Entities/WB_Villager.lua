-- WB_Villager entity script (ported from NScript::CQ_WhiteBalverineKnotholeGladeScript::CWB_Villager)

local Done = false

function Init(quest, me)
    Done = false
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end
    while me:IsAlive() do
        if not quest:NewScriptFrame() then return end
    end
end
