-- DisplacedTrader.lua
-- Entity script for DisplacedTrader in Q_BreakSiege
-- Ported from NScript::CQ_BreakSiegeScript::CDisplacedTrader

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local GROUP_SELECT_NONE          = 0
local ENTITY_MOVE_WALK           = 0
local ENTITY_MOVE_RUN            = 1

local TimesSpokenTo = 0

function OnPersist(quest, me, context)
    TimesSpokenTo = quest:PersistTransferInt(context, "TimesSpokenTo", TimesSpokenTo)
end

function Init(quest, me)
    TimesSpokenTo = 0
end

local TALK_LINES = {
    [0] = "TEXT_QST_018_TRADER_INTRO",
    [1] = "TEXT_QST_018_TRADER_INTRO_REP",
    [2] = "TEXT_QST_018_TRADER_ON_TALK_AGAIN",
}

function Main(quest, me)
    local S = BreakSiegeState
    if not me:IsAlive() then return end

    local mutterTimer = quest:RegisterTimer()
    quest:SetTimer(mutterTimer, 0)

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(mutterTimer)
            return
        end
    end

    local pacing1      = quest:GetThingWithScriptName("BS_ImpatientMarker1")
    local pacing2      = quest:GetThingWithScriptName("BS_ImpatientMarker2")
    local pacingMarker = pacing2
    local convID       = 0

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if me:IsTalkedToByHero() then
                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then
                        quest:DeregisterTimer(mutterTimer)
                        return
                    end
                end
                local line = TALK_LINES[math.min(TimesSpokenTo, 2)]
                TimesSpokenTo = TimesSpokenTo + 1
                quest:StartMovieSequence("")
                quest:PauseAllNonScriptedEntities(true)
                if quest:GetHealth(me) > 0.0 then
                    me:Speak(hero, line, GROUP_SELECT_NONE, false, true, false)
                    while me:IsPerformingScriptTask() do
                        if not me:IsAlive() or not quest:NewScriptFrame(me) then break end
                    end
                end
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            elseif S.HitByHero(me) then
                quest:EntitySetAsScared(me, true)
                local runMarker = quest:GetThingWithScriptName("BS_RunOffMarker")
                if runMarker and not runMarker:IsNull() and runMarker:IsAlive() then
                    local runPos = runMarker:GetPos()
                    while quest:GetDistanceBetweenThingAndPos(me, runPos) > 2.0 do
                        me:MoveToPosition(runPos, 0.0, ENTITY_MOVE_RUN)
                        while me:IsPerformingScriptTask() do
                            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                                quest:DeregisterTimer(mutterTimer)
                                me:ReleaseControl()
                                return
                            end
                        end
                        if not me:IsAlive() or not quest:NewScriptFrame(me) then
                            quest:DeregisterTimer(mutterTimer)
                            me:ReleaseControl()
                            return
                        end
                    end
                end
                me:FadeOutAndKillEntity(true, 1.0, true)
                quest:DeregisterTimer(mutterTimer)
                me:ReleaseControl()
                return
            elseif not me:IsPerformingScriptTask() then
                if quest:GetTimer(mutterTimer) == 0 and (convID == 0 or not quest:IsConversationActive(convID)) then
                    convID = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(convID, hero)
                    quest:AddLineToConversation(convID, "TEXT_QST_018_TRADER_MUTTERS", me, hero, false)
                    quest:SetTimer(mutterTimer, 30)
                end
                if pacingMarker and not pacingMarker:IsNull() and pacingMarker:IsAlive() then
                    me:MoveToThing(pacingMarker, 1.0, ENTITY_MOVE_WALK)
                end
                pacingMarker = (pacingMarker == pacing1) and pacing2 or pacing1
            end
        end

        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(mutterTimer)
            me:ReleaseControl()
            return
        end
    end
end
