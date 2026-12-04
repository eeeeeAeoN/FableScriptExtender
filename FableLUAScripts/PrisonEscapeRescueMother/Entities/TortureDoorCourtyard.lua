-- TortureDoorCourtyard.lua
-- Entity script for TortureDoorCourtyard in Q_PrisonEscapeRescueMother
-- Ported from NScript::CQ_PrisonEscapeRescueMotherScript::CTortureDoorCourtyard

function Main(quest, me)
    local S = PrisonEscapeRescueMotherState
    if not me:IsAlive() then return end

    quest:EntitySetAsLocked(me, false)
    while not S.MotherFollowing do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:EntitySetAsLocked(me, true)
    while S.MotherFollowing do
        if me:MsgIsUsedByHero() then
            quest:DisplayGameInfo("TEXT_QST_055_HINT_ESCAPE_VIA_SECRET_PASSAGE")
            while not quest:MsgIsGameInfoClickedPast() do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
end
