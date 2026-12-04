-- HH_CellarDoor entity script (ported from NScript::CV_ExposeMayorScript::CHH_CellarDoor)

function Main(quest, me)
    quest:SetThingAsUsable(me, ExposeMayorState.HeroFlashedLightsCorrectly == true)
end
