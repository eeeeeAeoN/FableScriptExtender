-- TC_Villager entity script (ported from NScript::CQ_TraderConflictEvilScript::CTC_Villager)

local HERO_ABILITY_HEAL_LIFE_SPELL = 14
local SEX_FEMALE                   = 1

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
    if not quest:IsRegionLoaded("BarrowFields") then return end

    while not S.QuestStartScreened do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end

    quest:EntitySetAsScared(me, true)
    quest:ClearThingHasInformation(me)
    quest:EntitySetCombatEnabled(me, false)

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntityUnsetThingAsAllyOfThing(me, hero)
        quest:EntityUnsetThingAsAllyOfThing(hero, me)
    end

    while not S.PlayerEngaged do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
        if HitByNonHero(me) then
            quest:ModifyThingHealth(me, 100.0, false)
        elseif HitByHeroNonHeal(me) then
            S.PlayerEngaged = true
        end
    end

    S.EnsureScreamTimer(quest)
    while me:IsAlive() do
        hero = quest:GetHero()
        if S.ScreamOutTimer and quest:GetTimer(S.ScreamOutTimer) == 0
           and hero and not hero:IsNull()
           and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0) then
            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            local tag = (quest:EntityGetSex(me) == SEX_FEMALE)
                and "TEXT_QST_B12_VILLAGER_FEMALE_PANIC"
                or "TEXT_QST_B12_VILLAGER_MALE_PANIC"
            quest:AddLineToConversation(cid, tag, me, hero, false)
            quest:SetTimer(S.ScreamOutTimer, math.random(0, 14) + 15)
        end
        if not quest:NewScriptFrame() then return end
    end
end
