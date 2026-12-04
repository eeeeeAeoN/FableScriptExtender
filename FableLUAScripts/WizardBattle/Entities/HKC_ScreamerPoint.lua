-- HKC_ScreamerPoint.lua
-- Entity script for HKC_ScreamerPoint in Q_WizardBattle
-- Ported from NScript::CQ_WizardBattleScript::CHKC_ScreamerPoint

local CurrentAlpha = 0

function Init(quest, me)
    CurrentAlpha = 0
end

function Main(quest, me)
    local S = WizardBattleState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    while not S.VillagersTurnOnHero do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while not S.MazeDefeated do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end

        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(hero, me, 20.0) then
            local screamer = quest:CreateCreature("CREATURE_SCREAMER_01", me:GetPos(), "SpawnedScreamer", true)
            CurrentAlpha = 0
            if screamer and not screamer:IsNull() then
                quest:GiveThingBestEnemyTarget(screamer, hero)
                while screamer:IsAlive() do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
                end
            end
        end
    end
end
