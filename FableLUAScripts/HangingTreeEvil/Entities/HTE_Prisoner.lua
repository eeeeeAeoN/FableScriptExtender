-- HTE_Prisoner.lua
-- Entity script for HTE_Prisoner in Q_HangingTreeEvil
-- Ported from NScript::CQ_HangingTreeEvilScript::CHTE_Prisoner

function OnTerminated(quest, me)
    local S = HangingTreeEvilState
    if not S.MissionSucceeded and me:MsgIsKilledBy("") then
        S.ReasonForFailing = "TEXT_QST_029_FAILURE_PRISONER_KILLED"
        S.MissionFailed    = true
    end
end

function Main(quest, me)
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end
    quest:SetIsThingForcePushable(me, false)
    while me:IsAlive() and quest:NewScriptFrame(me) do end
end
