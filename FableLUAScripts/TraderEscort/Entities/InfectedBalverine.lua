-- InfectedBalverine.lua
-- Entity script for InfectedBalverine in Darkwood (TraderEscort)
-- Port of NScript::CQ_TraderEscortScript::CInfectedBalverine

local TE_BALVERINE_TIME_TO_GO_DISTANCE = 25.0
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

function Init(quest, me)
end

function Main(quest, me)
    if not quest:NewScriptFrame(me) or not me:IsAlive() then return end

    while not me:AcquireControl(4) do
        if not quest:NewScriptFrame(me) or not me:IsAlive() then return end
    end

    local timeToGo = false

    while true do
        if not quest:NewScriptFrame(me) or not me:IsAlive() then
            me:ReleaseControl()
            return
        end

        if not me:IsPerformingScriptTask() then
            me:PlayLoopingAnimation_NonBlocking("ST_MUNCH", -1, false, false)
        end

        local hero = quest:GetHero()
        if hero and quest:IsDistanceBetweenThingsUnder(me, hero, TE_BALVERINE_TIME_TO_GO_DISTANCE) then
            me:ClearAllActionsIncludingLoopingAnimations()
            timeToGo = true
        end

        local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

        if hitByHero then
            timeToGo = true
        end

        if quest:GetStateBool("MissionFailed") or timeToGo then
            quest:SetStateBool("InfectedTraderCanGetUp", true)
            me:PlayCombatAnimation_NonBlocking("LEAP_STRAIGHT_UP", false)
            while me:IsPerformingScriptTask() do
                if not quest:NewScriptFrame(me) or not me:IsAlive() then
                    me:ReleaseControl()
                    return
                end
            end

            me:ReleaseControl()
            quest:RemoveThing(me, false, true)
            return
        end
    end
end
