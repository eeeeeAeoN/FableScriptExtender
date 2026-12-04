-- BattleMinion.lua
-- Entity script for BattleMinion in Q_EndGameFocalSites
-- Ported from NScript::CQ_EndGameFocalSitesScript::CBattleMinion

function Main(quest, me)
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    quest:CreateThread("EndGameFocalSites_FadeCreatureUp", { args = { me } })
    quest:EntitySetInFaction(me, "FACTION_MONSTERS")

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetFacingAngleTowardsThing(me, hero, true)
    end

    while true do
        hero = quest:GetHero()
        if not hero or hero:IsNull() or not quest:IsDistanceBetweenThingsUnder(me, hero, 18.0) then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:FadeOutAndKillEntity(me, true, 0.2, true)
end
