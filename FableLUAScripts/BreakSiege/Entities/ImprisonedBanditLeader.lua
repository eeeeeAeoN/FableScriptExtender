-- ImprisonedBanditLeader.lua
-- Entity script for ImprisonedBanditLeader in Q_BreakSiege
-- Ported from NScript::CQ_BreakSiegeScript::CImprisonedBanditLeader

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_WALK           = 0
local ENTITY_MOVE_RUN            = 1

local terminatedDone = false

function Init(quest, me)
    terminatedDone = false
    me:SetIsPushableByHero(false)
    quest:MiniMapAddMarker(me, "HUD_ORB_GREEN_SMALL")
    quest:EntitySetAsHavingBoundHands(me, true)
end

function OnTerminated(quest, me)
    if terminatedDone then return end
    terminatedDone = true

    local S = BreakSiegeState
    if me:MsgIsKilledBy("") then
        S.ReasonForFailure = 1
        if not S.MissionSucceeded then
            S.MissionFailed = true
        end
    end
end

function Main(quest, me)
    local S = BreakSiegeState
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:EntitySetAsOpinionSourceByString(me, "OPINION_SOURCE_INANIMATE_EVIL_HIGH")

    local restlessMarkers = quest:GetAllThingsWithScriptName("RestlessMarker") or {}
    local destMarker = (#restlessMarkers > 0) and restlessMarkers[math.random(1, #restlessMarkers)] or nil
    local restlessTimer = quest:RegisterTimer()
    quest:SetTimer(restlessTimer, 5)

    local function SayExchange(hero, guardLine, prisonerLine)
        quest:EntitySetFacingAngleTowardsThing(me, hero, false)
        local guard = quest:GetNearestWithScriptName(me, "GuardHoldingBandit")
        local cid   = quest:AddNewConversation(me, false, false)
        quest:AddPersonToConversation(cid, hero)
        if guard and not guard:IsNull() and guard:IsAlive() then
            quest:AddPersonToConversation(cid, guard)
        end
        quest:AddLineToConversation(cid, prisonerLine, me, hero, false)
        if guard and not guard:IsNull() and guard:IsAlive() then
            quest:AddLineToConversation(cid, guardLine, guard, hero, false)
        end
        while quest:IsConversationActive(cid) do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then return false end
        end
        return true
    end

    while not S.BanditLeaderFree and not S.EndCutsceneDone do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if me:IsTalkedToByHero() then
                if not SayExchange(hero, "TEXT_QST_018_GUARD_STOP_THAT", "TEXT_QST_018_PRISONER_CURSES_AT_YOU") then
                    quest:DeregisterTimer(restlessTimer)
                    me:ReleaseControl()
                    return
                end
            elseif S.HitByHero(me) then
                if not SayExchange(hero, "TEXT_QST_018_GUARD_STOP_THAT", "TEXT_QST_018_PRISONER_CURSES_AT_YOU_ON_HIT") then
                    quest:DeregisterTimer(restlessTimer)
                    me:ReleaseControl()
                    return
                end
            elseif not me:IsPerformingScriptTask() and quest:GetTimer(restlessTimer) == 0 then
                if destMarker and not destMarker:IsNull() and destMarker:IsAlive() then
                    me:MoveToThing(destMarker, 1.0, ENTITY_MOVE_WALK)
                end
                if #restlessMarkers > 0 then
                    destMarker = restlessMarkers[math.random(1, #restlessMarkers)]
                end
                quest:SetTimer(restlessTimer, 10)
            end
        end

        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(restlessTimer)
            me:ReleaseControl()
            return
        end
    end

    quest:MiniMapRemoveMarker(me)

    if not S.EndCutsceneDone then
        quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_OPTIONAL")
        while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                quest:DeregisterTimer(restlessTimer)
                return
            end
        end
        quest:EntitySetInFaction(me, "FACTION_MONSTERS")

        local outsideCamp = quest:GetThingWithScriptName("MB_OutsideBanditCamp")
        local hornMarker  = quest:GetThingWithScriptName("HornBlowMarker")
        local hero        = quest:GetHero()
        if hornMarker and not hornMarker:IsNull() and hornMarker:IsAlive()
           and hero and not hero:IsNull()
           and quest:IsDistanceBetweenThingsOver(hornMarker, hero, 10.0)
           and not quest:IsCameraPosOnScreen(hornMarker:GetPos()) then
            quest:PlayCriteriaSoundOnThing(me, "KNG_HORN")
        end

        while outsideCamp and not outsideCamp:IsNull() and outsideCamp:IsAlive()
              and quest:IsDistanceBetweenThingsOver(me, outsideCamp, 2.0) do
            if S.EndCutsceneStarts then
                me:ClearCommands()
                quest:EntitySetInFaction(me, "FACTION_NEUTRALS")
                while not S.EndCutsceneDone do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then
                        quest:DeregisterTimer(restlessTimer)
                        me:ReleaseControl()
                        return
                    end
                end
                quest:EntityTeleportToPosition(me, me:GetHomePos(), 0.0, false, false)
                break
            end
            if not me:IsPerformingScriptTask() then
                me:MoveToThing(outsideCamp, 0.0, ENTITY_MOVE_RUN)
            end
            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                quest:DeregisterTimer(restlessTimer)
                me:ReleaseControl()
                return
            end
        end
    end

    if S.EndCutsceneStarts then
        quest:MiniMapRemoveMarker(me)
        quest:RemoveThing(me, false, true)
    else
        S.ReasonForFailure = 3
        if not S.MissionSucceeded then
            S.MissionFailed = true
        end
    end

    quest:DeregisterTimer(restlessTimer)
    me:ReleaseControl()
end
