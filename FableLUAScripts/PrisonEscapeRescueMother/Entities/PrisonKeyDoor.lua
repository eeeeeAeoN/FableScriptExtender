-- PrisonKeyDoor.lua
-- Entity script for StoreRoomDoor, TortureChamberDoor, BarracksDoor, PrisonKeyDoor in Q_PrisonEscapeRescueMother
-- Ported from NScript::CQ_PrisonEscapeRescueMotherScript::CPrisonKeyDoor

function Main(quest, me)
    if not me:IsAlive() then return end

    quest:EntitySetAsLocked(me, true)
    while not quest:GetMasterGameState("PrisonKeyStolenByHero") do
        if me:MsgIsUsedByHero() then
            quest:DisplayGameInfo("TEXT_QST_055_WARDENS_DOOR_LOCKED")
            while not quest:MsgIsGameInfoClickedPast() do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end
            quest:Pause(5.0)
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
    quest:EntitySetAsLocked(me, false)
end
