-- AT_BanditContactEnd entity script (ported from NScript::CQ_AmbushTradersScript::CAT_BanditContactEnd)

function Main(quest, me)
    local S = AmbushTradersState
    if S.ContactSeed and S.ContactSeed > 0 then
        quest:EntitySetAppearanceSeed(me, S.ContactSeed)
    end
    while true do
        if not quest:NewScriptFrame() then return end
    end
end
