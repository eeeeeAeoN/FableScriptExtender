-- TC_BanditFighter entity script (ported from NScript::CQ_TraderConflictEvilScript::CTC_BanditFighter)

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

local function PlayConvLine(quest, me, tag)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return end
    local cid = quest:AddNewConversation(me, false, false)
    quest:AddPersonToConversation(cid, hero)
    quest:AddLineToConversation(cid, tag, me, hero, false)
end

function Main(quest, me)
    local S = TraderConflictEvilState
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then return end

    local hitWarning = false
    quest:EntitySetInFaction(me, "FACTION_BANDITS_FRIENDLY")
    quest:MiniMapAddMarker(me, "HUD_ORB_GREEN_SMALL")

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetThingAsAllyOfThing(me, hero)
        quest:EntitySetThingAsAllyOfThing(hero, me)
    end

    while not S.QuestStartScreened do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end

    local guard = quest:GetNearestWithScriptName(me, "IsAGuard")
    if guard and not guard:IsNull() then
        quest:GiveThingBestEnemyTarget(me, guard)
    end

    while not S.PlayerEngaged do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
        if HitByNonHero(me) then
            quest:ModifyThingHealth(me, 100.0, false)
        elseif HitByHeroNonHeal(me) then
            S.PlayerEngaged = true
        end
        hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0) then
            S.PlayerEngaged = true
        end
    end

    while not S.MissionSucceeded do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end

        if HitByHeroNonHeal(me) then
            if hitWarning then
                local bandit = quest:GetNearestWithScriptName(me, "TC_BanditFighter")
                if bandit and not bandit:IsNull() and quest:IsDistanceBetweenThingsUnder(me, bandit, 15.0) then
                    S.HeroAttackedBandit = true
                end
            else
                PlayConvLine(quest, me, "TEXT_QST_B12_BANDIT_ON_HIT_10")
                hitWarning = true
            end
        end

        hero = quest:GetHero()
        if S.HeroAttackedBandit and hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0) then
            if math.random(0, 4) == 0 then
                PlayConvLine(quest, me, "TEXT_QST_B12_BANDIT_SEEKING_REVENGE_10")
            end
            quest:GiveThingBestEnemyTarget(me, hero)
            quest:EntityUnsetThingAsAllyOfThing(me, hero)
            quest:EntityUnsetThingAsAllyOfThing(hero, me)
            while not S.MissionSucceeded do
                if not me:IsAlive() or not quest:NewScriptFrame() then return end
            end
            break
        end
    end

    if me:IsAlive() then
        quest:RemoveThing(me, false, true)
    end
end
