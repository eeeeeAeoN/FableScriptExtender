-- CellDoor.lua
-- Entity script for CellDoor in Q_PrisonEscapeRescueMother
-- Ported from NScript::CQ_PrisonEscapeRescueMotherScript::CCellDoor

function Main(quest, me)
    if not me:IsAlive() then return end

    quest:EntitySetTargetable(me, false)
    while not quest:GetMasterGameState("PrisonKeyStolenByHero") do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:EntitySetTargetable(me, true)
    while not me:MsgIsUsedByHero() do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:OpenDoor(me)
end
