-- SUMMONED_CREATURE.lua
-- Entity script for Scorpion King's summoned mini-scorpions in Q_Arena
-- Ported from NScript::CQ_ArenaScript::CSUMMONED_CREATURE

local counted        = false
local terminatedDone = false

function Init(quest, me)
    counted        = false
    terminatedDone = false
end

function OnTerminated(quest, me)
    if terminatedDone then return end
    terminatedDone = true

    local S = ArenaState
    if counted then
        S.TotalCreatures[0] = math.max(0, (S.TotalCreatures[0] or 1) - 1)
    end
    if me:MsgIsKilledByHero() then
        S.NewCrowdPoints = S.NewCrowdPoints + 8
    end
end

function Main(quest, me)
    local S = ArenaState
    if not me:IsAlive() then return end

    S.TotalCreatures[0] = (S.TotalCreatures[0] or 0) + 1
    S.ExtraCreatures    = S.ExtraCreatures + 1
    counted             = true

    while me:IsAlive() and not me:IsUnconscious() do
        local hero = quest:GetHero()

        if me:MsgIsHitByHeroWithFlourish() then
            if S.GlobalCrowdTimer >= 0 and quest:GetTimer(S.GlobalCrowdTimer) <= 0 and hero and not hero:IsNull() then
                local sp = quest:GetNearestWithScriptName(hero, "ArenaSpawn")
                if sp and not sp:IsNull() and sp:IsAlive() then
                    local lvl = math.max(0, math.min(3, S.NewCrowdBaseLevel))
                    quest:PlayCriteriaSoundOnThing(sp, S.CrowdLoopTags[lvl][3])
                end
                quest:SetTimer(S.GlobalCrowdTimer, 10)
            end
            S.NewCrowdPoints = S.NewCrowdPoints + 5
        elseif me:MsgIsHitByHeroWithDecapitate() then
            if S.GlobalCrowdTimer >= 0 and quest:GetTimer(S.GlobalCrowdTimer) <= 8 and hero and not hero:IsNull() then
                local sp = quest:GetNearestWithScriptName(hero, "ArenaSpawn")
                if sp and not sp:IsNull() and sp:IsAlive() then
                    local lvl = math.max(0, math.min(3, S.NewCrowdBaseLevel))
                    quest:PlayCriteriaSoundOnThing(sp, S.CrowdLoopTags[lvl][3])
                end
                quest:SetTimer(S.GlobalCrowdTimer, 10)
            end
            S.NewCrowdPoints = S.NewCrowdPoints + 7
        end

        if S.HitByHero(me) then
            S.NewCrowdPoints = S.NewCrowdPoints + 2
        end

        if not quest:NewScriptFrame(me) then
            OnTerminated(quest, me)
            return
        end
    end

    OnTerminated(quest, me)
end
