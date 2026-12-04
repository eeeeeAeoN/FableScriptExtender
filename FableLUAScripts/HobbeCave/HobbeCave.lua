-- HobbeCave.lua
-- Main quest script for Q_HobbeCave
-- Port of NScript::CQ_HobbeCaveScript

Quest = nil

local QUEST_NAME = "Q_HobbeCave"

-- Constants from main.def
local HOBBE_CAVE_NAKED_BOAST_COST       = 300
local HOBBE_CAVE_NAKED_BOAST_REWARD     = 800
local HOBBE_CAVE_NO_DAMAGE_BOAST_COST   = 300
local HOBBE_CAVE_NO_DAMAGE_BOAST_REWARD = 1800
local HOBBE_CAVE_NO_WEAPONS_BOAST_COST  = 300
local HOBBE_CAVE_NO_WEAPONS_BOAST_REWARD = 1400

local HC_HOBBE_SPAWN_COUNT              = 4
local HC_BANDIT_COMMENT_TIME            = 3

local HC_KILL_NYMPH_BOAST_COST          = 200
local HC_KILL_NYMPH_BOAST_REWARD        = 500
local HC_SACRIFICE_BOAST_COST           = 200
local HC_SACRIFICE_BOAST_REWARD         = 500
local HC_BOY_NO_HARM_BOAST_COST         = 200
local HC_BOY_NO_HARM_BOAST_REWARD       = 900

local QUEST_REGIONS = {
    "GrannysHouse",
    "Greatwood",
    "GreatwoodCaves",
    "DemonDoor_GreatwoodCaves",
    "HobbeCaveEntranceTunnel",
    "HobbeCaveSideRoom",
    "HobbeCaveLarder",
    "HobbeCaveNymphChamber",
    "HobbeCaveMainChamber",
    "HobbeCaveNymphFocal",
    "DemonDoor_GreatwoodGrannysHouse",
}

local GENERATOR_REGIONS = {
    "HobbeCaveSideRoom",
    "HobbeCaveNymphChamber",
    "HobbeCaveMainChamber",
    "HobbeCaveEntranceTunnel",
    "HobbeCaveLarder",
    "Greatwood",
    "GreatwoodCaves",
}

local function makeBanditComment(quest, commentKey, person)
    local timerId = quest:GetStateInt("BanditCommentTimer")
    if timerId and timerId >= 0 and (quest:GetTimer(timerId) or 0) <= 0 and person and not person:IsNull() then
        quest:SetTimer(timerId, HC_BANDIT_COMMENT_TIME)
        local convoId = quest:AddNewConversation(person, false, false)
        local hero = quest:GetHero()
        quest:AddPersonToConversation(convoId, hero)
        quest:AddLineToConversation(convoId, commentKey, person, hero, false)
        return true
    end
    return false
end

function Init(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Init()")

    for _, region in ipairs(QUEST_REGIONS) do
        Quest:AddQuestRegion(QUEST_NAME, region)
    end

    Quest:SetStateBool("QuestStartScreened", false)
    Quest:SetStateBool("SavedBeforeCaves", false)

    Quest:SetStateBool("DoneIntro", false)
    Quest:SetStateBool("MissionFailed", false)
    Quest:SetStateBool("MissionSucceeded", false)
    Quest:SetStateBool("BratReturned", false)
    Quest:SetStateBool("KingGruntedOrders", false)
    Quest:SetStateBool("InCutscene", false)
    Quest:SetStateBool("NymphAngry", false)
    Quest:SetStateBool("ReleaseBrat", false)
    Quest:SetStateBool("BratInCutscene", false)
    Quest:SetStateBool("HobbesCloseby", false)
    Quest:SetStateBool("KilledSideRoomHobbes", false)
    Quest:SetStateBool("ReachedHobbeCave", false)
    Quest:SetStateBool("AlarmTriggered", false)

    Quest:SetStateInt("GotTreasure", 0)
    Quest:SetStateInt("BanditHitCount", 0)
    Quest:SetStateInt("HobbesToSpawn", HC_HOBBE_SPAWN_COUNT)
    Quest:SetStateInt("ReasonForFailure", 0)
    Quest:SetStateInt("WaitForJamesReleased", 0)

    local timerId = Quest:RegisterTimer()
    Quest:SetStateInt("BanditCommentTimer", timerId)

    Quest:SetMasterGameState("HobbeCavePerpertratorKilled", false)
    Quest:SetMasterGameState("HobbeCaveInnocentSacrificed", 1)
    Quest:SetMasterGameState("HobbeCaveBoyUnharmed", true)

    Quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NAKED", 1, HOBBE_CAVE_NAKED_BOAST_COST, HOBBE_CAVE_NAKED_BOAST_REWARD, false, "", 0)
    Quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NODAMAGE", 3, HOBBE_CAVE_NO_DAMAGE_BOAST_COST, HOBBE_CAVE_NO_DAMAGE_BOAST_REWARD, false, "", 0)
    Quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NOWEAPONS", 6, HOBBE_CAVE_NO_WEAPONS_BOAST_COST, HOBBE_CAVE_NO_WEAPONS_BOAST_REWARD, false, "", 0)
    Quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_KILLNYMPH", 21, HC_KILL_NYMPH_BOAST_COST, HC_KILL_NYMPH_BOAST_REWARD, false, "", 0)
    Quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_SACRIFICE", 22, HC_SACRIFICE_BOAST_COST, HC_SACRIFICE_BOAST_REWARD, true, "", 0)
    Quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_BOYNOHARM", 23, HC_BOY_NO_HARM_BOAST_COST, HC_BOY_NO_HARM_BOAST_REWARD, false, "", 0)
end

function OnPersist(questObject, context)
    Quest = questObject

    local questStartScreened = Quest:GetStateBool("QuestStartScreened") or false
    questStartScreened = Quest:PersistTransferBool(context, "QuestStartScreened", questStartScreened)
    Quest:SetStateBool("QuestStartScreened", questStartScreened)

    local savedBeforeCaves = Quest:GetStateBool("SavedBeforeCaves") or false
    savedBeforeCaves = Quest:PersistTransferBool(context, "SavedBeforeCaves", savedBeforeCaves)
    Quest:SetStateBool("SavedBeforeCaves", savedBeforeCaves)
end

function Main(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Main()")

    local activeQuest = Quest:GetActiveQuestName()
    if activeQuest == "" then
        activeQuest = QUEST_NAME
    end

    if Quest:GetStateBool("SavedBeforeCaves") then
        Quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_HOBBE_CAVE_OBJECTIVE_02", "HobbeCaveEntranceTunnel", "Greatwood")
    else
        Quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_HOBBE_CAVE_OBJECTIVE_01", "GrannysHouse", "Greatwood")
    end

    Quest:AddEntityBinding("HobbeSpawn",             "HobbeCave/Entities/HobbeSpawn")
    Quest:AddEntityBinding("HobbeTorrent",           "HobbeCave/Entities/HobbeTorrent")
    Quest:AddEntityBinding("HobbeRoaming",           "HobbeCave/Entities/HobbeRoaming")
    Quest:AddEntityBinding("HobbeLeader",            "HobbeCave/Entities/HobbeLeader")
    Quest:AddEntityBinding("HobbeLarder",            "HobbeCave/Entities/HobbeLarder")
    Quest:AddEntityBinding("Granny",                 "HobbeCave/Entities/Granny")
    Quest:AddEntityBinding("Nymph",                  "HobbeCave/Entities/Nymph")
    Quest:AddEntityBinding("James",                  "HobbeCave/Entities/James")
    Quest:AddEntityBinding("JamesCommentMarker",     "HobbeCave/Entities/JamesCommentMarker")
    Quest:AddEntityBinding("JamesCommentMarkerAdv",  "HobbeCave/Entities/JamesCommentMarkerAdv")
    Quest:AddEntityBinding("BanditCommentMarker",    "HobbeCave/Entities/BanditCommentMarker")
    Quest:AddEntityBinding("BanditSacrifice",        "HobbeCave/Entities/BanditSacrifice")
    Quest:AddEntityBinding("BanditInRoomSample",     "HobbeCave/Entities/BanditInRoomSample")
    Quest:AddEntityBinding("CheckTheSilverKeyChest", "HobbeCave/Entities/CheckTheSilverKeyChest")
    Quest:AddEntityBinding("InvisibleCage",          "HobbeCave/Entities/InvisibleCage")
    Quest:FinalizeEntityBindings()

    Quest:CreateThread("RescuedBandit")
    Quest:CreateThread("WatchForTermination")
    Quest:CreateThread("WatchForHavingKey")
    Quest:CreateThread("WatchForGrannysRegion")

    Quest:ActivateQuest("Q_HobbeCaveBarrier")
    Quest:ActivateQuest("Q_HobbeCaveGranny")

    while not Quest:GetStateBool("SavedBeforeCaves") and not Quest:IsRegionLoaded("GrannysHouse") do
        if not Quest:NewScriptFrame() then return end
    end

    if not Quest:GetStateBool("QuestStartScreened") then
        activeQuest = Quest:GetActiveQuestName()
        if activeQuest == "" then activeQuest = QUEST_NAME end
        Quest:KickOffQuestStartScreen(activeQuest, true, false)
        Quest:SetStateBool("QuestStartScreened", true)
    end

    while true do
        if Quest:IsRegionLoaded("HobbeCaveEntranceTunnel") then
            local hero = Quest:GetHero()
            if hero and not hero:IsNull() and Quest:IsObjectInThingsPossession("OBJECT_HEXAGON_DOOR_KEY", hero) then
                break
            end
        end

        if not Quest:GetStateBool("SavedBeforeCaves") and Quest:IsRegionLoaded("GreatwoodCaves") then
            local hero = Quest:GetHero()
            if hero and not hero:IsNull() and Quest:IsObjectInThingsPossession("OBJECT_HEXAGON_DOOR_KEY", hero) then
                Quest:SetStateBool("SavedBeforeCaves", true)
                Quest:AutoSaveCheckPoint()
            end
        end

        if not Quest:NewScriptFrame() then return end
    end

    activeQuest = Quest:GetActiveQuestName()
    if activeQuest == "" then activeQuest = QUEST_NAME end
    Quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_HOBBE_CAVE_OBJECTIVE_03", "HobbeCaveNymphFocal", "Greatwood")
    Quest:SetStateBool("ReachedHobbeCave", true)
end

function WatchForTermination(questObject)
    Quest = questObject
    for _, region in ipairs(GENERATOR_REGIONS) do
        Quest:SetCreatureGeneratorsEnabled(region, false)
    end

    while not Quest:GetStateBool("MissionFailed") and not Quest:GetStateBool("MissionSucceeded") do
        if not Quest:NewScriptFrame() then return end
    end

    for _, region in ipairs(GENERATOR_REGIONS) do
        Quest:SetCreatureGeneratorsEnabled(region, true)
    end

    local activeQuest = Quest:GetActiveQuestName()
    if activeQuest == "" then activeQuest = QUEST_NAME end

    if Quest:GetStateBool("MissionFailed") then
        local reason = Quest:GetStateInt("ReasonForFailure")
        if reason == 0 then
            Quest:SetQuestAsFailed(activeQuest, true, "TEXT_QST_036_QUEST_FAILED_GRANNY_DIED", true)
        elseif reason == 1 then
            Quest:SetQuestAsFailed(activeQuest, true, "TEXT_QST_036_QUEST_FAILED_GRANDSON_DIED", true)
        else
            Quest:SetQuestAsFailed(activeQuest, true, "", true)
        end
    else
        Quest:SetQuestAsCompleted(activeQuest, true, true, false)
    end

    local hero = Quest:GetHero()
    if hero and not hero:IsNull() and Quest:IsObjectInThingsPossession("OBJECT_HEXAGON_DOOR_KEY", hero) then
        Quest:TakeObjectFromHero("OBJECT_HEXAGON_DOOR_KEY")
    end

    while Quest:IsLevelLoaded("GrannysHouse") do
        if not Quest:NewScriptFrame() then return end
    end

    local timerId = Quest:GetStateInt("BanditCommentTimer")
    if timerId and timerId >= 0 then
        Quest:DeregisterTimer(timerId)
        Quest:SetStateInt("BanditCommentTimer", -1)
    end

    if Quest:IsQuestActive("Q_HobbeCaveBarrier") then
        Quest:DeactivateQuest("Q_HobbeCaveBarrier", 0)
    end

    activeQuest = Quest:GetActiveQuestName()
    if activeQuest == "" then activeQuest = QUEST_NAME end
    Quest:DeactivateQuestLater(activeQuest, 0)
end

function WatchForHavingKey(questObject)
    Quest = questObject
    while true do
        while not Quest:IsRegionLoaded("HobbeCaveMainChamber") do
            if not Quest:NewScriptFrame() then return end
        end

        local door = Quest:GetThingWithScriptName("HexagonDoor")
        local hero = Quest:GetHero()
        if door and not door:IsNull() and hero and not hero:IsNull() then
            local hasKey = Quest:IsObjectInThingsPossession("OBJECT_HEXAGON_DOOR_KEY", hero)
            Quest:SetThingAsUsable(door, hasKey)
        end

        while Quest:IsRegionLoaded("HobbeCaveMainChamber") do
            if not Quest:NewScriptFrame() then return end
        end

        if not Quest:NewScriptFrame() then return end
    end
end

function WatchForGrannysRegion(questObject)
    Quest = questObject
    while true do
        while not Quest:IsRegionLoaded("GrannysHouse") do
            if not Quest:NewScriptFrame() then return end
        end

        local door = Quest:GetThingWithScriptName("GrannysHouseDoor")
        if door and not door:IsNull() then
            Quest:SetThingAsUsable(door, true)
        end

        while Quest:IsRegionLoaded("GrannysHouse") do
            if not Quest:NewScriptFrame() then return end
        end

        if not Quest:NewScriptFrame() then return end
    end
end

function RescuedBandit(questObject)
    Quest = questObject
    while not Quest:IsLevelLoaded("HobbeCaveSideRoom") do
        if not Quest:NewScriptFrame() then return end
    end

    while true do
        local hobbes = Quest:GetAllThingsWithScriptName("HobbeRoaming") or {}
        local allDead = true
        for _, hobbe in ipairs(hobbes) do
            if hobbe and not hobbe:IsNull() and not Quest:IsDead(hobbe) then
                allDead = false
                break
            end
        end

        if allDead then
            Quest:SetStateBool("KilledSideRoomHobbes", true)
            return
        end

        if not Quest:NewScriptFrame() then return end
    end
end

function CheckJamesKilled(questObject)
    Quest = questObject
    local person = Quest:GetThingWithScriptName("James")
    while not person or person:IsNull() do
        if not Quest:NewScriptFrame() then return end
        person = Quest:GetThingWithScriptName("James")
    end

    local initialHealth = math.floor(Quest:GetHealth(person) or 0)
    local harmed = false

    while true do
        if person:IsNull() or person:MsgIsKilledBy("") or Quest:IsDead(person) then
            Quest:SetStateBool("MissionFailed", true)
            return
        end

        if not harmed and person:MsgIsHitBy("") then
            local curHealth = Quest:GetHealth(person) or 0
            if initialHealth > curHealth then
                Quest:SetMasterGameState("HobbeCaveBoyUnharmed", false)
                harmed = true
            end
        end

        if not Quest:NewScriptFrame() then return end
    end
end

function CheckIfGotTreasure(questObject)
    Quest = questObject
    while true do
        while not Quest:IsRegionLoaded("HobbeCaveMainChamber") do
            if not Quest:NewScriptFrame() then return end
        end

        local treasure1 = Quest:GetThingWithScriptName("HC_Treasure1")
        local treasure2 = Quest:GetThingWithScriptName("HC_Treasure2")

        while Quest:IsRegionLoaded("HobbeCaveMainChamber") do
            if not Quest:NewScriptFrame() then return end

            if treasure1 and not treasure1:IsNull() and treasure1:MsgIsUsedByHero() then
                Quest:SetStateInt("GotTreasure", Quest:GetStateInt("GotTreasure") + 1)
                local bandit = Quest:GetThingWithScriptName("BanditSacrifice")
                makeBanditComment(Quest, "TEXT_QST_036_BANDIT_GOT_TREASURE_ONE", bandit)
            end

            if treasure2 and not treasure2:IsNull() and treasure2:MsgIsUsedByHero() then
                Quest:SetStateInt("GotTreasure", Quest:GetStateInt("GotTreasure") + 1)
                local bandit = Quest:GetThingWithScriptName("BanditSacrifice")
                makeBanditComment(Quest, "TEXT_QST_036_BANDIT_GOT_TREASURE_TWO", bandit)
            end
        end

        if not Quest:NewScriptFrame() then return end
    end
end
