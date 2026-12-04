-- HenchmanRegionEntranceComment entity script (ported from NScript::CV_BodyGuardScript::CHenchmanRegionEntranceComment)

local HM_COMMENT_SINGLE = 2

function Main(quest, me)
    local henchmen = quest:GetAllThingsWithScriptName("BodyGuard")
    for _, h in ipairs(henchmen) do
        if not h:IsNull() and h:IsAlive() and quest:IsDistanceBetweenThingsUnder(me, h, 10.0) then
            if BodyGuardState.MakeHenchmanComment(quest, me:GetDataString(), 2, HM_COMMENT_SINGLE, nil) then
                return
            end
        end
    end
end
