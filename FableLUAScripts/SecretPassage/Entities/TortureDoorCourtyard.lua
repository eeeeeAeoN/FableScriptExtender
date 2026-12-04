-- TortureDoorCourtyard.lua
-- Entity script for TortureDoorCourtyard in Q_SecretPassage
-- Ported from NScript::CQ_SecretPassageScript::CTortureDoorCourtyard

function Main(quest, me)
    if not me:IsAlive() then return end
    quest:EntitySetAsLocked(me, true)

    while true do
        if me:MsgIsUsedByHero() then
            quest:DisplayGameInfo("TEXT_QST_055_WARDENS_DOOR_LOCKED")
            while not quest:MsgIsGameInfoClickedPast() do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
end
