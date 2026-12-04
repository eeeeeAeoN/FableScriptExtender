-- SafeTrader entity script for BanditToll (ported from NScript::CV_BanditTollScript::CSafeTrader)

local BANDIT_TOLL_TRADER_WARN_DISTANCE = 8.0
local TOLL_BANDIT_CLOSE_TO_EXIT        = 2.0
local TOLL_BANDIT_TIME_TO_FADE         = 1.5
local HERO_ABILITY_HEAL_LIFE_SPELL     = 14

function Init(quest, me)
end

function OnPredicateFail(quest, me)
    quest:SetStateBool("SafeTraderAppeared", true)
end

function Main(quest, me)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() then return end
    end

    local escapeRoute = quest:GetThingWithScriptName("SafeTraderEscape")
    local warnedHero = false
    local attackedByHero = false

    if escapeRoute and not escapeRoute:IsNull() then
        while me:IsAlive() and quest:IsDistanceBetweenThingsOver(me, escapeRoute, TOLL_BANDIT_CLOSE_TO_EXIT) do
            if not me:IsPerformingScriptTask() then
                me:MoveToThing_NonBlocking(escapeRoute, 1.0, ENTITY_MOVE_WALK)
            end

            if not warnedHero then
                local hero = quest:GetHero()
                if quest:IsDistanceBetweenThingsUnder(hero, me, BANDIT_TOLL_TRADER_WARN_DISTANCE) then
                    warnedHero = true
                    quest:SetStateBool("SafeTraderAppeared", true)
                    local convoId = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(convoId, hero)
                    if attackedByHero then
                        quest:AddLineToConversation(convoId, "TEXT_QST_011_SAFE_TRADER_WARNING_10_HATE", me, hero, false)
                    else
                        quest:AddLineToConversation(convoId, "TEXT_QST_011_SAFE_TRADER_WARNING_10", me, hero, false)
                    end
                end
            end

            local hitByHero = me:MsgIsHitByHero()
                or (me:MsgIsHitByAnyAggressiveSpecialAbilityFrom("SCRIPT_NAME_HERO")
                    and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

            if hitByHero then
                attackedByHero = true
                quest:EntitySetAsScared(me, true)
                me:FollowPreCalculatedRoute_NonBlocking(escapeRoute, ENTITY_MOVE_RUN, false, true)
            end

            if not quest:NewScriptFrame() then return end
        end
    end

    if me:IsAlive() then
        me:FadeOutAndKillEntity(true, TOLL_BANDIT_TIME_TO_FADE, true)
    else
        OnPredicateFail(quest, me)
    end
end
