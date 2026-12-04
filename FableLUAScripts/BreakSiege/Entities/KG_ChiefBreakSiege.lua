-- KG_ChiefBreakSiege.lua
-- Entity script for KG_ChiefBreakSiege in Q_BreakSiege
-- Ported from NScript::CQ_BreakSiegeScript::CKG_ChiefBreakSiege

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_WALK           = 0

local terminatedDone = false

function Init(quest, me)
    terminatedDone = false
end

function OnTerminated(quest, me)
    if terminatedDone then return end
    terminatedDone = true

    local S = BreakSiegeState
    if me:MsgIsKilledBy("") then
        S.ReasonForFailure = 2
        if not S.MissionSucceeded then
            S.MissionFailed = true
        end
        S.EndCutsceneDone = true
    end
end

function Main(quest, me)
    local S = BreakSiegeState
    if not me:IsAlive() then return end

    while not S.HeroLetInTown and not S.EndCutsceneStarts do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:Pause(1.0)
    S.ChiefRefusesDemands = true

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local chiefHut = quest:GetThingWithScriptName("MB_ChiefHut")
    while chiefHut and not chiefHut:IsNull() and chiefHut:IsAlive()
          and quest:IsDistanceBetweenThingsOver(me, chiefHut, 2.0)
          and not S.EndCutsceneStarts do
        if not me:IsPerformingScriptTask() then
            me:MoveToPosition(chiefHut:GetPos(), 0.0, ENTITY_MOVE_WALK)
        end
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and me:IsTalkedToByHero() then
            me:ClearCommands()
            quest:EntitySetFacingAngleTowardsThing(me, hero, false)
            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            quest:AddLineToConversation(cid, "TEXT_QST_018_CHIEF_STOP_BOTHERING_ME_10", me, hero, false)
            quest:Pause(3.0)
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    while not S.EndCutsceneStarts do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    local hero = quest:GetHero()
    local playCutscene = nil
    if hero and not hero:IsNull() and hero:IsAlive() and S.MissionFailed then
        playCutscene = "CS_BREAKSIEGE_DEFEAT"
    elseif S.MissionSucceeded then
        playCutscene = "CS_BREAKSIEGE_VICTORY"
    end

    if playCutscene then
        if hero and not hero:IsNull() then
            while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    me:ReleaseControl()
                    return
                end
            end
        end
        quest:SheatheHeroWeapons()
        quest:StartMovieSequence("")
        quest:PauseAllNonScriptedEntities(true)
        quest:FixMovieSequenceCamera(true)
        quest:PlayCutscene(playCutscene, { HERO = hero, CHIEF = me }, nil, nil, true)
        quest:FixMovieSequenceCamera(false)
        me:ReleaseControl()
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
        if hero and not hero:IsNull() then hero:ReleaseControl() end
    else
        me:ReleaseControl()
    end

    S.EndCutsceneDone = true
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
end
