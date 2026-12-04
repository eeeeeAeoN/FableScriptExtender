-- KG_Sheriff.lua
-- Entity script for KG_Sheriff in Q_BreakSiege
-- Ported from NScript::CQ_BreakSiegeScript::CKG_Sheriff

local SCRIPT_AI_PRIORITY_HIGH     = 4
local SCRIPT_AI_PRIORITY_HIGHEST  = 5
local GROUP_SELECT_NONE           = 0

local ToldHeroToGatherGuards = false

function OnPersist(quest, me, context)
    ToldHeroToGatherGuards = quest:PersistTransferBool(context, "ToldHeroToGatherGuards", ToldHeroToGatherGuards)
end

function Init(quest, me)
    ToldHeroToGatherGuards = false
    local khg = quest:GetThingWithScriptName("VILLAGE_KNOTHOLEGLADE")
    if khg and not khg:IsNull() then
        quest:EntityAttachToVillage(me, khg)
    end
end

function Main(quest, me)
    local S = BreakSiegeState
    if not me:IsAlive() then return end

    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)

    while not S.BanditDemandsKnown do
        if not me:IsAlive() or me:IsUnconscious() or not quest:NewScriptFrame(me) then return end
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or me:IsUnconscious() or not quest:NewScriptFrame(me) then return end
    end

    while not S.ChiefRefusesDemands do
        if not me:IsAlive() or me:IsUnconscious() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    if not S.BanditSiegeStart then
        quest:SetThingHasInformation(me, false, true, false)
        quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_OPTIONAL")
    end

    while not S.BanditSiegeStart do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if me:IsTalkedToByHero() then
                quest:StartMovieSequence("")
                quest:PauseAllNonScriptedEntities(true)
                local ans = quest:GiveHeroYesNoQuestion(
                    "TEXT_QST_018_GATEGUARD_QUESTION_OPEN_GATES",
                    "TEXT_OBJECT_HERO_ANSWER_YES",
                    "TEXT_OBJECT_HERO_ANSWER_NO",
                    ""
                )
                if ans < 0 or not me:IsAlive() or me:IsUnconscious() or quest:IsActiveThreadTerminating() then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    me:ReleaseControl()
                    return
                end
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                if ans == 1 then
                    break
                end
            elseif S.HitByHero(me) then
                quest:StartMovieSequence("")
                quest:PauseAllNonScriptedEntities(true)
                if quest:GetHealth(me) > 0.0 then
                    me:Speak(hero, "TEXT_QST_018_SHERIFF_ON_HIT", GROUP_SELECT_NONE, false, true, false)
                    while me:IsPerformingScriptTask() do
                        if not me:IsAlive() or not quest:NewScriptFrame(me) then break end
                    end
                end
                quest:ModifyThingHealth(me, 10000.0, false)
                quest:EntitySetThingAsAllyOfThing(me, hero)
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            end
        end

        if not me:IsAlive() or me:IsUnconscious() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    if not S.BanditSiegeStart then
        quest:ClearThingHasInformation(me)
        quest:MiniMapRemoveMarker(me)

        local hero      = quest:GetHero()
        local followers = (hero and not hero:IsNull()) and quest:GetFollowingEntityList(hero) or {}
        local leader    = quest:GetThingWithScriptName("BanditSiegeLeader")

        if hero and not hero:IsNull() then
            while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then break end
            end
        end
        if leader and not leader:IsNull() and leader:IsAlive() then
            while not leader:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then break end
            end
        end

        local csName = (type(followers) == "table" and #followers > 0)
            and "CS_BREAKSIEGE_GATESOPEN"
            or "CS_BREAKSIEGE_GATESOPENNOMEN"

        quest:StartMovieSequence("")
        quest:PauseAllNonScriptedEntities(true)
        quest:FixMovieSequenceCamera(true)
        quest:PlayCutscene(csName, { HERO = hero, SHERIFF = me, LEADER = leader }, nil, nil, true)
        quest:FixMovieSequenceCamera(false)

        local blockage = quest:GetThingWithScriptName("Blockage")
        if blockage and not blockage:IsNull() and blockage:IsAlive() then
            quest:RemoveThing(blockage, false, true)
        end

        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
        if hero and not hero:IsNull() then hero:ReleaseControl() end
        if leader and not leader:IsNull() and leader:IsAlive() then leader:ReleaseControl() end

        quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_BREAK_SIEGE_OBJECTIVE_03", "KnotholeGlade", "KnotholeGlade")
        quest:SetWeaponOutCrimeEnabled(false)
        quest:EntitySetAsKillable(me, true, true)
        quest:EntitySetAsToAddToComboMultiplierWhenHit(me, true)

        local prisoner = quest:GetThingWithScriptName("ImprisonedBanditLeader")
        if prisoner and not prisoner:IsNull() and prisoner:IsAlive() then
            quest:EntitySetThingAsAllyOfThing(me, prisoner)
            quest:EntitySetThingAsAllyOfThing(prisoner, me)
        end

        S.BanditSiegeStart = true
        me:ReleaseControl()
        while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGH) do
            if not me:IsAlive() or me:IsUnconscious() or not quest:NewScriptFrame(me) then return end
        end
    end

    while not S.EndCutsceneDone do
        if S.BanditLeaderFree then
            quest:Pause(2.0)
            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, "TEXT_QST_018_SHERIFF_ESCAPE_1", me, hero, false)
            end
            break
        end
        if not me:IsAlive() or me:IsUnconscious() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    me:ReleaseControl()
    while not S.EndCutsceneDone do
        if not me:IsAlive() or me:IsUnconscious() or not quest:NewScriptFrame(me) then return end
    end
    while me:IsAlive() and not me:IsUnconscious() and quest:NewScriptFrame(me) do end
end
