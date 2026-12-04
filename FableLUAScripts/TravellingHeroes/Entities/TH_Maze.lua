-- TH_Maze.lua
-- Entity script for TH_Maze in V_TravellingHeroes
-- Port of NScript::CV_TravellingHeroesScript::CTH_Maze

local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14
local GROUP_SELECT_NONE            = 0

local function isHitAggressivelyByHero(me)
    if me:MsgIsHitBy("SCRIPT_NAME_HERO") then
        return true
    end
    if me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
        and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO") then
        return true
    end
    return false
end

function Init(quest, me)
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    quest:SetThingPersistent(me, true)
    if quest:GetStateBool("MazeCutsceneDone") then
        quest:RemoveThing(me, false, true)
        return
    end

    while not quest:GetStateBool("MazeCutsceneDone") do
        if not quest:NewScriptFrame() then
            return
        end
    end

    local mazes = quest:GetAllThingsWithDefName("CREATURE_RIVAL_HERO_MAZE") or {}
    if #mazes > 1 then
        if mazes[1] and mazes[1]:IsEqualTo(me) then
            quest:EntityTeleportToThing(mazes[2], me, false)
        else
            quest:EntityTeleportToThing(mazes[1], me, false)
        end
        quest:RemoveThing(me, false, true)
        return
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            return
        end
    end

    while true do
        local hero = quest:GetHero()
        if not hero or hero:IsNull() or not quest:IsDistanceBetweenThingsUnder(me, hero, 20.0) then
            break
        end

        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            me:ReleaseControl()
            return
        end

        hero = quest:GetHero()
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            me:ClearCommands()
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            if (quest:GetHealth(me) or 0) > 0.0 and hero and not hero:IsNull() then
                me:Speak(hero, "TEXT_QST_B14_MAZE_AFTERSCENE_TALK", GROUP_SELECT_NONE, false, true, false)
            end
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        elseif isHitAggressivelyByHero(me) then
            me:ClearCommands()
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            if (quest:GetHealth(me) or 0) > 0.0 and hero and not hero:IsNull() then
                me:Speak(hero, "TEXT_QST_B14_MAZE_AFTERSCENE_HIT", GROUP_SELECT_NONE, false, true, false)
            end
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end
    end

    me:ReleaseControl()
    quest:RemoveThing(me, false, true)
end
