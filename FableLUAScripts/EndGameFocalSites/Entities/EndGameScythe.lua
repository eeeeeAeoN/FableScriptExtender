-- EndGameScythe.lua
-- Entity script for EndGameScythe in Q_EndGameFocalSites
-- Ported from NScript::CQ_EndGameFocalSitesScript::CEndGameScythe

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local GROUP_SELECT_NONE          = 0
local ENTITY_MOVE_RUN            = 1

function Main(quest, me)
    local S = EndGameFocalSitesState
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:EntitySetAsDamageable(me, false)
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetInFaction(me, "FACTION_VILLAGERS")
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        me:ReleaseControl()
        -- Actor key is "ROSE" in CS_FOCALSITE_1_INTRO
        quest:RunCutsceneWithSetup("CS_FOCALSITE_1_INTRO", { HERO = hero, ROSE = me }, nil, false, true, true)
    else
        me:ReleaseControl()
    end

    if not S.QuestStartScreenShown then
        quest:KickOffQuestStartScreen(S.GetQuestName(quest), true, false)
        S.QuestStartScreenShown = true
    end

    while not S.JackLeaves do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end
            quest:StartMovieSequence("")
            quest:PauseAllNonScriptedEntities(true)

            hero = quest:GetHero()
            if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
                me:Speak(hero, "TEXT_QST_001_BRIAR_MAP", GROUP_SELECT_NONE, false, true, false)
                while me:IsPerformingScriptTask() do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then
                        me:ReleaseControl()
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        return
                    end
                end
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            me:ReleaseControl()
        end

        hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsOver(hero, me, 8.0) then
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end
            me:MoveToPosition(hero:GetPos(), 2.0, ENTITY_MOVE_RUN)

            while true do
                hero = quest:GetHero()
                if not hero or hero:IsNull() or not quest:IsDistanceBetweenThingsOver(hero, me, 4.0) then
                    break
                end
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    me:ReleaseControl()
                    return
                end
                if S.JackLeaves then
                    me:ReleaseControl()
                    return
                end
                if not me:IsPerformingScriptTask() then
                    me:MoveToPosition(hero:GetPos(), 2.0, ENTITY_MOVE_RUN)
                end
            end

            me:ReleaseControl()
        end

        if EndGameFocalSitesState.HitByHero(me) then
            hero = quest:GetHero()
            if hero and not hero:IsNull() then
                quest:EntitySetThingAsAllyOfThing(me, hero)
                quest:EntitySetThingAsAllyOfThing(hero, me)
            end
        end
    end
end
