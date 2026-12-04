-- InitialScreamerPoint.lua
-- Entity script for InitialScreamerPoint in Q_WizardBattle
-- Ported from NScript::CQ_WizardBattleScript::CInitialScreamerPoint

local CurrentAlpha = 0

function Init(quest, me)
    CurrentAlpha = 0
end

function Main(quest, me)
    local S = WizardBattleState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    while not S.MazeDefeated do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end

        while true do
            local hero = quest:GetHero()
            if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(hero, me, 20.0) then
                break
            end
            if S.MazeDefeated or not me:IsAlive() or not quest:NewScriptFrame(me) then return end
        end

        if S.NumberOfScreamersAlive < 3 and not S.MazeDefeated then
            local screamer = quest:CreateCreature("CREATURE_SCREAMER_01", me:GetPos(), "SpawnedScreamer", true)
            if screamer and not screamer:IsNull() then
                local hero = quest:GetHero()
                if hero and not hero:IsNull() then
                    quest:GiveThingBestEnemyTarget(screamer, hero)
                end
                S.NumberOfScreamersAlive = S.NumberOfScreamersAlive + 1
                while screamer:IsAlive() do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then
                        S.NumberOfScreamersAlive = S.NumberOfScreamersAlive - 1
                        return
                    end
                end
                S.NumberOfScreamersAlive = S.NumberOfScreamersAlive - 1
            end
        end

        while true do
            local hero = quest:GetHero()
            if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsOver(hero, me, 20.0) then
                break
            end
            if S.MazeDefeated or not me:IsAlive() or not quest:NewScriptFrame(me) then return end
        end
    end
end
