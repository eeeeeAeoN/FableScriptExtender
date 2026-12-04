-- M_BodyGuardRespawn entity script (ported from NScript::CV_BodyGuardScript::CM_BodyGuardRespawn)

local RESPAWN_DEFS = {
    [0] = { def = "CREATURE_BODY_GUARD_WEAK",      data = "_EVIL1" },
    [1] = { def = "CREATURE_BODY_GUARD",           data = "_EVIL2" },
    [2] = { def = "CREATURE_BODY_GUARD_GOOD_WEAK", data = "_GOOD1" },
    [3] = { def = "CREATURE_BODY_GUARD_GOOD",      data = "_GOOD2" },
}

function Main(quest, me)
    local henchmanType = BodyGuardState.GetHenchmanTypeFromString(me:GetDataString())
    if BodyGuardState.HenchmanGlobalStatus[henchmanType] == 1
       and quest:GetTimer(BodyGuardState.HenchmanDeadRespawnTimer[henchmanType]) == 0 then
        local info = RESPAWN_DEFS[henchmanType]
        if info then
            local henchman = quest:CreateCreature(info.def, me:GetPos(), "BodyGuard")
            if henchman and not henchman:IsNull() then
                henchman:SetDataString(info.data)
            end
            BodyGuardState.HenchmanGlobalStatus[henchmanType] = 0
        end
    end
end
