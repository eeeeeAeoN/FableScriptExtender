-- TOL_AltarGood entity script (ported from NScript::CV_TempleOfLightScript::CTOL_AltarGood)

function Main(quest, me)
    while me:IsAlive() do
        if not quest:NewScriptFrame() then return end
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            quest:SetBettingActive(true)
            quest:SetCountBetMoneyDown(true)
        end
    end
end
