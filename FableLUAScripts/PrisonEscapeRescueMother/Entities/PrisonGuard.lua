-- PrisonGuard.lua
-- Entity script for PrisonGuard in Q_PrisonEscapeRescueMother
-- Ported from NScript::CQ_PrisonEscapeRescueMotherScript::CPrisonGuard

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local CUTSCENE_BEHAVIOUR_PAUSED     = 1
local CUTSCENE_BEHAVIOUR_NOT_PAUSED = 2
local ENTITY_MOVE_WALK           = 0

function Init(quest, me)
    quest:EntitySetCutsceneBehaviour(me, CUTSCENE_BEHAVIOUR_NOT_PAUSED)
end

local function WalkToPos(quest, me, pos)
    while quest:GetDistanceBetweenThingAndPos(me, pos) > 2.0 do
        me:MoveToPosition(pos, 0.0, ENTITY_MOVE_WALK)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then return false end
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return false end
    end
    return true
end

function Main(quest, me)
    local S = PrisonEscapeRescueMotherState
    if not me:IsAlive() then return end

    S.PrisonCutsceneFinished = false
    while not S.PrisonCutsceneFinished do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    if quest:GetMasterGameState("PrisonKeyStolenByHero") then
        me:ReleaseControl()
        quest:RemoveThing(me, false, true)
        return
    end

    quest:EntitySetCutsceneBehaviour(me, CUTSCENE_BEHAVIOUR_PAUSED)

    local exitMarker = quest:GetThingWithScriptName("GuardPatrolExit")
    if exitMarker and not exitMarker:IsNull() and exitMarker:IsAlive() then
        if not WalkToPos(quest, me, exitMarker:GetPos()) then
            me:ReleaseControl()
            return
        end
    end

    if not WalkToPos(quest, me, me:GetHomePos()) then
        me:ReleaseControl()
        return
    end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetFacingAngleTowardsThing(me, hero, false)
    end
    quest:Pause(2.0)

    hero = quest:GetHero()
    if hero and not hero:IsNull() then
        local cid = quest:AddNewConversation(me, false, false)
        quest:AddPersonToConversation(cid, hero)
        quest:AddLineToConversation(cid, "TEXT_QST_055_PRISON_START_RACE_01", me, hero, false)
        quest:AddLineToConversation(cid, "TEXT_QST_055_PRISON_START_RACE_02", me, hero, false)
        quest:AddLineToConversation(cid, "TEXT_QST_055_PRISON_START_RACE_03", me, hero, false)
        while quest:IsConversationActive(cid) do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end
    end

    quest:Pause(2.0)
    S.RaceStarting = true

    while me:IsAlive() and quest:NewScriptFrame(me) do end
    me:ReleaseControl()
end
