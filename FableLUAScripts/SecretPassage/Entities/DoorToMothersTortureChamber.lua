-- DoorToMothersTortureChamber.lua
-- Entity script for DoorToMothersTortureChamber in Q_SecretPassage
-- Ported from NScript::CQ_SecretPassageScript::CDoorToMothersTortureChamber

function Main(quest, me)
    local S = SecretPassageState
    if not me:IsAlive() then return end

    while not S.MotherFound do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
    quest:EntitySetAsLocked(me, true)
end
