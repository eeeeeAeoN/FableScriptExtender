-- NPCComment.lua
-- Entity script for NPCComment marker in Q_RansomVictim
-- Ported from NScript::CQ_RansomVictimScript::CNPCComment

local NPC_COMMENT_DISTANCE = 8.0

local VictimsFatherGuardSaidIt = false
local VictimSaidIt             = false

function OnPersist(quest, me, context)
    VictimsFatherGuardSaidIt = quest:PersistTransferBool(context, "VictimsFatherGuardSaidIt", VictimsFatherGuardSaidIt)
    VictimSaidIt             = quest:PersistTransferBool(context, "VictimSaidIt", VictimSaidIt)
end

function Main(quest, me)
    local S = RansomVictimState
    if not me:IsAlive() then return end

    local guard        = quest:GetThingWithScriptName("VictimsFatherGuard")
    local ransomVictim = quest:GetThingWithScriptName("Victim")
    local commentKey   = me:GetDataString()

    while not (VictimsFatherGuardSaidIt and VictimSaidIt) do
        if not VictimsFatherGuardSaidIt and guard and not guard:IsNull() and guard:IsAlive()
           and quest:IsDistanceBetweenThingsUnder(me, guard, NPC_COMMENT_DISTANCE) then
            if S.MakeNPCComment(quest, commentKey, guard, true) then
                VictimsFatherGuardSaidIt = true
            end
        end

        if not VictimSaidIt and ransomVictim and not ransomVictim:IsNull() and ransomVictim:IsAlive()
           and quest:IsDistanceBetweenThingsUnder(me, ransomVictim, NPC_COMMENT_DISTANCE) then
            if S.MakeNPCComment(quest, commentKey, ransomVictim, true) then
                VictimSaidIt = true
            end
        end

        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:RemoveThing(me, false, true)
end
