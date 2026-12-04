-- BattleGuard.lua
-- Entity script for BattleGuard in Q_EndGameFocalSites
-- Ported from NScript::CQ_EndGameFocalSitesScript::CBattleGuard

function Init(quest, me)
    quest:EntitySetOpinionReactionsEnabled(me, false)
end

function Main(quest, me)
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    quest:EntitySetInFaction(me, "FACTION_VILLAGERS")

    while true do
        local hero = quest:GetHero()
        if not hero or hero:IsNull() or not quest:IsDistanceBetweenThingsUnder(me, hero, 18.0) then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:FadeOutAndKillEntity(me, true, 1.0, true)
end
