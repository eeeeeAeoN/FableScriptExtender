-- FleshEatingBalverine.lua
-- Entity script for FleshEatingBalverine in Darkwood (TraderEscort)
-- Port of NScript::CQ_TraderEscortScript::CFleshEatingBalverine

local TE_BALVERINE_TIME_TO_GO_DISTANCE = 25.0
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

function Init(quest, me)
end

function Main(quest, me)
    if not quest:NewScriptFrame(me) or not me:IsAlive() then return end

    while not quest:GetStateBool("ShownBalverine") do
        if not quest:NewScriptFrame(me) or not me:IsAlive() then return end
    end

    while not me:AcquireControl(4) do
        if not quest:NewScriptFrame(me) or not me:IsAlive() then return end
    end

    local spottedHero = false
    local timeToGo = false
    local dinner = quest:GetThingWithScriptName("BalverineDinner")

    while true do
        if not quest:NewScriptFrame(me) or not me:IsAlive() then
            me:ReleaseControl()
            return
        end

        if not spottedHero then
            if not me:IsPerformingScriptTask() then
                me:PlayAnimation_NonBlocking("ST_MUNCH", false, false, false)
                if dinner and not dinner:IsNull() then
                    quest:EntityPlayObjectAnimation(dinner, "EATEN_BY_BALVERINE", false)
                end
            end

            local hero = quest:GetHero()
            if hero and quest:IsDistanceBetweenThingsUnder(me, hero, TE_BALVERINE_TIME_TO_GO_DISTANCE) then
                spottedHero = true
                while me:IsPerformingScriptTask() do
                    if not quest:NewScriptFrame(me) or not me:IsAlive() then
                        me:ReleaseControl()
                        return
                    end
                end
                timeToGo = true
            end
        end

        local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

        if hitByHero or timeToGo then
            me:PlayCombatAnimation_NonBlocking("LEAP_STRAIGHT_UP", false)
            while me:IsPerformingScriptTask() do
                if not quest:NewScriptFrame(me) or not me:IsAlive() then
                    me:ReleaseControl()
                    return
                end
            end

            quest:SetStateInt(
                "BalverinesToSurpriseHeroNeeded",
                (quest:GetStateInt("BalverinesToSurpriseHeroNeeded") or 0) + 1
            )
            me:ReleaseControl()
            quest:RemoveThing(me, false, true)
            return
        end
    end
end
