-- BanditExtra entity script (ported from NScript::CQ_TraderConflictGoodScript::CBanditExtra)

function Main(quest, me)
    local S = TraderConflictGoodState
    quest:Pause(0.5)

    local hero = quest:GetHero()
    if #S.AllCreatures < 10 and hero and not hero:IsNull() and quest:IsDistanceBetweenThingsOver(me, hero, 14.0) then
        local bandit = quest:CreateCreature("CREATURE_BANDIT_GRUNT_LEVEL2", me:GetPos(), "")
        if bandit and not bandit:IsNull() then
            local d      = quest:GetDistanceBetweenThings(bandit, hero) / 15.0
            local chance = math.floor(d + 0.5)
            if d == chance - 1.0 then
                chance = chance - 1
            end
            if chance > 3 then chance = 3 end
            if chance < 1 then chance = 1 end
            if math.random(0, chance - 1) == 0 then
                quest:GiveThingBestEnemyTarget(bandit, hero)
            end
        end
        S.UpdateLiveEnemies(quest)
    end
end
