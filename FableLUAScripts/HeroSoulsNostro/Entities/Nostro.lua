-- Nostro.lua
-- Entity script for Nostro in Q_HeroSoulsNostro
-- Ported from NScript::CQ_HeroSoulsNostroScript::CNostro

local deathHandled = false

function Init(quest, me)
    deathHandled = false
end

function OnPredicateFail(quest, me)
    if deathHandled then return end
    if not me or me:IsNull() or me:MsgIsKilledBy("") or me:IsDead() or not me:IsAlive() then
        deathHandled = true
        quest:SetMasterGameState("CollectedSoulFromNostro", true)
    end
end

local function FadeAlpha(quest, me, fromAlpha, toAlpha, duration)
    local steps = math.max(1, math.floor(duration * 15))
    for i = 1, steps do
        if not me:IsAlive() then return false end
        local alpha = fromAlpha + (toAlpha - fromAlpha) * (i / steps)
        quest:EntitySetAlpha(me, alpha, true)
        if not quest:NewScriptFrame(me) then return false end
    end
    if me:IsAlive() then
        quest:EntitySetAlpha(me, toAlpha, true)
    end
    return true
end

function Main(quest, me)
    local S = HeroSoulsNostroState
    if not me:IsAlive() then OnPredicateFail(quest, me) return end
    if not quest:NewScriptFrame(me) then OnPredicateFail(quest, me) return end

    while me:IsAlive() do
        quest:SetIsThingForcePushable(me, false)
        quest:EntitySetAsKillable(me, false, false)
        quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
        quest:EntitySetAsRespondToHit(me, false)
        quest:EntitySetAsDamageable(me, false)
        quest:PlaySoundOnThing(me, "SND_MM_NOSTRO_FADING")
        if not FadeAlpha(quest, me, 1.0, 0.3, 1.0) then
            OnPredicateFail(quest, me)
            return
        end

        while not S.NostroVulnerableTimer or quest:GetTimer(S.NostroVulnerableTimer) <= 0 do
            if not me:IsAlive() then OnPredicateFail(quest, me) return end
            if not quest:NewScriptFrame(me) then OnPredicateFail(quest, me) return end
        end

        quest:EntitySetAsKillable(me, true, true)
        quest:EntitySetAsToAddToComboMultiplierWhenHit(me, true)
        quest:EntitySetAsRespondToHit(me, true)
        quest:EntitySetAsDamageable(me, true)
        if not FadeAlpha(quest, me, 0.3, 1.0, 1.0) then
            OnPredicateFail(quest, me)
            return
        end

        while S.NostroVulnerableTimer and quest:GetTimer(S.NostroVulnerableTimer) ~= 0 do
            if not me:IsAlive() then OnPredicateFail(quest, me) return end
            if not quest:NewScriptFrame(me) then OnPredicateFail(quest, me) return end
        end

        if not quest:NewScriptFrame(me) then break end
    end

    OnPredicateFail(quest, me)
end
