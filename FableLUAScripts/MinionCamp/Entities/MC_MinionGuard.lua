-- MC_MinionGuard.lua
-- Entity script for MC_MinionGuard in Q_MinionCamp
-- Ported from NScript::CQ_MinionCampScript::CMC_MinionGuard

local Target = nil

function Main(quest, me)
    while me:IsAlive() do
        if me:MsgIsHitBy("") and MinionCampState.IsAssignedAsHeroAttacker(me) then
            local attacker = me:MsgWhoHitMe()
            if attacker and not attacker:IsNull() then
                local hero = quest:GetHero()
                if not Target or Target:IsNull() then
                    if hero and not hero:IsNull() and not attacker:IsEqualTo(hero) then
                        quest:GiveThingBestEnemyTarget(me, attacker)
                        Target = attacker
                    end
                elseif not attacker:IsEqualTo(Target) then
                    quest:GiveThingBestEnemyTarget(me, attacker)
                    Target = attacker
                end
            end
        end
        if not quest:NewScriptFrame(me) then return end
    end
end
