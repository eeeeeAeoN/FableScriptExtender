-- WaitingGuardInWoods.lua
-- Entity script for WaitingGuardInWoods in Q_HeroSoulsGuildmaster
-- Ported from NScript::CQ_HeroSoulsGuildmasterScript::CWaitingGuardInWoods (Init/OnPredicateFail COMDAT-merged)

local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

local deathHandled = false

function Init(quest, me)
    deathHandled = false
    HeroSoulsGuildmasterState.GuardInWoodsCount = HeroSoulsGuildmasterState.GuardInWoodsCount + 1
end

function OnPredicateFail(quest, me)
    if deathHandled then return end
    if me:MsgIsKilledBy("") or me:IsDead() or not me:IsAlive() then
        deathHandled = true
        if HeroSoulsGuildmasterState.GuardInWoodsCount > 0 then
            HeroSoulsGuildmasterState.GuardInWoodsCount = HeroSoulsGuildmasterState.GuardInWoodsCount - 1
        end
    end
end

function Main(quest, me)
    local S = HeroSoulsGuildmasterState
    if not me:IsAlive() then OnPredicateFail(quest, me) return end
    if not quest:NewScriptFrame(me) then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() then OnPredicateFail(quest, me) return end
        if not quest:NewScriptFrame(me) then return end
    end

    while not S.PlayedGuildMasterCS do
        if not me:IsAlive() then OnPredicateFail(quest, me) return end
        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    quest:MiniMapAddMarker(me, "HUD_ORB_RED_SMALL")

    while true do
        local hero = quest:GetHero()
        local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

        local triggered = (S.DistanceReached == 2) or hitByHero
        if not triggered and hero and not hero:IsNull() then
            if quest:IsDistanceBetweenThingsUnder(me, hero, S.HS_GM_GUARD_DISTANCE) then
                triggered = true
            elseif quest:IsDistanceBetweenThingsUnder(me, hero, S.HS_GM_LONG_DISTANCE)
                   and quest:IsCameraPosOnScreen(me:GetPos()) then
                triggered = true
            end
        end

        if triggered then break end
        if not me:IsAlive() then me:ReleaseControl(); OnPredicateFail(quest, me) return end
        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            OnPredicateFail(quest, me)
            return
        end
    end

    me:ReleaseControl()
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
    end

    while me:IsAlive() do
        if not quest:NewScriptFrame(me) then break end
    end

    OnPredicateFail(quest, me)
end
