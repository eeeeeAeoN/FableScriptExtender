-- KGG_SurpriseBalverine entity script (ported from NScript::CV_KnotholeGladeGatesScript::CKGG_SurpriseBalverine)

local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

local PredicateFailed = false

function Init(quest, me)
    PredicateFailed = false
end

function OnPredicateFail(quest, me)
    if PredicateFailed then return end
    PredicateFailed = true
    if me:MsgIsKilledBy("") or me:IsDead() or not me:IsAlive() then
        KnotholeGladeGatesState.FirstBalvDead = true
    end
end

local function CheckAlive(quest, me)
    if me:MsgIsKilledBy("") then
        OnPredicateFail(quest, me)
        return false
    end
    return me:IsAlive()
end

function Main(quest, me)
    local S = KnotholeGladeGatesState
    if not quest:NewScriptFrame() then return end
    if not CheckAlive(quest, me) then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not CheckAlive(quest, me) or not quest:NewScriptFrame() then return end
    end

    quest:SetThingPersistent(me, true)
    local sightTimer   = quest:RegisterTimer()
    local timerStarted = false

    local corpse = quest:GetThingWithScriptName("WB_DeadVillager")
    if corpse and not corpse:IsNull() then
        quest:EntitySetFacingAngleTowardsThing(me, corpse, false)
    end
    me:PlayLoopingAnimation("ST_MUNCH", -1, false, false)

    while true do
        local hero = quest:GetHero()
        local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

        if (hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 5.0))
           or hitByHero
           or (timerStarted and quest:GetTimer(sightTimer) <= 0) then
            break
        end

        if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
            if not me:IsAlive() or me:IsDead() then OnPredicateFail(quest, me) end
            quest:DeregisterTimer(sightTimer)
            me:ReleaseControl()
            return
        end

        hero = quest:GetHero()
        if not timerStarted and quest:IsCameraPosOnScreen(me:GetPos())
           and hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 10.0) then
            timerStarted = true
            quest:SetTimer(sightTimer, 8)
        end
    end

    if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
        if not me:IsAlive() or me:IsDead() then OnPredicateFail(quest, me) end
        quest:DeregisterTimer(sightTimer)
        me:ReleaseControl()
        return
    end

    me:ClearAllActionsIncludingLoopingAnimations()

    if CheckAlive(quest, me) then
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            quest:GiveThingBestEnemyTarget(me, hero)
        end
        if not quest:NewScriptFrame() then
            if not me:IsAlive() or me:IsDead() then OnPredicateFail(quest, me) end
            quest:DeregisterTimer(sightTimer)
            me:ReleaseControl()
            return
        end
        me:ReleaseControl()
        while CheckAlive(quest, me) do
            if not quest:NewScriptFrame() then break end
        end
        if not me:IsAlive() or me:IsDead() then OnPredicateFail(quest, me) end
    else
        OnPredicateFail(quest, me)
        me:ReleaseControl()
    end

    quest:DeregisterTimer(sightTimer)
end
