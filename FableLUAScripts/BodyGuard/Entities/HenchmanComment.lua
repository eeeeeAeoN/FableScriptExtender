-- HenchmanComment entity script (ported from NScript::CV_BodyGuardScript::CHenchmanComment)

local HM_COMMENT_SINGLE = 2

function Main(quest, me)
    local henchmen = quest:GetAllThingsWithScriptName("BodyGuard")
    if #henchmen == 0 then
        return
    end

    local skipIdx = -1
    for i, h in ipairs(henchmen) do
        if h:GetDefName() == "CREATURE_BODY_GUARD" then
            skipIdx = i
        end
    end

    local nearStartTime = quest:GetWorldFrame()
    local fps = quest:GetConstantFPS()

    while quest:NewScriptFrame() do
        local anyNear = false
        for i, h in ipairs(henchmen) do
            if i ~= skipIdx and not h:IsNull() and h:IsAlive()
               and quest:IsDistanceBetweenThingsUnder(me, h, 10.0) then
                anyNear = true
                local elapsed = (quest:GetWorldFrame() - nearStartTime) / fps
                if elapsed > 6.0 then
                    if BodyGuardState.MakeHenchmanComment(quest, me:GetDataString(), 2, HM_COMMENT_SINGLE, nil) then
                        return
                    end
                end
            end
        end

        if not anyNear then
            nearStartTime = quest:GetWorldFrame()
        end
    end
end
