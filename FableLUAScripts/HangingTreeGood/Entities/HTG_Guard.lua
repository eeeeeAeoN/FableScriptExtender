-- HTG_Guard.lua
-- Entity script for HTG_Guard in Q_HangingTreeGood
-- Ported from NScript::CQ_HangingTreeGoodScript::CHTG_Guard

local SCRIPT_AI_PRIORITY_HIGH = 3
local GROUP_SELECT_NONE       = 0
local ENTITY_MOVE_WALK        = 0
local ENTITY_MOVE_RUN         = 1

local terminatedDone = false

function Init(quest, me)
    terminatedDone = false
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetThingAsAllyOfThing(me, hero)
    end
    quest:EntitySetWillBeUsingNarrator(me, "GUARD")
    quest:MiniMapAddMarker(me, "HUD_ORB_GREEN_SMALL")
end

function OnInterrupted(quest, me)
    HangingTreeGoodState.LeaderSpokenTo = true
end

function OnTerminated(quest, me)
    local S = HangingTreeGoodState
    if terminatedDone or S.MissionSucceeded or S.MissionFailed then return end
    terminatedDone = true

    if me:MsgIsKilledBy("") then
        S.CurrentGuards = S.CurrentGuards - 1
        quest:SetMasterGameState("HangingTreeGuardKilled", true)
    else
        S.HTG_State = 1
    end
end

local function SpeakWait(quest, me, hero, key)
    quest:StartMovieSequence("")
    quest:PauseAllNonScriptedEntities(true)
    me:Speak(hero, key, GROUP_SELECT_NONE, false, true, false)
    while me:IsPerformingScriptTask() do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then break end
    end
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
end

local function ConvLine(quest, speaker, target, key)
    if not speaker or speaker:IsNull() or not speaker:IsAlive() then return end
    if not target or target:IsNull() then return end
    local cid = quest:AddNewConversation(speaker, false, false)
    quest:AddPersonToConversation(cid, target)
    quest:AddLineToConversation(cid, key, speaker, target, false)
end

function Main(quest, me)
    local S = HangingTreeGoodState
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGH) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while not S.PartySuccessfullySetUp do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    while S.HTG_State ~= 7 do
        me:ClearCommands()
        local hero     = quest:GetHero()
        local isLeader = S.Leader and not S.Leader:IsNull() and S.Leader:IsAlive() and S.Leader:IsEqualTo(me)

        if isLeader then
            if S.HTG_State == 1 then
                if me:IsTalkedToByHero() and hero and not hero:IsNull() then
                    SpeakWait(quest, me, hero, "TEXT_QST_030_GUARD_INTRODUCTION")
                    S.LeaderSpokenTo = true
                end
            elseif S.HTG_State == 2 then
                S.BanditYelledOut = false
                if S.LeaderSpokenTo then
                    local wp = S.ActiveWayPoint
                    if wp and not wp:IsNull() and wp:IsAlive() then
                        me:MoveToPosition(wp:GetPos(), 0.0, ENTITY_MOVE_WALK, false, true)
                        while S.HTG_State == 2 and quest:IsDistanceBetweenThingsOver(me, wp, 5.0) do
                            hero = quest:GetHero()
                            if hero and not hero:IsNull() and S.HitByHero(me) then
                                ConvLine(quest, me, hero, "TEXT_QST_030_GUARD_HIT_BY_HERO")
                            end
                            if not me:IsPerformingScriptTask() then
                                me:MoveToPosition(wp:GetPos(), 0.0, ENTITY_MOVE_WALK, false, true)
                            end
                            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                                me:ReleaseControl()
                                return
                            end
                        end
                        if S.HTG_State == 2 then
                            S.AtWayPoint = true
                        end
                    elseif S.CurrentWayPoint <= 14 then
                        S.HTG_State = 3
                        local exitPt = quest:GetThingWithScriptName("HTG_ExitPoint")
                        if hero and not hero:IsNull() then
                            ConvLine(quest, me, hero, "TEXT_QST_030_GUARD_WAITING")
                        end
                        while not S.ExitCutsceneStart do
                            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                                me:ReleaseControl()
                                return
                            end
                        end
                        if exitPt and not exitPt:IsNull() and exitPt:IsAlive() then
                            me:MoveToPosition(exitPt:GetPos(), 2.0, ENTITY_MOVE_WALK, true, false)
                        end
                        me:ReleaseControl()
                        while me:IsAlive() and quest:NewScriptFrame(me) do end
                        return
                    end
                end
            elseif S.HTG_State == 5 then
                me:ReleaseControl()
                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGH) do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
                end
                me:ClearCommands()

                if not S.BanditYelledOut and hero and not hero:IsNull() then
                    ConvLine(quest, me, hero, "TEXT_QST_030_GUARD_ATTACKED")
                    S.BanditYelledOut = true
                end

                local prisoner = quest:GetThingWithScriptName("HTG_Prisoner")
                if prisoner and not prisoner:IsNull() and prisoner:IsAlive() then
                    me:MoveToPosition(prisoner:GetPos(), 0.0, ENTITY_MOVE_RUN, false, true)
                    while quest:IsDistanceBetweenThingsOver(me, prisoner, 2.0) and S.HTG_State == 5 do
                        if not me:IsPerformingScriptTask() then
                            me:MoveToPosition(prisoner:GetPos(), 0.0, ENTITY_MOVE_RUN, false, true)
                        end
                        if not me:IsAlive() or not quest:NewScriptFrame(me) then
                            me:ReleaseControl()
                            return
                        end
                    end
                end

                while S.HTG_State ~= 2 and S.HTG_State ~= 7 do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then
                        me:ReleaseControl()
                        return
                    end
                end

                hero = quest:GetHero()
                if hero and not hero:IsNull() then
                    ConvLine(quest, me, hero, "TEXT_QST_030_GUARD_LETS_MOVE")
                end
                me:ReleaseControl()
                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGH) do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
                end
            end
        else
            -- Follower guard branch
            if S.HTG_State == 1 then
                if me:IsTalkedToByHero() and hero and not hero:IsNull() then
                    SpeakWait(quest, me, hero, "TEXT_QST_030_GUARD_SUPPORT")
                end
            elseif S.HTG_State == 2 then
                local prisoner = quest:GetThingWithScriptName("HTG_Prisoner")
                if prisoner and not prisoner:IsNull() and prisoner:IsAlive() then
                    me:FollowThing(prisoner, 1.0, true)
                end

                while S.HTG_State == 2
                      and S.Leader and not S.Leader:IsNull() and not S.Leader:IsEqualTo(me) and not S.Leader:IsDead() do
                    hero = quest:GetHero()
                    if hero and not hero:IsNull() and S.HitByHero(me) then
                        ConvLine(quest, me, hero, "TEXT_QST_030_GUARD_HIT_BY_HERO")
                    end
                    if not me:IsPerformingScriptTask() and prisoner and not prisoner:IsNull() and prisoner:IsAlive() then
                        me:FollowThing(prisoner, 1.0, true)
                    end
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then
                        me:ReleaseControl()
                        return
                    end
                end

                me:ClearCommands()
                if not S.Leader or S.Leader:IsNull() or S.Leader:IsDead() then
                    S.ReassignLeaderNow = true
                elseif S.HTG_State ~= 7 and S.HTG_State ~= 3 and S.HTG_State ~= 4 then
                    S.HTG_State = 5
                end
            elseif S.HTG_State == 5 then
                me:ReleaseControl()
                local target = quest:GetNearestWithScriptName(me, "HTG_FreedomFighter")
                if target and not target:IsNull() and target:IsAlive() then
                    quest:GiveThingBestEnemyTarget(me, target)
                end
                while S.HTG_State == 5 do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
                end
                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGH) do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
                end
            elseif S.HTG_State == 3 then
                while S.HTG_State == 3 do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then
                        me:ReleaseControl()
                        return
                    end
                end
            end
        end

        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    -- State 7 (ExecutionTree): move to audience watch point and idle
    local watchPt = quest:GetThingWithScriptName("HTG_AudienceWatchPoint")
    if watchPt and not watchPt:IsNull() and watchPt:IsAlive() then
        me:MoveToPosition(watchPt:GetPos(), 2.0, ENTITY_MOVE_WALK, false, true)
        while quest:IsDistanceBetweenThingsOver(me, watchPt, 2.1) do
            if not me:IsPerformingScriptTask() then
                me:MoveToPosition(watchPt:GetPos(), 2.0, ENTITY_MOVE_WALK, false, true)
            end
            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end
    end

    me:ReleaseControl()
    while me:IsAlive() and quest:NewScriptFrame(me) do end
end
