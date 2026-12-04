-- ReluctantTrader entity script for BanditToll (ported from NScript::CV_BanditTollScript::CReluctantTrader)

function Init(quest, me)
    quest:EntitySetInFaction(me, "FACTION_BANDITS_FRIENDLY")
end

function OnPredicateFail(quest, me)
    if me:MsgIsKilledBy("") then
        quest:SetStateBool("TraderDead", true)
    end
end

function Main(quest, me)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() then return end
    end

    while me:IsAlive() do
        if quest:GetStateBool("AssassinateReluctantTrader") then
            quest:SetStateBool("AssassinateReluctantTrader", false)
            quest:SetStateBool("TraderDead", true)
            quest:RemoveThing(me, true, true)
            return
        end
        if not quest:NewScriptFrame() then return end
    end

    OnPredicateFail(quest, me)
end
