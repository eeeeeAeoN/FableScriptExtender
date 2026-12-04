-- CeremonialEffect.lua
-- Entity script for CeremonialEffect in Q_OpeningGraveyardSecretPassage
-- Ported from NScript::CQ_OpeningGraveyardSecretPassageScript::CCeremonialEffect

local EXPERIENCE_GRANT_SMALL = 10

function Main(quest, me)
    local S = OpeningGraveyardSecretPassageState
    if not me:IsAlive() then return end

    local idx = tonumber(me:GetDataString()) or 1
    local objDef = S.HeroObjects[idx] or S.HeroObjects[1]
    local activated = false
    local fx = nil

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsObjectInThingsPossession(objDef, hero) then
            break
        end
        if not activated then
            if S.skeleton_visited then
                quest:MiniMapAddMarker(me, "HUD_ORB_GREEN_SMALL")
                fx = quest:CreateEffectAtPos("GRAVEYARD_SPARKLES_GRAVE", me:GetPos(), 0.0, false, true)
                activated = true
            end
        else
            if not fx or fx:IsNull() or not fx:IsAlive() then
                fx = quest:CreateEffectAtPos("GRAVEYARD_SPARKLES_GRAVE", me:GetPos(), 0.0, false, true)
            end
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:GiveHeroExperience(EXPERIENCE_GRANT_SMALL)
    quest:MiniMapRemoveMarker(me)
    if fx and not fx:IsNull() and fx:IsAlive() then
        quest:RemoveThing(fx, false, true)
    end

    if S.doors_open then
        local sp = quest:GetNearestWithScriptName(me, "SecretPassageUndeadSpawn")
        if sp and not sp:IsNull() and sp:IsAlive() then
            local zombie = quest:CreateCreature("CREATURE_OK_UNDEAD_LIEUTENANT_AXE_LOW_DETAIL", sp:GetPos(), "")
            local hero = quest:GetHero()
            if zombie and not zombie:IsNull() and zombie:IsAlive() and hero and not hero:IsNull() then
                quest:GiveThingBestEnemyTarget(zombie, hero)
            end
        end
    end

    while me:IsAlive() and quest:NewScriptFrame(me) do end
end
