-- BanditSiegeLeader.lua
-- Entity script for BanditSiegeLeader in Q_BreakSiege
-- Ported from NScript::CQ_BreakSiegeScript::CBanditSiegeLeader

local SCRIPT_AI_PRIORITY_HIGHEST = 5

local terminatedDone = false

function Init(quest, me)
    terminatedDone = false
end

function OnTerminated(quest, me)
    if terminatedDone then return end
    terminatedDone = true

    if me:MsgIsKilledBy("") then
        quest:SetMasterGameState("BreakSiegeKilledLeader", true)
    end
end

function Main(quest, me)
    local S = BreakSiegeState
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local activeQuest = S.GetQuestName(quest)

    if not S.BanditDemandsKnown then
        quest:FadeScreenOutUntilNextCallToFadeScreenIn(0.5, 0.0)

        local hero  = quest:GetHero()
        local chief = quest:GetThingWithScriptName("KG_ChiefBreakSiege")
        local guard = quest:GetThingWithScriptName("KG_Sheriff")

        if hero and not hero:IsNull() then
            while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    me:ReleaseControl()
                    return
                end
            end
        end
        if chief and not chief:IsNull() and chief:IsAlive() then
            while not chief:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then break end
            end
        end
        if guard and not guard:IsNull() and guard:IsAlive() then
            while not guard:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then break end
            end
        end

        S.SendBodyguardsToTheRightPlace(quest, "BodyguardTeleportMarker1_BSGIVEN", "BodyguardTeleportMarker2_BSGIVEN")
        quest:StartMovieSequence("")
        quest:PauseAllNonScriptedEntities(true)
        quest:FixMovieSequenceCamera(true)

        quest:PlayCutscene("CS_BREAKSIEGE_GIVEN", { HERO = hero, LEADER = me }, nil, nil, true)

        S.SendBodyguardsToTheRightPlace(quest, "BodyguardTeleportMarker1_BSINTRO1", "BodyguardTeleportMarker2_BSINTRO1")
        quest:PlayCutscene("CS_BREAKSIEGE_INTRO", { HERO = hero, LEADER = me, CHIEF = chief, GUARD = guard }, nil, nil, true)
        quest:FixMovieSequenceCamera(false)

        S.SendBodyguardsToTheRightPlace(quest, "BodyguardTeleportMarker1_BSINTRO2", "BodyguardTeleportMarker2_BSINTRO2")

        local blockageMarker = quest:GetThingWithScriptName("M_Blockage")
        if blockageMarker and not blockageMarker:IsNull() and blockageMarker:IsAlive() then
            local blockage = quest:CreateObjectOnEntity("OBJECT_BANDIT_PALISADES_01", blockageMarker, "Blockage")
            if blockage and not blockage:IsNull() then
                quest:EntityAttachToScript(blockage, activeQuest)
            end
        end

        local teleporters = quest:GetAllThingsWithScriptName("TeleportPoint") or {}
        for _, tp in ipairs(teleporters) do
            if tp and not tp:IsNull() and tp:GetDataString() == "KnotholeGlade" then
                quest:SetTeleporterAsActive(tp, true)
                break
            end
        end

        if not S.QuestStartScreenShown then
            quest:KickOffQuestStartScreen(activeQuest, true, false)
            S.QuestStartScreenShown = true
        end

        S.HeroLetInTown = true
        quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_BREAK_SIEGE_OBJECTIVE_02", "KnotholeGlade", "KnotholeGlade")

        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
        if hero and not hero:IsNull() then hero:ReleaseControl() end
        if chief and not chief:IsNull() and chief:IsAlive() then chief:ReleaseControl() end
        if guard and not guard:IsNull() and guard:IsAlive() then guard:ReleaseControl() end
    end

    if not S.QuestStartScreenShown then
        quest:KickOffQuestStartScreen(activeQuest, true, false)
        S.QuestStartScreenShown = true
    end

    S.BanditDemandsKnown = true
    me:ReleaseControl()

    while not S.BanditSiegeStart do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
    while not S.StartSecondWave do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while true do
        if not S.AttackedBanditLeader and (S.HitByHero(me) or me:MsgIsHitBy("")) then
            S.AttackedBanditLeader = true
        end

        if S.MissionSucceeded then
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end
            while not S.EndCutsceneDone do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    me:ReleaseControl()
                    return
                end
            end
            me:ReleaseControl()
            quest:RemoveThing(me, false, true)
            return
        end

        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
end
