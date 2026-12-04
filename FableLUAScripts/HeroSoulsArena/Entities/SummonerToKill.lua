-- SummonerToKill.lua
-- Entity script for SummonerToKill in Q_HeroSoulsArena
-- Ported from NScript::CQ_HeroSoulsArenaScript::CSummonerToKill (Init/OnPredicateFail COMDAT-merged)

local SCRIPT_AI_PRIORITY_HIGHEST = 5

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

    if not S.PlayedArenaCS then
        while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not me:IsAlive() then
                S.CreatureCount = S.CreatureCount - 1
                return
            end
            if not quest:NewScriptFrame(me) then
                S.CreatureCount = S.CreatureCount - 1
                return
            end
        end
        while not S.FirstWaveAttack do
            if not me:IsAlive() then
                S.CreatureCount = S.CreatureCount - 1
                return
            end
            if not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                S.CreatureCount = S.CreatureCount - 1
                return
            end
        end
        me:ReleaseControl()
    end

    while me:IsAlive() do
        if not quest:NewScriptFrame(me) then break end
    end

    S.CreatureCount = S.CreatureCount - 1
end
