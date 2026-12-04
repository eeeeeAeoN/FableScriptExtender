-- PrisonRaceWarden.lua
-- Entity script for PrisonRaceWarden in Q_PrisonRace
-- Ported from NScript::CQ_PrisonRaceScript::CPrisonRaceWarden

local SCRIPT_AI_PRIORITY_HIGHEST = 5

function Init(quest, me)
    quest:MiniMapAddMarker(me, "HUD_ORB_GREEN_SMALL")
end

function Main(quest, me)
    local S = PrisonRaceState
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
    if not quest:NewScriptFrame(me) then
        me:ReleaseControl()
        return
    end

    quest:EntitySheatheWeapons(me, false)
    local guardPos = quest:GetNearestWithScriptName(me, "GuardPosition")
    if guardPos and not guardPos:IsNull() and guardPos:IsAlive() then
        quest:EntityTeleportToThing(me, guardPos)
        quest:EntitySetFacingAngle(me, guardPos:GetAngleXY(), true)
    end
    quest:EntityForceToLookAtNothing(me)

    while true do
        local hero = quest:GetHero()
        if not S.RaceEnded and hero and not hero:IsNull()
           and quest:IsDistanceBetweenThingsUnder(me, hero, 5.0) then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    local firstTime = not quest:GetMasterGameState("WasPrisonRaceEverWonByHero")
    S.HeroWonRace = true
    quest:StopOverrideMusic(false)

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end
    end

    local endCS = firstTime and "CS_PRISON_RACE_END" or "CS_PRISON_RACE_END_REPEAT"
    quest:StartMovieSequence("")
    quest:PauseAllNonScriptedEntities(true)
    quest:FixMovieSequenceCamera(true)
    quest:PlayCutscene(endCS, { HERO = hero, GUARD = me }, nil, nil, true)
    quest:FixMovieSequenceCamera(false)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()

    if hero and not hero:IsNull() then hero:ReleaseControl() end
    S.RaceEnded = true

    while me:IsAlive() and quest:NewScriptFrame(me) do end
    me:ReleaseControl()
end
