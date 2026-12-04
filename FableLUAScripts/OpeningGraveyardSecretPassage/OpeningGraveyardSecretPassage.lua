-- OpeningGraveyardSecretPassage.lua
-- Main quest script for Q_OpeningGraveyardSecretPassage
-- Ported from NScript::CQ_OpeningGraveyardSecretPassageScript

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local HERO_ABILITY_HEAL_LIFE     = 14

OpeningGraveyardSecretPassageState = OpeningGraveyardSecretPassageState or {}

function OpeningGraveyardSecretPassageState.InitializeVariables()
    local S = OpeningGraveyardSecretPassageState
    S.HeroObjects = {
        "OBJECT_CEREMONIAL_SWORD",
        "OBJECT_CEREMONIAL_SHIELD",
        "OBJECT_CEREMONIAL_ARMOUR",
        "OBJECT_CEREMONIAL_HELMET",
    }
    S.finished_quest          = false
    S.DoorChange              = false
    S.ZombieCamPlayed         = false
    S.skeleton_visited        = false
    S.doors_open              = false
    S.GravekeeperIntroduced   = false
    S.GravekeeperCutsceneStart = false
    S.UndeadCutscenePlayed    = false
    S.UndeadCutsceneStarted   = false
    S.SkeletonStuff           = { false, false, false, false }
    S.MissionSucceeded        = false
    S.MissionFailed           = false
    S.DoorClosed              = false
    S.LieutenantAround        = false
    S.FriendliesKilled        = 0
    S.VisitorsAttacked        = false
end

function OpeningGraveyardSecretPassageState.GetQuestName(quest)
    local q = quest:GetActiveQuestName()
    if q and q ~= "" then return q end
    return "Q_OpeningGraveyardSecretPassage"
end

function OpeningGraveyardSecretPassageState.HitByHero(me)
    if not me or me:IsNull() then return false end
    if me:MsgIsHitBy("SCRIPT_NAME_HERO") then return true end
    if me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
       and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE, "SCRIPT_NAME_HERO") then
        return true
    end
    return false
end

function OpeningGraveyardSecretPassageState.RecordFriendlyKilled(quest, me)
    local S = OpeningGraveyardSecretPassageState
    if me:MsgIsKilledByHero() then
        S.FriendliesKilled = S.FriendliesKilled + 1
        if S.FriendliesKilled >= 4 then
            quest:SetMasterGameState("GraveyardKillAllInnocents", true)
        end
    end
end

function Init(quest)
    local S = OpeningGraveyardSecretPassageState
    local activeQuest = S.GetQuestName(quest)

    quest:AddQuestRegion(activeQuest, "Graveyard")
    quest:AddQuestRegion(activeQuest, "GraveyardPath")
    quest:AddQuestRegion(activeQuest, "GraveyardCircle")

    quest:SetMasterGameState("GraveyardKillAllInnocents", false)
    S.QuestStartScreenShown = false
    S.HaveOpenedDemonDoor   = false
    S.InitializeVariables()
end

function OnPersist(quest, context)
    local S = OpeningGraveyardSecretPassageState
    S.QuestStartScreenShown = quest:PersistTransferBool(context, "QuestStartScreenShown", S.QuestStartScreenShown)
    S.HaveOpenedDemonDoor   = quest:PersistTransferBool(context, "HaveOpenedDemonDoor",   S.HaveOpenedDemonDoor)
end

function OGSP_WatchForTermination(quest)
    local S = OpeningGraveyardSecretPassageState
    while not S.MissionFailed and not S.MissionSucceeded do
        if not quest:NewScriptFrame() then return end
    end

    local activeQuest = S.GetQuestName(quest)
    if S.MissionSucceeded then
        quest:SetQuestAsCompleted(activeQuest, true, false, false)
    else
        quest:SetQuestAsFailed(activeQuest, true, "", true)
    end
    quest:DeactivateQuestLater(activeQuest, 0)
end

function OGSP_WatchForArmour(quest)
    local S = OpeningGraveyardSecretPassageState
    local activeQuest = S.GetQuestName(quest)
    local infoID = quest:AddQuestInfoCounter("HUD_NOSTRO_ARMOUR_ICON", 4, 1.0)
    quest:DisplayQuestInfo(true)

    local collected = { false, false, false, false }
    local total = 0

    while total < 4 do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            for i = 1, 4 do
                if not collected[i] and quest:IsObjectInThingsPossession(S.HeroObjects[i], hero) then
                    collected[i] = true
                    total = total + 1
                    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_GRAVEYARD_SECRET_PASSAGE_OBJECTIVE_03A", "", "Graveyard")
                end
            end
        end
        quest:UpdateQuestInfoCounter(infoID, total, -1)
        if total >= 4 then break end
        if not quest:NewScriptFrame() then
            quest:RemoveQuestInfoElement(infoID)
            quest:DisplayQuestInfo(false)
            return
        end
    end

    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_GRAVEYARD_SECRET_PASSAGE_OBJECTIVE_03B", "", "Graveyard")
    quest:RemoveQuestInfoElement(infoID)
    quest:DisplayQuestInfo(false)
end

function OGSP_CheckDoor(quest)
    local S = OpeningGraveyardSecretPassageState
    local activeQuest = S.GetQuestName(quest)

    local gen = quest:GetThingWithScriptName("GraveyardPathGenerator")
    if gen and not gen:IsNull() and gen:IsAlive() then
        quest:CreatureGeneratorTrigger(gen)
        quest:SetThingPersistent(gen, true)
    end

    local doors    = quest:GetAllThingsWithScriptName("SecretPassageGate") or {}
    local mainDoor = doors[1]
    S.DoorClosed   = true
    if mainDoor and not mainDoor:IsNull() and mainDoor:IsAlive() then
        quest:SetThingAsUsable(mainDoor, false)
    end

    local function WaitRegionAndRetrigger()
        if not quest:IsRegionLoaded("GraveyardPath") then
            while not quest:IsRegionLoaded("GraveyardPath") do
                if not quest:NewScriptFrame() then return false end
            end
            local g = quest:GetThingWithScriptName("GraveyardPathGenerator")
            if g and not g:IsNull() and g:IsAlive() then
                quest:CreatureGeneratorTrigger(g)
            end
        end
        return true
    end

    while not S.LieutenantAround do
        if not WaitRegionAndRetrigger() then return end
        if not quest:NewScriptFrame() then return end
    end

    while true do
        local lt = quest:GetThingWithScriptName("UndeadLieutenant")
        if not lt or lt:IsNull() or not lt:IsAlive() then
            quest:Pause(1.0)
            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not quest:NewScriptFrame() then return end
                end
            end
            quest:StartMovieSequence("")
            quest:PauseAllNonScriptedEntities(true)
            quest:PlayCutscene("CS_OPENGRAVE_PATHDOOR", { HERO = hero }, nil, nil, true)
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if hero and not hero:IsNull() then hero:ReleaseControl() end

            quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_GRAVEYARD_SECRET_PASSAGE_OBJECTIVE_04B", "", "Graveyard")

            if mainDoor and not mainDoor:IsNull() and mainDoor:IsAlive() then
                mainDoor:FadeOutAndKillEntity(false, 0.2, true)
                quest:SetThingAsUsable(mainDoor, true)
            end
            local g = quest:GetThingWithScriptName("GraveyardPathGenerator")
            if g and not g:IsNull() and g:IsAlive() then
                quest:RemoveThing(g, false, true)
            end
            local newDoor = quest:GetThingWithScriptName("GraveyardPathNewDoor")
            if newDoor and not newDoor:IsNull() and newDoor:IsAlive() then
                quest:SetThingPersistent(newDoor, true)
            end
            S.DoorClosed = false
            return
        end

        if not WaitRegionAndRetrigger() then return end
        if not quest:NewScriptFrame() then return end
    end
end

function OGSP_FadeObjectUp(quest, itemToFade)
    if not itemToFade or itemToFade:IsNull() then return end
    local alpha = 0.0
    while alpha < 1.0 do
        if not itemToFade:IsAlive() then return end
        quest:EntitySetAlpha(itemToFade, alpha, true)
        alpha = alpha + 0.05
        if not quest:NewScriptFrame() then return end
    end
    if itemToFade:IsAlive() then
        quest:EntitySetAlpha(itemToFade, 1.0, true)
    end
end

function Main(quest)
    local S = OpeningGraveyardSecretPassageState
    S.InitializeVariables()
    quest:SetMasterGameState("GraveyardKillAllInnocents", false)

    quest:AddEntityBinding("SpeakingMarker",                 "OpeningGraveyardSecretPassage/Entities/SpeakingMarker")
    quest:AddEntityBinding("UndeadLieutenant",               "OpeningGraveyardSecretPassage/Entities/UndeadLieutenant")
    quest:AddEntityBinding("SecretPassageSkeleton",          "OpeningGraveyardSecretPassage/Entities/SecretPassageSkeleton")
    quest:AddEntityBinding("SecretPassageFirstGate",         "OpeningGraveyardSecretPassage/Entities/SecretPassageFirstGate")
    quest:AddEntityBinding("SecretPassageGate",              "OpeningGraveyardSecretPassage/Entities/SecretPassageGate")
    quest:AddEntityBinding("SecretPassageGraveyardKeeper",   "OpeningGraveyardSecretPassage/Entities/SecretPassageGraveyardKeeper")
    quest:AddEntityBinding("SecretPassageSarcophagos",       "OpeningGraveyardSecretPassage/Entities/SecretPassageSarcophagos")
    quest:AddEntityBinding("SecretPassageMan",               "OpeningGraveyardSecretPassage/Entities/SecretPassageMan")
    quest:AddEntityBinding("SecretPassageWoman",             "OpeningGraveyardSecretPassage/Entities/SecretPassageWoman")
    quest:AddEntityBinding("SecretPassageKeeperFriend",      "OpeningGraveyardSecretPassage/Entities/SecretPassageKeeperFriend")
    quest:AddEntityBinding("StartGravekeeperCutsceneMarker", "OpeningGraveyardSecretPassage/Entities/StartGravekeeperCutsceneMarker")
    quest:AddEntityBinding("UndeadSpawnCutscene",            "OpeningGraveyardSecretPassage/Entities/UndeadSpawnCutscene")
    quest:AddEntityBinding("GraveyardDemon",                 "OpeningGraveyardSecretPassage/Entities/GraveyardDemon")
    quest:AddEntityBinding("CeremonialEffect",               "OpeningGraveyardSecretPassage/Entities/CeremonialEffect")
    quest:FinalizeEntityBindings()

    quest:CreateThread("OGSP_WatchForTermination")

    local activeQuest = S.GetQuestName(quest)

    if not S.HaveOpenedDemonDoor then
        quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_GRAVEYARD_SECRET_PASSAGE_OBJECTIVE_01", "Graveyard", "Graveyard")

        while not quest:IsLevelLoaded("GraveYard_1") do
            if not quest:NewScriptFrame() then return end
        end

        quest:ActivateQuest("Q_UndeadRising")

        if not S.QuestStartScreenShown then
            quest:KickOffQuestStartScreen(activeQuest, true, false)
            S.QuestStartScreenShown = true
        end

        while not S.GravekeeperCutsceneStart do
            if not quest:NewScriptFrame() then return end
        end

        local hero        = quest:GetHero()
        local graveKeeper = quest:GetThingWithScriptName("SecretPassageGraveyardKeeper")
        local graveFriend = quest:GetThingWithScriptName("SecretPassageKeeperFriend")

        if hero and not hero:IsNull() then
            while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame() then return end
            end
        end
        if graveFriend and not graveFriend:IsNull() and graveFriend:IsAlive() then
            while not graveFriend:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame() then break end
            end
        end
        if graveKeeper and not graveKeeper:IsNull() and graveKeeper:IsAlive() then
            while not graveKeeper:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame() then break end
            end
        end

        quest:FixMovieSequenceCamera(true)
        quest:StartMovieSequence("")
        quest:PauseAllNonScriptedEntities(true)
        quest:PlayCutscene("CS_OPENGRAVE_INTRO", {
            HERO   = hero,
            KEEPER = graveKeeper,
            FRIEND = graveFriend,
        }, nil, nil, true)
        quest:FixMovieSequenceCamera(false)
        if hero and not hero:IsNull() then hero:ReleaseControl() end
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
        if graveFriend and not graveFriend:IsNull() and graveFriend:IsAlive() then graveFriend:ReleaseControl() end
        if graveKeeper and not graveKeeper:IsNull() and graveKeeper:IsAlive() then graveKeeper:ReleaseControl() end

        S.GravekeeperIntroduced = true

        while not S.UndeadCutsceneStarted do
            if not quest:NewScriptFrame() then return end
        end

        graveKeeper = quest:GetThingWithScriptName("SecretPassageGraveyardKeeper")
        hero        = quest:GetHero()
        local acquiredKeeper = false
        if graveKeeper and not graveKeeper:IsNull() and graveKeeper:IsAlive() then
            while not graveKeeper:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not graveKeeper:IsAlive() or not quest:NewScriptFrame() then break end
            end
            if graveKeeper:IsAlive() and hero and not hero:IsNull() then
                acquiredKeeper = true
                local cid = quest:AddNewConversation(graveKeeper, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, "TEXT_QST_049_GRAVEKEEPER_UNDEAD", graveKeeper, hero, false)
            end
        end

        S.UndeadCutscenePlayed = true
        if acquiredKeeper and graveKeeper and not graveKeeper:IsNull() and graveKeeper:IsAlive() then
            graveKeeper:ReleaseControl()
        end

        while not S.skeleton_visited do
            if not quest:NewScriptFrame() then return end
        end

        quest:CreateThread("OGSP_WatchForArmour")

        while not S.finished_quest do
            if not quest:NewScriptFrame() then return end
        end

        local skel = quest:GetThingWithScriptName("SecretPassageSkeleton")
        if skel and not skel:IsNull() then
            quest:MiniMapRemoveMarker(skel)
        end
    end

    S.HaveOpenedDemonDoor = true

    while not quest:IsLevelLoaded("GraveyardPath") do
        if not quest:NewScriptFrame() then return end
    end

    quest:CreateThread("OGSP_CheckDoor")

    while not quest:IsLevelLoaded("GraveYard_2") do
        if not quest:NewScriptFrame() then return end
    end

    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_GRAVEYARD_SECRET_PASSAGE_OBJECTIVE_05", "", "Graveyard")

    while quest:IsQuestActive("Q_UndeadRising") do
        if not quest:NewScriptFrame() then return end
    end

    local graveKeeper = quest:GetThingWithScriptName("SecretPassageGraveyardKeeper")
    if graveKeeper and not graveKeeper:IsNull() and graveKeeper:IsAlive() then
        quest:EntityStopFollowing(graveKeeper)
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            quest:SetEntityAsRegionFollowing(hero, graveKeeper, false)
        end
    end

    S.MissionSucceeded = true
end
