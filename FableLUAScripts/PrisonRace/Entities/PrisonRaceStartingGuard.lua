-- PrisonRaceStartingGuard.lua
-- Entity script for PrisonRaceStartingGuard in Q_PrisonRace
-- Ported from NScript::CQ_PrisonRaceScript::CPrisonRaceStartingGuard

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_RUN            = 1
local MUSIC_SET_ARENA_FIGHT      = 34

function Main(quest, me)
    local S = PrisonRaceState
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:EntityForceToLookAtNothing(me)
    quest:EntitySheatheWeapons(me, false)

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end
    end

    local introCS = ((quest:GetMasterGameState("PrisonRaceNumber") or 0) >= 1)
        and "CS_PRISON_RACE_INTRO_SHORT"
        or "CS_PRISON_RACE_INTRO"

    quest:StartMovieSequence("")
    quest:PauseAllNonScriptedEntities(true)
    quest:FixMovieSequenceCamera(true)
    quest:PlayCutscene(introCS, { HERO = hero, GUARD = me }, nil, nil, true)
    quest:FixMovieSequenceCamera(false)
    quest:PauseAllNonScriptedEntities(true)
    quest:PlayCutscene("CS_PRISON_RACE_INTRO_END", { HERO = hero, GUARD = me }, nil, nil, false)
    S.RaceStarted = true
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()

    if hero and not hero:IsNull() then hero:ReleaseControl() end
    quest:OverrideMusic(MUSIC_SET_ARENA_FIGHT, false, false)

    while true do
        hero = quest:GetHero()
        if hero and not hero:IsNull() and S.HitByHero(me) then
            me:ReleaseControl()
            quest:GiveThingBestEnemyTarget(me, hero)
            local atkTimer = quest:RegisterTimer()
            quest:SetTimer(atkTimer, 20)
            while quest:GetTimer(atkTimer) > 0 do
                if S.HitByHero(me) then
                    quest:SetTimer(atkTimer, 20)
                end
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    quest:DeregisterTimer(atkTimer)
                    return
                end
            end
            quest:ClearThingBestEnemyTarget(me)
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    quest:DeregisterTimer(atkTimer)
                    return
                end
            end
            local homePos = me:GetHomePos()
            while quest:GetDistanceBetweenThingAndPos(me, homePos) > 2.0 do
                me:MoveToPosition(homePos, 0.0, ENTITY_MOVE_RUN)
                while me:IsPerformingScriptTask() do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then
                        quest:DeregisterTimer(atkTimer)
                        me:ReleaseControl()
                        return
                    end
                end
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    quest:DeregisterTimer(atkTimer)
                    me:ReleaseControl()
                    return
                end
            end
            quest:DeregisterTimer(atkTimer)
        end

        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end
end
