-- HenchmanRegionExitComment entity script (ported from NScript::CV_BodyGuardScript::CHenchmanRegionExitComment)

local HM_COMMENT_SINGLE = 2

function Main(quest, me)
    local henchmen = quest:GetAllThingsWithScriptName("BodyGuard")
    if #henchmen == 0 then
        return
    end

    while quest:NewScriptFrame() do
        local allFar = true
        for _, h in ipairs(henchmen) do
            if not h:IsNull() and h:IsAlive() and quest:IsDistanceBetweenThingsUnder(me, h, 30.0) then
                allFar = false
            end
        end

        if allFar then
            while true do
                for _, h in ipairs(henchmen) do
                    if not h:IsNull() and h:IsAlive() and quest:IsDistanceBetweenThingsUnder(me, h, 10.0) then
                        if BodyGuardState.MakeHenchmanComment(quest, me:GetDataString(), 2, HM_COMMENT_SINGLE, nil) then
                            return
                        end
                    end
                end
                if not quest:NewScriptFrame() then return end
            end
        end
    end
end
