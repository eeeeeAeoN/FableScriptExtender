-- UndeadSoldier.lua
-- Entity script for UndeadSoldier in Q_HeroSoulsNostro
-- Ported from NScript::CQ_HeroSoulsNostroScript::CUndeadSoldier

function Main(quest, me)
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    quest:EntitySetAsDamageable(me, false)
    quest:EntitySetInFaction(me, "FACTION_GUARDS_ENEMY")

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0) then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:EntitySetAsDamageable(me, true)

    while me:IsAlive() and quest:NewScriptFrame(me) do
    end
end
