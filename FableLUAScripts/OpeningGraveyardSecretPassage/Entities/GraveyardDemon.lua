-- GraveyardDemon.lua
-- Entity script for GraveyardDemon in Q_OpeningGraveyardSecretPassage
-- Ported from NScript::CQ_OpeningGraveyardSecretPassageScript::CGraveyardDemon

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local GROUP_SELECT_NONE          = 0

local TimesSpoken = 0

function Init(quest, me)
    TimesSpoken = 0
end

local LINES = {
    [0] = "TEXT_QST_049_DEMON_DOOR_KEEPER_FIRST",
    [1] = "TEXT_QST_049_DEMON_DOOR_KEEPER_SECOND",
    [2] = "TEXT_QST_049_DEMON_DOOR_KEEPER_THIRD",
}

function Main(quest, me)
    local S = OpeningGraveyardSecretPassageState
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while not S.DoorChange do
        if me:IsTalkedToByHero() then
            local hero = quest:GetHero()
            quest:StartMovieSequence("")
            quest:PauseAllNonScriptedEntities(true)
            local idx = TimesSpoken
            TimesSpoken = TimesSpoken + 1
            local line = LINES[math.min(idx, 2)]
            if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
                me:Speak(hero, line, GROUP_SELECT_NONE, false, true, false)
                while me:IsPerformingScriptTask() do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then break end
                end
            end
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    me:ReleaseControl()
end
