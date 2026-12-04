-- MurderTwistBuriedGem entity script (ported from NScript::CV_MurderTwistScript::CMurderTwistBuriedGem)

function Init(quest, me)
    local S = MurderTwistState
    if S.MurderTwistEvent ~= 7 then
        quest:RemoveThing(me, false, false)
    end
    table.insert(S.MagicRuneRumbleList, me)
end

function OnPredicateFail(quest, me)
    MurderTwistState.RemoveFromRumbleList(me)
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end
    while me:IsAlive() do
        if not quest:NewScriptFrame() then return end
    end
    OnPredicateFail(quest, me)
end
