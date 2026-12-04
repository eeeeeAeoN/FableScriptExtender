-- Summoner2.lua
-- Entity script for Summoner2 in Q_HeroSoulsArena
-- Ported from NScript::CQ_HeroSoulsArenaScript::CSummoner2

local HERO_ABILITY_HEAL_LIFE_SPELL = 14

function Main(quest, me)
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    while me:IsAlive() do
        local hit = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
        if hit then
            HeroSoulsArenaState.PlayerHitSummoner2 = true
            return
        end
        if not quest:NewScriptFrame(me) then return end
    end
end
