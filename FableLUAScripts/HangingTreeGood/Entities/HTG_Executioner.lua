-- HTG_Executioner.lua
-- Entity script for HTG_Executioner in Q_HangingTreeGood
-- Ported from NScript::CQ_HangingTreeGoodScript::CHTG_Executioner

function Init(quest, me)
    quest:EntitySetCombatAbility(me, 100.0)
end

function OnTerminated(quest, me)
    local S = HangingTreeGoodState
    if S.MissionSucceeded or S.MissionFailed then return end
    if me:MsgIsKilledBy("") then
        S.ReasonForFailing = "TEXT_QST_030_FAILURE_EXECUTIONER_KILLED"
        S.MissionFailed    = true
    end
end

function Main(quest, me)
    local S = HangingTreeGoodState
    if not me:IsAlive() then return end

    quest:SetIsThingForcePushable(me, false)

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetThingAsAllyOfThing(me, hero)
        quest:EntitySetThingAsAllyOfThing(hero, me)
    end

    local audienceMembers = quest:GetAllThingsWithScriptName("HTG_Audience") or {}
    for _, aud in ipairs(audienceMembers) do
        if aud and not aud:IsNull() and aud:IsAlive() then
            quest:EntitySetThingAsAllyOfThing(me, aud)
            quest:EntitySetThingAsAllyOfThing(aud, me)
        end
    end

    for _, g in ipairs(S.CurrentGuardVector) do
        if g and not g:IsNull() and g:IsAlive() then
            quest:EntitySetThingAsAllyOfThing(me, g)
            quest:EntitySetThingAsAllyOfThing(g, me)
        end
    end

    while S.HTG_State ~= 7 do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while true do
        if S.HitByHero(me) then
            S.ExecutionerBeenAttackedByHero = true
            while S.ExecutionerBeenAttackedByHero do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end
        elseif me:MsgIsHitBy("") then
            S.ExecutionerBeenAttacked = true
            while S.ExecutionerBeenAttacked do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end
        end

        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
end
