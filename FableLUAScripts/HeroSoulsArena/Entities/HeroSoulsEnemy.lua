-- HeroSoulsEnemy.lua
-- Entity script for HeroSoulsEnemy in Q_HeroSoulsArena
-- Ported from NScript::CQ_HeroSoulsArenaScript::CHeroSoulsEnemy (Init/OnPredicateFail COMDAT-merged)

function Init(quest, me)
    HeroSoulsArenaState.CreatureCount = HeroSoulsArenaState.CreatureCount + 1
end

function Main(quest, me)
    local S = HeroSoulsArenaState
    if not me:IsAlive() then
        S.CreatureCount = S.CreatureCount - 1
        return
    end
    if not quest:NewScriptFrame(me) then
        S.CreatureCount = S.CreatureCount - 1
        return
    end

    quest:Pause(1.0)
    if not me:IsAlive() then
        S.CreatureCount = S.CreatureCount - 1
        return
    end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
    end

    while me:IsAlive() do
        if not quest:NewScriptFrame(me) then break end
    end

    S.CreatureCount = S.CreatureCount - 1
end
