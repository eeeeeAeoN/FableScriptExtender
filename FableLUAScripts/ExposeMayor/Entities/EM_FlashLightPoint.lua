-- EM_FlashLightPoint entity script (ported from NScript::CV_ExposeMayorScript::CEM_FlashLightPoint)

function Main(quest, me)
    local S     = ExposeMayorState
    local Stage = ExposeMayorStage
    local maxD  = ExposeMayorConstants.MaxFlashDistFromStables

    while S.StageNumber ~= Stage.STAGE_THREE do
        if not quest:NewScriptFrame() then return end
    end

    quest:CreateThread("CheckLampSlot")

    while not S.HeroFlashedLightsCorrectly do
        if not quest:NewScriptFrame() then return end

        while true do
            local hero = quest:GetHero()
            if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(hero, me, maxD) then
                break
            end
            if not quest:NewScriptFrame() then return end
        end

        while quest:IsHeroHandLampLit() do
            if not quest:NewScriptFrame() then return end
        end

        while not quest:IsHeroHandLampLit() do
            if not quest:NewScriptFrame() then return end
        end

        quest:CreateThread("HeroFlashesLamp")

        while not S.HeroFlashedLightsCorrectly and not S.ResetLamp do
            if not quest:NewScriptFrame() then return end
        end

        S.ResetLamp = false
        quest:Pause(0.5)
    end
end
