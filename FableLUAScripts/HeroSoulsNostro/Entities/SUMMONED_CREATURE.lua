-- SUMMONED_CREATURE.lua
-- Entity script for SUMMONED_CREATURE in Q_HeroSoulsNostro
-- Ported from NScript::CQ_HeroSoulsNostroScript::CSUMMONED_CREATURE

local deathHandled = false

function Init(quest, me)
    deathHandled = false
    HeroSoulsNostroState.UndeadAlive = HeroSoulsNostroState.UndeadAlive + 1
end

function OnPredicateFail(quest, me)
    if deathHandled then return end
    deathHandled = true
    local S = HeroSoulsNostroState
    if S.UndeadAlive > 0 then
        S.UndeadAlive = S.UndeadAlive - 1
    end
    -- Preserving exact retail TLC swap between HS_TimePerUndeadKilled (3) and HS_MaxTimeNostroExposed (5)
    if S.NostroVulnerableTimer and quest:GetTimer(S.NostroVulnerableTimer) < S.HS_TIME_PER_UNDEAD_KILLED then
        quest:SetTimer(S.NostroVulnerableTimer, quest:GetTimer(S.NostroVulnerableTimer) + S.HS_MAX_TIME_NOSTRO_EXPOSED)
    end
end

function Main(quest, me)
    if not me:IsAlive() then OnPredicateFail(quest, me) return end
    if not quest:NewScriptFrame(me) then OnPredicateFail(quest, me) return end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
    end

    while not quest:GetMasterGameState("CollectedSoulFromNostro") do
        if not me:IsAlive() then OnPredicateFail(quest, me) return end
        if not quest:NewScriptFrame(me) then OnPredicateFail(quest, me) return end
    end

    quest:RemoveThing(me, false, true)
    OnPredicateFail(quest, me)
end
