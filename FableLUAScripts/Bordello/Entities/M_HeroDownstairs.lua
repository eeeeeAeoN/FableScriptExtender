-- M_HeroDownstairs entity script (ported from NScript::CV_BordelloScript::CM_HeroDownstairs)

function Main(quest, me)
    local S = BordelloState
    while quest:NewScriptFrame() do
        if quest:IsDistanceBetweenThingsUnder(me, quest:GetHero(), 3.0) then
            if S.HeroPartying then
                S.HeroPartying = false
            end
            if S.MagicianSleeping then
                S.MagicianSleeping = false
            end
        end
    end
end
