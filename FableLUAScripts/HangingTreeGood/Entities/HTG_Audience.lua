-- HTG_Audience.lua
-- Entity script for HTG_Audience in Q_HangingTreeGood
-- Ported from NScript::CQ_HangingTreeGoodScript::CHTG_Audience

local SCRIPT_AI_PRIORITY_HIGHEST = 5

function Main(quest, me)
    local S = HangingTreeGoodState
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local executioner = quest:GetThingWithScriptName("HTG_Executioner")
    local prisoner    = quest:GetThingWithScriptName("HTG_Prisoner")

    if executioner and not executioner:IsNull() and executioner:IsAlive() then
        quest:EntitySetThingAsAllyOfThing(me, executioner)
    end

    while true do
        local hero = quest:GetHero()
        local nearHero = hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0)
        local nearPris = prisoner and not prisoner:IsNull() and prisoner:IsAlive() and quest:IsDistanceBetweenThingsUnder(me, prisoner, 10.0)
        local nearLead = S.Leader and not S.Leader:IsNull() and S.Leader:IsAlive() and quest:IsDistanceBetweenThingsUnder(me, S.Leader, 10.0)
        if nearHero or nearPris or nearLead then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    if executioner and not executioner:IsNull() and executioner:IsAlive() then
        quest:EntitySetAsOpinionSourceByString(executioner, "OPINION_SOURCE_INANIMATE_EVIL_HIGH")
    end
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetAsOpinionSourceByString(hero, "OPINION_SOURCE_INANIMATE_GOOD_HIGH")
    end

    me:ReleaseControl()
    while me:IsAlive() and quest:NewScriptFrame(me) do end
end
