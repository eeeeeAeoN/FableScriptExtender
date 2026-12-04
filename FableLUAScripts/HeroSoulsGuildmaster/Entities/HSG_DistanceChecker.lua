-- HSG_DistanceChecker.lua
-- Entity script for HSG_DistanceChecker in Q_HeroSoulsGuildmaster
-- Ported from NScript::CQ_HeroSoulsGuildmasterScript::CHSG_DistanceChecker

function Main(quest, me)
    local S = HeroSoulsGuildmasterState
    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, S.HS_GM_LONG_DISTANCE) then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    S.DistanceReached = 1

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, S.HS_GM_SHORT_DISTANCE) then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    S.DistanceReached = 2
end
