-- SP_NymphTrigger.lua
-- Entity script for SP_NymphTrigger in Q_SecretPassage
-- Ported from NScript::CQ_SecretPassageScript::CSP_NymphTrigger

function Main(quest, me)
    if not me:IsAlive() then return end

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(hero, me, 10.0) then
            quest:CreateCreature("CREATURE_SUCCUBUS_NYMPH_01", me:GetPos(), "EnemySeekingHero")
            return
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
end
