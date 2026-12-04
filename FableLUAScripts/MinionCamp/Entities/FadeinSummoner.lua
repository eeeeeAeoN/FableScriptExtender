-- FadeinSummoner.lua
-- Entity script for FadeinSummoner in Q_MinionCamp
-- Ported from NScript::CQ_MinionCampScript::CFadeinSummoner

local SCRIPT_AI_PRIORITY_HIGHEST = 5

local MyAlpha = 0.0
local AlphaGradient = -0.1 / 72.0
local AlphaMax = false

function Init(quest, me)
    MyAlpha = 0.0
    AlphaGradient = -0.1 / 72.0
    AlphaMax = false
    quest:EntitySetAlpha(me, 0.0, true)
end

local function GetAlphaChange(quest)
    local S = MinionCampState
    if S.ChantTimer and quest:GetTimer(S.ChantTimer) > 0 then
        return AlphaGradient * quest:GetTimer(S.ChantTimer) + 0.12
    end
    return 0.02
end

local function PhaseMe(quest, me)
    local delta = GetAlphaChange(quest)
    if AlphaMax then
        MyAlpha = MyAlpha - delta
        if MyAlpha <= 0.0 then
            AlphaMax = false
            MyAlpha = -MyAlpha
        end
    else
        MyAlpha = MyAlpha + delta
        if MyAlpha >= 0.85 then
            AlphaMax = true
            MyAlpha = 0.85
        end
    end
    quest:EntitySetAlpha(me, MyAlpha, true)
end

function Main(quest, me)
    local S = MinionCampState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:SetIsPushableByHero(me, false)
    quest:SetIsThingForcePushable(me, false)
    quest:EntitySetAsRespondToHit(me, false)
    quest:EntitySetAsDamageable(me, false)
    quest:MiniMapRemoveMarker(me)
    quest:EntitySetTargetable(me, false)
    quest:EntitySetInFaction(me, "FACTION_NEUTRAL")
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)

    local pulsingFX = quest:CreateEffectAtPos("SUMMONER_ALTER_ACTIVE", me:GetPos(), 0.0, false, false)

    while S.CurrentStage ~= S.MC_STAGE_ONE do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    me:PlayLoopingAnimation("BREATHE_IDLE", -1, false, false)

    local specialIdleTimer  = quest:RegisterTimer()
    local fxTimer           = quest:RegisterTimer()
    local idleFinishedTimer = quest:RegisterTimer()
    quest:SetTimer(specialIdleTimer, 25)
    quest:SetTimer(fxTimer, 12)
    local specialIdlePlaying = false

    while S.CurrentStage == S.MC_STAGE_ONE or S.CurrentStage == S.MC_STAGE_TWO do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(specialIdleTimer)
            quest:DeregisterTimer(fxTimer)
            quest:DeregisterTimer(idleFinishedTimer)
            return
        end

        if MinionCampState.HitByHero(me) then
            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                quest:EntitySetThingAsAllyOfThing(me, hero)
                quest:EntitySetThingAsAllyOfThing(hero, me)
            end
        end

        PhaseMe(quest, me)

        if quest:GetTimer(fxTimer) == 0 and (not pulsingFX or pulsingFX:IsNull() or not pulsingFX:IsAlive()) then
            pulsingFX = quest:CreateEffectAtPos("SUMMONER_ALTAR_ACTIVE", me:GetPos(), 0.0, false, false)
            quest:SetTimer(fxTimer, 8)
        end

        if quest:GetTimer(specialIdleTimer) == 0 then
            me:ClearAllActionsIncludingLoopingAnimations()
            if math.random(0, 1) == 0 then
                me:PlayAnimation("MC_SPECIAL_IDLE_1", false, false, false)
            else
                me:PlayAnimation("MC_SPECIAL_IDLE_2", false, false, false)
            end
            quest:SetTimer(specialIdleTimer, 20)
            specialIdlePlaying = true
            quest:SetTimer(idleFinishedTimer, 4)
        end

        if specialIdlePlaying and quest:GetTimer(idleFinishedTimer) == 0 then
            me:PlayLoopingAnimation("BREATHE_IDLE", -1, false, false)
            specialIdlePlaying = false
        end
    end

    if pulsingFX and not pulsingFX:IsNull() and pulsingFX:IsAlive() then
        quest:RemoveThing(pulsingFX, false, true)
    end
    me:ReleaseControl()

    quest:DeregisterTimer(specialIdleTimer)
    quest:DeregisterTimer(fxTimer)
    quest:DeregisterTimer(idleFinishedTimer)

    while me:IsAlive() and quest:NewScriptFrame(me) do
    end
end
