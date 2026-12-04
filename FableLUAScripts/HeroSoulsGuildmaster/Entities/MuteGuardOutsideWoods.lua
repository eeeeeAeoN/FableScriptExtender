-- MuteGuardOutsideWoods.lua
-- Entity script for MuteGuardOutsideWoods in Q_HeroSoulsGuildmaster
-- Ported from NScript::CQ_HeroSoulsGuildmasterScript::CMuteGuardOutsideWoods

local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

function Main(quest, me)
    local S = HeroSoulsGuildmasterState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while true do
        local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
        if hitByHero or S.OutsideWoodGuardsAttack then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    S.OutsideWoodGuardsAttack = true
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
    end
    me:ReleaseControl()

    while me:IsAlive() and quest:NewScriptFrame(me) do
    end
end
