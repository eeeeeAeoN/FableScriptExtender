-- IsAGuard entity script (ported from NScript::CQ_TraderConflictEvilScript::CIsAGuard)

local HERO_ABILITY_HEAL_LIFE_SPELL = 14

local function HitByHeroNonHeal(me)
    return me:MsgIsHitBy("SCRIPT_NAME_HERO")
        or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
            and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
end

local function HitByNonHero(me)
    return me:MsgIsHitBy("")
        and not me:MsgIsHitBy("SCRIPT_NAME_HERO")
        and (not me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
             or me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
end

function Main(quest, me)
    local S = TraderConflictEvilState
    if not quest:NewScriptFrame() then return end

    while not S.PlayerEngaged do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end

        if HitByNonHero(me) then
            quest:ModifyThingHealth(me, 40.0, false)
        elseif HitByHeroNonHeal(me) then
            S.PlayerEngaged = true
        end

        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0) then
            S.PlayerEngaged = true
        end
    end

    while me:IsAlive() do
        if not quest:NewScriptFrame() then return end
    end
end
