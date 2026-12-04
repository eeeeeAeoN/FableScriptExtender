-- HTG_Prisoner.lua
-- Entity script for HTG_Prisoner in Q_HangingTreeGood
-- Ported from NScript::CQ_HangingTreeGoodScript::CHTG_Prisoner

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_WALK           = 0

local GuardsCalledAfterMe = false

function Init(quest, me)
    GuardsCalledAfterMe = false
    quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_CORE")
end

function OnTerminated(quest, me)
    local S = HangingTreeGoodState
    if S.MissionSucceeded or S.MissionFailed then return end
    if me:MsgIsKilledByHero() then
        S.HeroKilledPrisoner = true
        S.MissionSucceeded   = true
    elseif me:MsgIsKilledBy("HTG_Executioner") then
        S.MissionSucceeded   = true
    elseif me:MsgIsKilledBy("") then
        S.MissionFailed      = true
    end
end

local function SpeakLine(quest, speaker, target, key)
    if not speaker or speaker:IsNull() or not speaker:IsAlive() then return end
    if not target or target:IsNull() then return end
    local cid = quest:AddNewConversation(speaker, false, false)
    quest:AddPersonToConversation(cid, target)
    quest:AddLineToConversation(cid, key, speaker, target, false)
end

function Main(quest, me)
    local S = HangingTreeGoodState
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
    S.seh_Prisoner = me

    quest:EntitySetAsHavingBoundHands(me, true)
    quest:SetIsThingForcePushable(me, false)

    while not S.PartySuccessfullySetUp do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    local returningToParty = false

    while S.HTG_State ~= 7 do
        if S.HTG_State == 2 then
            local leader = S.Leader
            if leader and not leader:IsNull() and leader:IsAlive() then
                me:FollowThing(leader, 1.0, true)
            end
            while S.HTG_State == 2 do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    me:ReleaseControl()
                    return
                end
            end
        elseif S.HTG_State == 5 then
            local escapeDest = quest:GetNearestWithDefName(me, "REGION_EXIT_POINT")
            GuardsCalledAfterMe = false
            returningToParty    = false
            me:ClearCommands()

            if escapeDest and not escapeDest:IsNull() and escapeDest:IsAlive()
               and escapeDest:GetName() ~= "NoQuestRoute" then
                while S.HTG_State == 5 do
                    local hero   = quest:GetHero()
                    local leader = S.Leader
                    if not GuardsCalledAfterMe and not returningToParty
                       and leader and not leader:IsNull() and leader:IsAlive()
                       and quest:IsDistanceBetweenThingsOver(me, leader, 12.0) then
                        SpeakLine(quest, leader, hero, "TEXT_QST_030_GUARD_PRISONER_ESCAPING")
                        GuardsCalledAfterMe = true
                    elseif not me:IsPerformingScriptTask() then
                        me:MoveToPosition(escapeDest:GetPos(), 0.0, ENTITY_MOVE_WALK, false, true)
                        S.PrisonerEscaping = true
                        returningToParty   = false
                    elseif quest:IsDistanceBetweenThingsUnder(me, escapeDest, 1.5) then
                        me:FadeOutAndKillEntity(true, 0.5, true)
                        S.BanditsFlee = true
                        quest:Pause(10.0)
                        S.ReasonForFailing = "TEXT_QST_030_FAILURE_PRISONER_ESCAPED"
                        S.MissionFailed    = true
                        me:ReleaseControl()
                        return
                    elseif hero and not hero:IsNull() then
                        if quest:IsDistanceBetweenThingsUnder(me, hero, 3.0) and not returningToParty then
                            me:ClearCommands()
                            if leader and not leader:IsNull() and leader:IsAlive() then
                                me:FollowThing(leader, 1.0, true)
                            end
                            if GuardsCalledAfterMe then
                                SpeakLine(quest, me, hero, "TEXT_QST_030_PRISONER_RETURNING")
                                GuardsCalledAfterMe = false
                            end
                            returningToParty   = true
                            S.PrisonerEscaping = false
                        elseif returningToParty and quest:IsDistanceBetweenThingsOver(me, hero, 4.0) then
                            me:ClearCommands()
                            returningToParty = false
                        end
                    end

                    if not me:IsAlive() or not quest:NewScriptFrame(me) then
                        me:ReleaseControl()
                        return
                    end
                end
                me:ClearCommands()
            else
                while S.HTG_State == 5 do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then
                        me:ReleaseControl()
                        return
                    end
                end
            end
        else
            me:ClearCommands()
            while S.HTG_State ~= 2 and S.HTG_State ~= 7 do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    me:ReleaseControl()
                    return
                end
            end
        end

        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    -- State 7: Release control so FinalRound can commandeer Prisoner
    me:ClearCommands()
    me:ReleaseControl()
    while me:IsAlive() and quest:NewScriptFrame(me) do end
end
