-- M_RestartMarker entity script (ported from NScript::CQ_OakValeBanditRaidScript::CM_RestartMarker)

local SCRIPT_AI_PRIORITY_HIGHEST = 5

function Main(quest, me)
    local S = OakValeBanditRaidState

    while true do
        while not S.OpenGates do
            if not quest:NewScriptFrame() then return end
        end

        S.GateClosed = false

        local hero    = quest:GetHero()
        local hasHero = false
        if hero and not hero:IsNull() then
            while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame() then return end
            end
            hasHero = true
        end

        local actors = {}
        if hero and not hero:IsNull() then actors.HERO = hero end

        quest:StartMovieSequence()
        quest:PauseAllNonScriptedEntities(true)

        quest:FadeScreenOut(1.0, 1.0)
        quest:Pause(1.0)
        quest:FadeScreenIn()

        local respawned = S.PopulateLevel(quest)
        if respawned then
            quest:PlayCutscene("CS_BANDITRAID_GATEOPEN", actors, {}, {}, false)
        else
            quest:PlayCutscene("CS_BANDITRAID_GATEOPEN_NONE", actors, {}, {}, false)
        end

        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
        if hasHero and hero and not hero:IsNull() then
            hero:ReleaseControl()
        end

        S.OpenGates     = false
        S.StopWhistling = false

        if not quest:NewScriptFrame() then return end
    end
end
