-- EndGameJackOfBladesBoss.lua
-- Entity script for EndGameJackOfBladesBoss in Q_EndGameBossBattle
-- Ported from NScript::CQ_EndGameBossBattleScript::CEndGameJackOfBladesBoss

function Main(quest, me)
    local S = EndGameBossBattleState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_CORE")

    while not S.IntroFinished do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
    end

    while me:IsAlive() do
        if not quest:NewScriptFrame(me) then return end
    end
end
