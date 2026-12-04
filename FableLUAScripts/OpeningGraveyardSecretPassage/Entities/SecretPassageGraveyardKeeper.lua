-- SecretPassageGraveyardKeeper.lua
-- Entity script for SecretPassageGraveyardKeeper in Q_OpeningGraveyardSecretPassage
-- Ported from NScript::CQ_OpeningGraveyardSecretPassageScript::CSecretPassageGraveyardKeeper

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local GROUP_SELECT_NONE          = 0

local ARMOUR_REMARKS = {
    { "OBJECT_CEREMONIAL_HELMET", "TEXT_QST_049_GRAVEKEEPER_HELM_FOUND" },
    { "OBJECT_CEREMONIAL_ARMOUR", "TEXT_QST_049_GRAVEKEEPER_ARMOUR_FOUND" },
    { "OBJECT_CEREMONIAL_SWORD",  "TEXT_QST_049_GRAVEKEEPER_SWORD_FOUND" },
    { "OBJECT_CEREMONIAL_SHIELD", "TEXT_QST_049_GRAVEKEEPER_SHIELD_FOUND" },
}

local foundFlags     = { false, false, false, false }
local terminatedDone = false

function Init(quest, me)
    foundFlags     = { false, false, false, false }
    terminatedDone = false
end

function OnTerminated(quest, me)
    if terminatedDone then return end
    terminatedDone = true

    local S = OpeningGraveyardSecretPassageState
    if not S.doors_open then
        quest:DisplayGameInfo("TEXT_QST_049_KEY_PICKUP")
        quest:GiveHeroObject("OBJECT_GRAVEYARD_GATE_KEY", -1, false)
    end
    S.RecordFriendlyKilled(quest, me)
end

local function SpeakWait(quest, me, hero, line)
    if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
        me:Speak(hero, line, GROUP_SELECT_NONE, false, true, false)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then return false end
        end
    end
    return true
end

function Main(quest, me)
    local S = OpeningGraveyardSecretPassageState
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:SetThingHasInformation(me, false, false, false)
    quest:EntitySetOpinionReactionsEnabled(me, false)
    quest:EntitySetAsKillable(me, false, true)
    quest:EntitySetTargetable(me, false)
    quest:EntitySetAsDamageable(me, false)

    while not S.GravekeeperCutsceneStart do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    quest:EntitySetAsKillable(me, true, true)
    quest:EntitySetTargetable(me, true)
    quest:EntitySetAsDamageable(me, true)
    me:SetIsPushableByHero(false)
    quest:EntitySetAsUseMovementInActions(me, false)
    me:ReleaseControl()

    while not S.GravekeeperIntroduced do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    if not S.doors_open then
        while not me:IsTalkedToByHero() do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end

        me:SetIsPushableByHero(true)
        quest:EntitySetAsUseMovementInActions(me, true)
        quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_GRAVEYARD_SECRET_PASSAGE_OBJECTIVE_02", "", "Graveyard")

        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    me:ReleaseControl()
                    return
                end
            end
        end

        quest:StartMovieSequence("")
        quest:PauseAllNonScriptedEntities(true)
        quest:PlayCutscene("CS_OPENGRAVE_KEEPERMEET", { HERO = hero, KEEPER = me }, nil, nil, true)
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()

        if hero and not hero:IsNull() then hero:ReleaseControl() end
        S.doors_open = true
    end

    me:ReleaseControl()
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntityFollowThing(me, hero, 1.0, true)
        quest:SetEntityAsRegionFollowing(hero, me, false)
    end

    local numChatted = 0

    while true do
        if not quest:IsRegionLoaded("Graveyard") or S.MissionSucceeded then
            quest:EntityStopFollowing(me)
            local curHero = quest:GetHero()
            if curHero and not curHero:IsNull() then
                quest:SetEntityAsRegionFollowing(curHero, me, false)
            end
            return
        end
        if S.UndeadCutsceneStarted and not S.UndeadCutscenePlayed then
            me:ReleaseControl()
            while not S.UndeadCutscenePlayed do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end
        end

        hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if S.HitByHero(me) then
                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
                end
                me:ClearCommands()
                quest:StartMovieSequence("")
                quest:PauseAllNonScriptedEntities(true)
                SpeakWait(quest, me, hero, "TEXT_QST_049_GRAVEKEEPER_HIT")
                me:ReleaseControl()
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                quest:EntityFollowThing(me, hero, 1.0, true)
                quest:SetEntityAsRegionFollowing(hero, me, false)
                me:SetFriendsWithEverythingFlag(true)
            end

            if me:IsTalkedToByHero() then
                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
                end
                me:ClearCommands()
                local line
                if not S.skeleton_visited then
                    if numChatted == 0 then
                        line = "TEXT_QST_049_GRAVEKEEPER_PRE_SKELETON_DIRECTIONS_FIRST"
                    else
                        line = "TEXT_QST_049_GRAVEKEEPER_PRE_SKELETON_DIRECTIONS_SECOND"
                    end
                    numChatted = 1
                else
                    if numChatted < 2 then
                        line = "TEXT_QST_049_GRAVEKEEPER_POST_SKELETON_MUMBLING_FIRST"
                        numChatted = 2
                    elseif numChatted == 2 then
                        line = "TEXT_QST_049_GRAVEKEEPER_POST_SKELETON_MUMBLING_SECOND"
                        numChatted = 3
                    elseif numChatted == 3 then
                        line = "TEXT_QST_049_GRAVEKEEPER_POST_SKELETON_MUMBLING_THIRD"
                        numChatted = 4
                    else
                        line = "TEXT_QST_049_GRAVEKEEPER_POST_SKELETON_MUMBLING_FOURTH"
                        numChatted = 3
                    end
                end
                quest:StartMovieSequence("")
                quest:PauseAllNonScriptedEntities(true)
                SpeakWait(quest, me, hero, line)
                me:ReleaseControl()
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                quest:EntityFollowThing(me, hero, 1.0, true)
                quest:SetEntityAsRegionFollowing(hero, me, false)
            end

            local nearestTag = quest:GetNearestWithScriptName(me, "SecretPassageTalkTag")
            if nearestTag and not nearestTag:IsNull() and nearestTag:IsAlive()
               and quest:IsDistanceBetweenThingsUnder(me, nearestTag, 7.0)
               and quest:IsDistanceBetweenThingsUnder(me, hero, 7.0) then
                if not S.DoorChange then
                    local cid = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(cid, hero)
                    quest:AddLineToConversation(cid, nearestTag:GetDataString(), me, hero, false)
                end
                quest:RemoveThing(nearestTag, false, true)
            end

            for i, entry in ipairs(ARMOUR_REMARKS) do
                if not foundFlags[i] and quest:IsObjectInThingsPossession(entry[1], hero) then
                    foundFlags[i] = true
                    if quest:IsDistanceBetweenThingsUnder(me, hero, 7.0) then
                        local cid = quest:AddNewConversation(me, false, false)
                        quest:AddPersonToConversation(cid, hero)
                        quest:AddLineToConversation(cid, entry[2], me, hero, false)
                    end
                end
            end
        end

        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
end
