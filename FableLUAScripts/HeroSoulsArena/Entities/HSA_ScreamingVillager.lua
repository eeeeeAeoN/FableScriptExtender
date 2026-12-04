-- HSA_ScreamingVillager.lua
-- Entity script for HSA_ScreamingVillager in Q_HeroSoulsArena
-- Ported from NScript::CQ_HeroSoulsArenaScript::CHSA_ScreamingVillager

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_RUN            = 1

function Main(quest, me)
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 50.0) then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    local exitMarker = quest:GetThingWithScriptName("RunAwayMarker")
    quest:EntitySetAsScared(me, true)

    if exitMarker and not exitMarker:IsNull() then
        while not quest:IsDistanceBetweenThingsUnder(me, exitMarker, 2.0) do
            if not me:IsPerformingScriptTask() then
                me:MoveToPosition(exitMarker:GetPos(), 1.0, ENTITY_MOVE_RUN)
            end
            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end
    end

    quest:FadeOutAndKillEntity(me, true, 2.5, true)
    me:ReleaseControl()
end
