-- EndGameScarletRobe.lua
-- Entity script for EndGameScarletRobe in Q_EndGameFocalSites
-- Ported from NScript::CQ_EndGameFocalSitesScript::CEndGameScarletRobe

local SCRIPT_AI_PRIORITY_HIGHEST = 5

function Main(quest, me)
    local S = EndGameFocalSitesState
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while not S.JackLeaves do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    me:ReleaseControl()
    quest:NewScriptFrame(me)
end
