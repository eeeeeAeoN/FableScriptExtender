-- StartGravekeeperCutsceneMarker.lua
-- Entity script for StartGravekeeperCutsceneMarker in Q_OpeningGraveyardSecretPassage
-- Ported from NScript::CQ_OpeningGraveyardSecretPassageScript::CStartGravekeeperCutsceneMarker

function Main(quest, me)
    if not me:IsAlive() then return end
    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(hero, me, 5.0) then
            OpeningGraveyardSecretPassageState.GravekeeperCutsceneStart = true
            return
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
end
