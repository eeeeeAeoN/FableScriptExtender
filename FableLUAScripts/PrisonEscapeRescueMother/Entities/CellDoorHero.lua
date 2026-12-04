-- CellDoorHero.lua
-- Entity script for CellDoorHero in Q_PrisonEscapeRescueMother
-- Ported from NScript::CQ_PrisonEscapeRescueMotherScript::CCellDoorHero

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

    PrisonEscapeRescueMotherState.HeroEscapedCell = true
    quest:OpenDoor(me)
    quest:ActivateQuest("Q_PrisonEscapeFromCell")
end
