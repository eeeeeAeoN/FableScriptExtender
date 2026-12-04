-- Spectator entity script (ported from NScript::CV_HeroDuelScript::CSpectator)

local SCRIPT_AI_PRIORITY_HIGH      = 3
local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

local CHEER_ANIMS = {
    [0] = "SCRIPT_CHEER_1",
    [1] = "SCRIPT_CHEER_2",
    [2] = "SCRIPT_CHEER_3",
}

local FacingThunder = true

function Init(quest, me)
    FacingThunder = true
    quest:EntitySetAsDamageable(me, false)
    quest:EntitySetAsKillable(me, false, true)
end

local function Acquire(quest, thing, priority)
    while not thing:AcquireControl(priority) do
        if not thing:IsAlive() or not quest:NewScriptFrame() then return false end
    end
    return true
end

function Main(quest, me)
    local S = HeroDuelState

    if not S.GotToExecutionTree then
        quest:EntitySetInLimbo(me, true, false)
    end

    if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGH) then return end

    while not S.GotToExecutionTree do
        if not me:IsAlive() or not quest:NewScriptFrame() then
            me:ReleaseControl()
            return
        end
    end

    quest:EntitySetInLimbo(me, false, true)
    me:ReleaseControl()
    if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then return end

    while not S.DuelStarted do
        if not me:IsAlive() or not quest:NewScriptFrame() then
            me:ReleaseControl()
            return
        end
    end

    local cheerTimer = quest:RegisterTimer()
    quest:SetTimer(cheerTimer, math.random(2, 61))

    local thunder = quest:GetThingWithScriptName("Thunder")
    if thunder and not thunder:IsNull() then
        quest:EntitySetFacingAngleTowardsThing(me, thunder, true)
    end

    while not S.StopSupportersCheering do
        if not me:IsAlive() or not quest:NewScriptFrame() then
            quest:DeregisterTimer(cheerTimer)
            me:ReleaseControl()
            return
        end

        if quest:GetTimer(cheerTimer) == 0 then
            S.OkToCheer = true
        end

        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame() then
                quest:DeregisterTimer(cheerTimer)
                me:ReleaseControl()
                return
            end
        end

        me:PlayAnimation(CHEER_ANIMS[math.random(0, 2)], true, false, false)

        local hero = quest:GetHero()
        if S.OkToCheer and hero and not hero:IsNull() then
            S.OkToCheer = false
            local idx = S.SupportThunder and math.random(6, 10) or math.random(1, 10)
            local tag = "TEXT_QST_044_HERO_DUEL_CHEERING_" .. tostring(idx * 10)

            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            quest:AddLineToConversation(cid, tag, me, hero, false)

            if FacingThunder then
                quest:EntitySetFacingAngleTowardsThing(me, hero, true)
                FacingThunder = false
            else
                thunder = quest:GetThingWithScriptName("Thunder")
                if thunder and not thunder:IsNull() then
                    quest:EntitySetFacingAngleTowardsThing(me, thunder, true)
                end
                FacingThunder = true
            end

            quest:SetTimer(cheerTimer, math.random(2, 61))
        end

        if not S.SupportThunder then
            local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
                or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                    and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

            if hitByHero then
                S.TimesHitSpectators = S.TimesHitSpectators + 1
                if S.TimesHitSpectators >= 3 and hero and not hero:IsNull() then
                    S.SupportThunder = true
                    local cid = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(cid, hero)
                    quest:AddLineToConversation(cid, "TEXT_QST_044_HERO_DUEL_JEERING_10", me, hero, false)
                end
            end
        end
    end

    if not S.SaidSurprisedLine then
        S.SaidSurprisedLine = true
    end

    quest:DeregisterTimer(cheerTimer)
    me:ReleaseControl()
end
