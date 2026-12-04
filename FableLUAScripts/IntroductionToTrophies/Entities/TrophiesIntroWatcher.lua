-- TrophiesIntroWatcher.lua
-- Entity script for TrophiesIntroWatcher in V_IntroductionToTrophies
-- Port of NScript::CV_IntroductionToTrophiesScript::CTrophiesIntroWatcher

local SCRIPT_AI_PRIORITY_MEDIUM  = 2 -- SCRIPT_AI_PRIORITY_NORMAL
local SCRIPT_AI_PRIORITY_HIGHEST = 5

local GROUP_SELECT_RANDOM = 1

local TROPHIES_CROWD_WANDER_DIST_MAX = 8.0

local function distanceBetween(a, b)
    if not a or not b then return math.huge end
    local p1 = a:GetPos()
    local p2 = b:GetPos()
    if not p1 or not p2 or not p1.x or not p2.x then return math.huge end
    local dx = p1.x - p2.x
    local dy = p1.y - p2.y
    local dz = p1.z - p2.z
    return math.sqrt(dx * dx + dy * dy + dz * dz)
end

function Init(quest, me)
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    local timer = quest:RegisterTimer()
    quest:SetTimer(timer, 0)
    local timerStarted = false

    local function cleanup()
        quest:DeregisterTimer(timer)
    end

    local briarRose = quest:GetThingWithScriptName("BriarRose")

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_MEDIUM) do
        if not quest:NewScriptFrame() or not me:IsAlive() then
            cleanup()
            return
        end
    end

    while briarRose and not briarRose:IsNull() and quest:IsAlive(briarRose)
        and distanceBetween(me, briarRose) < TROPHIES_CROWD_WANDER_DIST_MAX do
        if not quest:NewScriptFrame() or not me:IsAlive() then
            cleanup()
            return
        end

        if quest:GetStateBool("CutsceneStarted") then
            me:ReleaseControl()
            while quest:GetStateBool("CutsceneStarted") do
                if not quest:NewScriptFrame() or not me:IsAlive() then
                    cleanup()
                    return
                end
            end
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_MEDIUM) do
                if not quest:NewScriptFrame() or not me:IsAlive() then
                    cleanup()
                    return
                end
            end
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") and not quest:GetStateBool("AttackedByHero") then
            me:ReleaseControl()
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame() or not me:IsAlive() then
                    cleanup()
                    return
                end
            end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if (quest:GetHealth(me) or 0.0) > 0.0 then
                local hero = quest:GetHero()
                if hero and not hero:IsNull() then
                    me:Speak(hero, "TEXT_QST_038_CROWD", GROUP_SELECT_RANDOM, false, true, false)
                    while me:IsPerformingScriptTask() do
                        if not quest:NewScriptFrame() or not me:IsAlive() then
                            quest:PauseAllNonScriptedEntities(false)
                            quest:EndMovieSequence()
                            cleanup()
                            return
                        end
                    end
                end
            end

            me:ReleaseControl()
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_MEDIUM) do
                if not quest:NewScriptFrame() or not me:IsAlive() then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    cleanup()
                    return
                end
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        elseif quest:GetStateBool("InsideTavern") then
            local pos = me:GetPos()
            local onScreen = pos and pos.x and quest:IsCameraPosOnScreen(pos)

            if onScreen then
                if timerStarted then
                    timerStarted = false
                    quest:SetTimer(timer, 0)
                end
            else
                if not timerStarted then
                    timerStarted = true
                    quest:SetTimer(timer, 3)
                end

                if timerStarted and (quest:GetTimer(timer) or 0) <= 0 then
                    for _ = 1, 2 do
                        if not quest:NewScriptFrame() or not me:IsAlive() then
                            cleanup()
                            return
                        end
                    end
                    quest:EntitySetFacingAngleTowardsThing(me, briarRose, false)
                    for _ = 1, 2 do
                        if not quest:NewScriptFrame() or not me:IsAlive() then
                            cleanup()
                            return
                        end
                    end
                    timerStarted = false
                    quest:SetTimer(timer, 3)
                end
            end
        end
    end

    cleanup()
end
