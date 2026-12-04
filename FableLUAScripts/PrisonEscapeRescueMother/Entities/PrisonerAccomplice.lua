-- PrisonerAccomplice.lua
-- Entity script for PrisonerAccomplice in Q_PrisonEscapeRescueMother
-- Ported from NScript::CQ_PrisonEscapeRescueMotherScript::CPrisonerAccomplice

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local GROUP_SELECT_NONE          = 0
local PRISON_FREE_MORALITY       = 0.01

local ReleasedAndFollowing = false

function OnPersist(quest, me, context)
    ReleasedAndFollowing = quest:PersistTransferBool(context, "ReleasedAndFollowing", ReleasedAndFollowing)
end

function Init(quest, me)
    quest:EntitySetInFaction(me, "FACTION_BODYGUARD")
    quest:EntitySetAsAllowedToFollowHero(me, false)
    ReleasedAndFollowing = false
    quest:EntitySetOpinionReactionsEnabled(me, false)
end

local function SpeakWait(quest, me, hero, key)
    if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
        me:Speak(hero, key, GROUP_SELECT_NONE, false, true, false)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then return false end
        end
    end
    return true
end

function Main(quest, me)
    local S = PrisonEscapeRescueMotherState
    if not me:IsAlive() then return end

    local talkTimer = quest:RegisterTimer()
    quest:SetTimer(talkTimer, 0)

    S.PrisonCutsceneFinished = false
    while not S.PrisonCutsceneFinished do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(talkTimer)
            return
        end
    end

    local cellDoor = quest:GetNearestWithScriptName(me, "CellDoor")

    while not ReleasedAndFollowing do
        while not S.PrisonCutsceneFinished do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                quest:DeregisterTimer(talkTimer)
                return
            end
        end

        local hero = quest:GetHero()
        if hero and not hero:IsNull() and me:IsTalkedToByHero() then
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    quest:DeregisterTimer(talkTimer)
                    return
                end
            end
            quest:StartMovieSequence("")
            quest:PauseAllNonScriptedEntities(true)

            if quest:GetMasterGameState("PrisonKeyStolenByHero") then
                SpeakWait(quest, me, hero, "TEXT_QST_055_PRISON_PRISONER_KEY")
            elseif quest:GetMasterGameState("PrisonRaceWonByHero") then
                SpeakWait(quest, me, hero, "TEXT_QST_055_PRISON_PRISONER_HINT2")
            elseif (quest:GetMasterGameState("PrisonRaceNumber") or 0) > 1 then
                SpeakWait(quest, me, hero, "TEXT_QST_055_PRISON_PRISONER_HINT3")
            else
                SpeakWait(quest, me, hero, "TEXT_QST_055_PRISON_PRISONER_HINT4_01")
                SpeakWait(quest, me, hero, "TEXT_QST_055_PRISON_PRISONER_HINT4_02")
            end

            me:ReleaseControl()
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end

        if cellDoor and not cellDoor:IsNull() and cellDoor:MsgIsUsedByHero() then
            if hero and not hero:IsNull() then
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, "TEXT_QST_055_PRISON_PRISONER_KEY", me, hero, false)
            end
            quest:SetThingPersistent(me, true)
            quest:ClearThingHasInformation(me)
            quest:GiveHeroMorality(PRISON_FREE_MORALITY)
            ReleasedAndFollowing = true
            break
        end

        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(talkTimer)
            return
        end
    end

    me:ReleaseControl()
    local hero = quest:GetHero()
    quest:EntitySetAsAllowedToFollowHero(me, true)
    if hero and not hero:IsNull() then
        quest:EntityFollowThing(me, hero, 3.0, true)
        quest:SetEntityAsRegionFollowing(hero, me, true)
    end
    quest:SetThingPersistent(me, true)
    quest:EntitySetInFaction(me, "FACTION_PRISONER")

    while not quest:IsRegionLoaded("PrisonCourtyard") do
        hero = quest:GetHero()
        if quest:GetTimer(talkTimer) == 0 and S.MakePrisonerComment(quest, me, "COURTYARD") then
            quest:SetTimer(talkTimer, 30)
        end
        if hero and not hero:IsNull() and S.HitByHero(me) then
            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            quest:AddLineToConversation(cid, "TEXT_QST_055_PRISON_PRISONER_ON_HIT", me, hero, false)
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(talkTimer)
            return
        end
    end

    hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:SetEntityAsRegionFollowing(hero, me, false)
    end

    while true do
        hero = quest:GetHero()
        if quest:GetTimer(talkTimer) == 0 and S.MakePrisonerComment(quest, me, "GUARDS") then
            quest:SetTimer(talkTimer, 30)
        end
        if hero and not hero:IsNull() and S.HitByHero(me) then
            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            quest:AddLineToConversation(cid, "TEXT_QST_055_PRISON_PRISONER_ON_HIT", me, hero, false)
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(talkTimer)
            return
        end
    end
end
