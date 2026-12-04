-- RansomHelper.lua
-- Entity script for RansomHelper (bandit outside Witchwood Cavern) in Q_RansomVictim
-- Ported from NScript::CQ_RansomVictimScript::CRansomHelper

local SCRIPT_AI_PRIORITY_HIGHEST    = 5
local GROUP_SELECT_RANDOM_NO_REPEAT = 2
local ENTITY_MOVE_RUN               = 1

local deathHandled = false

function Init(quest, me)
    deathHandled = false
end

function OnTerminated(quest, me)
    if deathHandled then return end
    local S = RansomVictimState
    if me and not me:IsNull() and (me:MsgIsKilledBy("") or me:IsDead()) then
        deathHandled = true
        S.KidnappersKilled = S.KidnappersKilled + 1
    else
        S.RansomHelperSpoken = false
    end
end

local function GoHostile(quest, me)
    me:SetIsPushableByHero(true)
    quest:EntitySetInFaction(me, "FACTION_BANDITS")
    me:ReleaseControl()
    while quest:NewScriptFrame(me) do
        if me:IsDead() or not me:IsAlive() then
            OnTerminated(quest, me)
            return
        end
    end
    OnTerminated(quest, me)
end

function Main(quest, me)
    local S = RansomVictimState
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
    quest:EntitySetInFaction(me, "FACTION_HERO")

    -- Phase 1: Wait until Hero gets close or RansomHelpersAttacked / RansomHelperStarted
    while not S.RansomHelperStarted do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 10.0) then
            break
        end
        if S.HitByHero(me) or S.RansomHelpersAttacked then
            S.RansomHelpersAttacked = true
            GoHostile(quest, me)
            return
        end
        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    me:ReleaseControl()

    -- Phase 2: First helper to reach here plays the exterior cutscene
    if not S.RansomHelperStarted then
        S.RansomHelperStarted = true
        if not quest:NewScriptFrame(me) then return end

        local guard = quest:GetThingWithScriptName("VictimsFatherGuard")
        quest:StartMovieSequence("")
        quest:PauseAllNonScriptedEntities(true)
        if guard and not guard:IsNull() and guard:IsAlive() then
            S.PlayCutscene(quest, "CS_RANSOM_CAVE_EXTERIOR_1", "NULL")
            S.ToldGuardToWaitOutside = true
        else
            S.PlayCutscene(quest, "CS_RANSOM_CAVE_EXTERIOR_2", "NULL")
        end
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()

        local door = quest:GetThingWithScriptName("DemonDoorDoor")
        if door and not door:IsNull() and door:IsAlive() then
            quest:OpenDoor(door)
            quest:SetThingPersistent(door, true)
        end
        S.RansomHelperSpoken = true
    end

    -- Phase 3: Post-cutscene guarding
    while not S.RansomHelperSpoken do
        if not quest:NewScriptFrame(me) then return end
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local returnTimer = quest:RegisterTimer()
    quest:SetTimer(returnTimer, 0)
    local beenHit = false

    while not S.RansommerDied do
        if S.HitByHero(me) or S.RansomHelpersAttacked then
            S.RansomHelpersAttacked = true
            quest:DeregisterTimer(returnTimer)
            GoHostile(quest, me)
            return
        end

        if me:MsgIsHitBy("") then
            me:ReleaseControl()
            quest:SetTimer(returnTimer, 8)
            beenHit = true
        end

        if beenHit and quest:GetTimer(returnTimer) == 0 then
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    quest:DeregisterTimer(returnTimer)
                    return
                end
            end
            local homePos = me:GetHomePos()
            me:MoveToPosition(homePos, 1.0, ENTITY_MOVE_RUN, false, true)
            if quest:GetDistanceBetweenThingAndPos(me, homePos) < 2.0 then
                beenHit = false
            end
        end

        if me:IsTalkedToByHero() and not beenHit then
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    quest:DeregisterTimer(returnTimer)
                    return
                end
            end
            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                local suffix = S.RescuedVictim and "_RESCUED_VICTIM_10" or "_YET_TO_PAY_10"
                quest:StartMovieSequence("")
                quest:PauseAllNonScriptedEntities(true)
                me:Speak(hero, "TEXT_QST_B06_" .. me:GetDataString() .. suffix, GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false)
                while me:IsPerformingScriptTask() do
                    if not quest:NewScriptFrame(me) then break end
                end
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            end
        end

        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(returnTimer)
            me:ReleaseControl()
            return
        end
    end

    quest:DeregisterTimer(returnTimer)
    GoHostile(quest, me)
end
