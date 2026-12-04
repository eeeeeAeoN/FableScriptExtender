-- OrchardFarmRaid.lua
-- Shared engine quest script for Orchard Farm Raid Good & Evil
-- Port of NScript::CQ_OrchardFarmRaidScript

Quest = nil

local QUEST_NAME       = "Q_OrchardFarmRaid"
local GOOD_QUEST_NAME  = "Q_OrchardFarmRaidGood"
local EVIL_QUEST_NAME  = "Q_OrchardFarmRaidEvil"
local BARRICADE_QUEST  = "Q_OrchardFarm_Barricade"

-- Constants from main.def / CScriptDef
local XP_DEFEAT_WHISPER      = 500
local MORALITY_EVIL          = -0.06
local MORALITY_GOOD          = 0.06
local STORY_LOG_GOOD         = 80
local STORY_LOG_EVIL         = 85
local TUTORIAL_CATEGORY_FLOURISHING_MOVE = 18

-- Failure reason enum (EOrchardFarmFailReason)
local FR_NOT_FAILED    = 0
local FR_HERO_KILLED   = 1
local FR_CRATES_GONE   = 2
local FR_TEAM_KILLED   = 3

local FAIL_REASONS = {
    [FR_NOT_FAILED]  = "PROBLEM: Tell Ben problem with Orchard Farm fail reasons",
    [FR_HERO_KILLED] = "TEXT_QST_051_FAILED_HERO_KILLED",
    [FR_CRATES_GONE] = "TEXT_QST_051_FAILED_CRATES_STOLEN",
    [FR_TEAM_KILLED] = "TEXT_QST_051_FAILED_TEAM_KILLED",
}

local function ReplaceQuestCards(quest)
    quest:AddQuestCard("OBJECT_QUEST_CARD_PROTECT_FARM", GOOD_QUEST_NAME, false, false)
    quest:AddQuestCard("OBJECT_QUEST_CARD_PROTECT_FARM_EVIL", EVIL_QUEST_NAME, false, false)
end

function Init(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Init()")

    if Quest:IsQuestActive(GOOD_QUEST_NAME) then
        Quest:AddQuestRegion(GOOD_QUEST_NAME, "OrchardFarm")
    else
        Quest:AddQuestRegion(EVIL_QUEST_NAME, "OrchardFarm")
    end

    Quest:SetMasterGameState("OrchardFarmGuardKilled", false)
    Quest:SetMasterGameState("OrchardFarmBanditKilled", false)
    Quest:SetMasterGameState("OFBRCratesStolen", false)
    Quest:SetMasterGameState("OFBR_NoCratesWereStolen", false)

    local commentTimerID = Quest:RegisterTimer()
    Quest:SetTimer(commentTimerID, 0)
    Quest:SetStateInt("CommentTimerID", commentTimerID)

    Quest:SetStateInt("CrateCount", 0)
    Quest:SetStateBool("HeroMetWhisperBeforeFarm", false)
    Quest:SetStateBool("DoneIntroduction", false)
    Quest:SetStateBool("HeroAtWrongEntrance", false)
    Quest:SetStateBool("WhisperSpawned", false)
    Quest:SetStateBool("WhisperInCutscene", false)
    Quest:SetStateBool("MissionSucceeded", false)
    Quest:SetStateInt("MissionFailed", FR_NOT_FAILED)
    Quest:SetStateInt("BanditWavesSpawned", 0)
    Quest:SetStateBool("ShownCombatMultiplierTutorial", false)
    Quest:SetStateBool("ShownCombatFlourishTutorial", false)

    -- Initialize per-team shared state (0 = Guards, 1 = Bandits)
    for teamID = 0, 1 do
        Quest:SetStateInt("Team" .. teamID .. "_MemberCount", 0)
        Quest:SetStateString("Team" .. teamID .. "_CarrierUID", "")
        for s = 0, 5 do
            Quest:SetStateInt("Team" .. teamID .. "_State_" .. s, 0)
        end
    end

    if Quest:IsQuestActive(EVIL_QUEST_NAME) then
        Quest:SetStateInt("HeroTeam", 1)
        Quest:SetStateString("TextSystemScriptCode", "TEXT_QST_051_")
        Quest:SetQuestCardObjective(EVIL_QUEST_NAME, "TEXT_QUEST_PROTECT_FARM_EVIL_OBJECTIVE_01", "", "HeroGuildComplexInside")
        Quest:MiniMapAllowRouteBetweenRegions("OrchardFarm", "GreatwoodLake", false)
        Quest:MiniMapAllowRouteBetweenRegions("OrchardFarm", "GreatwoodEntrance", true)
    elseif Quest:IsQuestActive(GOOD_QUEST_NAME) then
        Quest:SetStateInt("HeroTeam", 0)
        Quest:SetStateString("TextSystemScriptCode", "TEXT_QST_052_")
        Quest:SetQuestCardObjective(GOOD_QUEST_NAME, "TEXT_QUEST_PROTECT_FARM_OBJECTIVE_01", "", "Greatwood")
        Quest:MiniMapAllowRouteBetweenRegions("OrchardFarm", "GreatwoodEntrance", false)
        Quest:MiniMapAllowRouteBetweenRegions("OrchardFarm", "GreatwoodLake", true)
    end
end

function OnPersist(questObject, context)
    Quest = questObject

    local shownMult = Quest:GetStateBool("ShownCombatMultiplierTutorial") or false
    shownMult = Quest:PersistTransferBool(context, "ShownCombatMultiplierTutorial", shownMult)
    Quest:SetStateBool("ShownCombatMultiplierTutorial", shownMult)

    local metWhisper = Quest:GetStateBool("HeroMetWhisperBeforeFarm") or false
    metWhisper = Quest:PersistTransferBool(context, "HeroMetWhisperBeforeFarm", metWhisper)
    Quest:SetStateBool("HeroMetWhisperBeforeFarm", metWhisper)
end

function Main(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Main() starting.")

    -- Bind all entity scripts (paths without .lua)
    Quest:AddEntityBinding("GuardTeamSpawn",         "OrchardFarmRaid/Entities/TeamSpawn")
    Quest:AddEntityBinding("BanditTeamSpawn",        "OrchardFarmRaid/Entities/TeamSpawn")
    Quest:AddEntityBinding("Artefact",               "OrchardFarmRaid/Entities/Artefact")
    Quest:AddEntityBinding("OrchardFarmWhisper",     "OrchardFarmRaid/Entities/OrchardFarmWhisper")
    Quest:AddEntityBinding("GuardTeamMember",        "OrchardFarmRaid/Entities/CrateTeamMember")
    Quest:AddEntityBinding("BanditTeamMember",       "OrchardFarmRaid/Entities/CrateTeamMember")
    Quest:AddEntityBinding("FarmRearEntrance",       "OrchardFarmRaid/Entities/FarmRearEntrance")
    Quest:AddEntityBinding("M_WhisperFarmRaidIntro", "OrchardFarmRaid/Entities/M_WhisperFarmRaidIntro")
    Quest:AddEntityBinding("MK_OFI_GWLL_WHIS2",      "OrchardFarmRaid/Entities/MK_OFI_GWLL_WHIS2")
    Quest:FinalizeEntityBindings()

    if not Quest:IsQuestActive(BARRICADE_QUEST) then
        Quest:ActivateQuest(BARRICADE_QUEST)
    end

    while not Quest:IsRegionLoaded("OrchardFarm") do
        if not Quest:NewScriptFrame() then return end
    end

    if (Quest:GetStateInt("HeroTeam") or 0) == 1 then
        Quest:CreateThread("ProcessGameRulesEvil")
    else
        Quest:CreateThread("ProcessGameRulesGood")
    end

    Quest:CreateThread("DoCutsceneIfRequired")
    Quest:CreateThread("WatchForExternalScriptDeactivation")
end

function DoCutsceneIfRequired(quest)
    local heroTeam = quest:GetStateInt("HeroTeam") or 0
    local spawnName = (heroTeam == 1) and "BanditTeamSpawn" or "GuardTeamSpawn"
    local teamMemberSpawn = quest:GetThingWithScriptName(spawnName)

    while true do
        while not quest:IsRegionLoaded("OrchardFarm") do
            if not quest:NewScriptFrame() then return end
        end

        local hero = quest:GetHero()
        if teamMemberSpawn and hero and quest:IsDistanceBetweenThingsUnder(teamMemberSpawn, hero, 10.0) then
            break
        end

        quest:SetStateBool("HeroAtWrongEntrance", true)

        local mainGates = quest:GetThingWithScriptName("OF_MainGates")
        if mainGates and not mainGates:IsNull() then
            quest:CloseDoor(mainGates)
            quest:SetThingAsUsable(mainGates, false)
        end

        quest:Pause(1.0)
        quest:DisplayGameInfo("TEXT_QST_051_WRONG_ENTRANCE")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame() then return end
        end

        while quest:IsRegionLoaded("OrchardFarm") do
            if not quest:NewScriptFrame() then return end
        end

        quest:SetStateBool("HeroAtWrongEntrance", false)
        if not quest:NewScriptFrame() then return end
    end

    if heroTeam == 1 then
        local bandits = quest:GetAllThingsWithScriptName("BanditTeamMember")
        local guard = quest:GetNearestWithScriptName(teamMemberSpawn, "GuardTeamMember")
        local hero = quest:GetHero()

        local actors = {
            HERO  = hero,
            BAN1  = bandits[1],
            BAN2  = bandits[2],
            GUARD = guard,
        }

        quest:SheatheHeroWeapons()
        if quest:StartCutscene(actors, {}, true) then
            quest:RunCutscene("CS_ORCHARD_EVIL_INTRO", true, false)
            quest:EndCutscene()
        end

        quest:KickOffQuestStartScreen(EVIL_QUEST_NAME, true, false)

        local mainGates = quest:GetThingWithScriptName("OF_MainGates")
        if mainGates and not mainGates:IsNull() then
            quest:OpenDoor(mainGates)
        end
    else
        local mainGates = quest:GetThingWithScriptName("OF_MainGates")
        if mainGates and not mainGates:IsNull() then
            quest:OpenDoor(mainGates)
        end

        local hero = quest:GetHero()
        local actors = {
            HERO = hero,
        }

        if quest:StartCutscene(actors, {}, true) then
            quest:RunCutscene("CS_ORCHARD_GOOD_INTRO", true, false)
            quest:EndCutscene()
        end

        quest:KickOffQuestStartScreen(GOOD_QUEST_NAME, true, false)
    end

    quest:DeactivateQuest(BARRICADE_QUEST, 0)
    quest:Pause(1.0)
    quest:SetStateBool("DoneIntroduction", true)

    local farmhouseDoor = quest:GetThingWithScriptName("OFFarmhouseDoor")
    if farmhouseDoor and not farmhouseDoor:IsNull() then
        quest:SetThingAsUsable(farmhouseDoor, false)
    end
end

local function RunWhisperAppearanceCutscene(quest, whisperThing, frontMacro, backMacro)
    local mkBack = quest:GetThingWithScriptName("MK_OFWB_WHISPER")
    local mkFront = quest:GetThingWithScriptName("MK_OFWF_WHISPER")
    local hero = quest:GetHero()

    local actors = {
        HERO    = hero,
        WHISPER = whisperThing,
    }

    if quest:StartCutscene(actors, {}, true) then
        local distBack = (mkBack and hero) and quest:GetDistanceBetweenThings(mkBack, hero) or 0.0
        local distFront = (mkFront and hero) and quest:GetDistanceBetweenThings(mkFront, hero) or 0.0

        -- Preserves exact C++ branch: if dist(MK_OFWB_WHISPER, hero) >= dist(MK_OFWF_WHISPER, hero) -> backMacro
        if distBack >= distFront then
            quest:RunCutscene(backMacro, true, false)
        else
            quest:RunCutscene(frontMacro, true, false)
        end

        quest:FixMovieSequenceCamera(false)

        if not quest:GetStateBool("ShownCombatFlourishTutorial") then
            if quest:DisplayTutorial(TUTORIAL_CATEGORY_FLOURISHING_MOVE) then
                while not quest:MsgIsTutorialClickedPast() do
                    if not quest:NewScriptFrame() then
                        quest:EndCutscene()
                        return false
                    end
                end
            end
            quest:SetStateBool("ShownCombatFlourishTutorial", true)
        end

        quest:SetStateBool("WhisperInCutscene", false)
        quest:EndCutscene()
    else
        quest:SetStateBool("WhisperInCutscene", false)
    end

    return true
end

function ProcessGameRulesGood(quest)
    while not quest:GetStateBool("DoneIntroduction") do
        if not quest:NewScriptFrame() then return end
    end

    quest:DisplayQuestInfo(true)
    local crateCounterGUI = quest:AddQuestInfoCounter("HUD_QUEST_ICON_SMALL_CRATE", 3, 1.0)

    while true do
        local crateCount = quest:GetStateInt("CrateCount") or 0
        quest:UpdateQuestInfoCounter(crateCounterGUI, crateCount, -1)

        if crateCount == 0 and not quest:GetStateBool("WhisperSpawned") then
            quest:SetStateInt("MissionFailed", FR_CRATES_GONE)
        end

        local hero = quest:GetHero()
        if hero and hero:MsgIsKilledBy("") then
            quest:SetStateInt("MissionFailed", FR_HERO_KILLED)
        end

        if (quest:GetStateInt("BanditWavesSpawned") or 0) > 2 and not quest:GetStateBool("WhisperSpawned") then
            quest:SetStateBool("WhisperSpawned", true)
            quest:SetStateBool("WhisperInCutscene", true)
            quest:SetQuestCardObjective(GOOD_QUEST_NAME, "TEXT_QUEST_PROTECT_FARM_OBJECTIVE_02", "", "Greatwood")
            quest:RemoveQuestInfoElement(crateCounterGUI)

            local banditSpawn = quest:GetThingWithScriptName("BanditTeamSpawn")
            if banditSpawn and not banditSpawn:IsNull() then
                local whisper = quest:CreateCreature("CREATURE_RIVAL_HERO_WHISPER_ORCHARD_FARM", banditSpawn:GetPos(), "OrchardFarmWhisper")
                if whisper and not whisper:IsNull() then
                    quest:EntityAttachToScript(whisper, QUEST_NAME)
                    quest:MiniMapAddMarker(whisper, "HUD_ORB_RED_SMALL")
                    if not RunWhisperAppearanceCutscene(quest, whisper, "CS_ORCHARD_GOOD_WHISPER_FRONT", "CS_ORCHARD_GOOD_WHISPER_BACK") then
                        return
                    end
                end
            end
        end

        local heroCheck = quest:GetHero()
        if heroCheck and heroCheck:MsgIsKilledBy("") then
            quest:SetStateInt("MissionFailed", FR_HERO_KILLED)
        end

        if quest:GetStateBool("MissionSucceeded") then
            break
        end

        local failReason = quest:GetStateInt("MissionFailed") or FR_NOT_FAILED
        if failReason ~= FR_NOT_FAILED then
            ReplaceQuestCards(quest)
            quest:RemoveQuestInfoElement(crateCounterGUI)
            quest:SetQuestAsFailed(quest:GetActiveQuestName(), true, FAIL_REASONS[failReason], true)
            quest:DeactivateQuestLater(GOOD_QUEST_NAME, 0)
            quest:DeactivateQuestLater(QUEST_NAME, 0)
            return
        end

        if not quest:NewScriptFrame() then return end
    end

    -- Good victory
    quest:GiveHeroExperience(XP_DEFEAT_WHISPER)

    local whisper = quest:GetThingWithScriptName("OrchardFarmWhisper")
    local hero = quest:GetHero()
    local outroActors = {
        HERO    = hero,
        WHISPER = whisper,
    }
    if quest:StartCutscene(outroActors, {}, false) then
        quest:RunCutscene("CS_ORCHARD_GOOD_OUTRO", true, false)
        quest:EndCutscene()
    end

    quest:AddLogbookStoryEntry(STORY_LOG_GOOD)
    quest:GiveHeroMorality(MORALITY_GOOD)

    if not quest:GetMasterGameState("OFBRCratesStolen") then
        quest:SetMasterGameState("OFBR_NoCratesWereStolen", true)
        if not quest:NewScriptFrame() then return end
    end

    quest:SetMasterGameState("OrchardFarmRaidLastCompleted", 2)
    quest:RemoveQuestInfoElement(crateCounterGUI)

    local farmhouseDoor = quest:GetThingWithScriptName("OFFarmhouseDoor")
    if farmhouseDoor and not farmhouseDoor:IsNull() then
        quest:SetThingAsUsable(farmhouseDoor, true)
    end

    quest:SetQuestAsCompleted(quest:GetActiveQuestName(), false, false, false)
    quest:SetQuestAsCompleted(GOOD_QUEST_NAME, true, false, false)
    quest:DeactivateQuestLater(GOOD_QUEST_NAME, 0)
    quest:DeactivateQuestLater(QUEST_NAME, 0)

    while quest:NewScriptFrame() do end
end

function ProcessGameRulesEvil(quest)
    while not quest:GetStateBool("DoneIntroduction") do
        if not quest:NewScriptFrame() then return end
    end

    quest:DisplayQuestInfo(true)
    local crateCounterGUI = quest:AddQuestInfoCounter("HUD_QUEST_ICON_SMALL_CRATE", 3, 1.0)

    while true do
        local crateCount = quest:GetStateInt("CrateCount") or 0
        quest:UpdateQuestInfoCounter(crateCounterGUI, 3 - crateCount, -1)

        if crateCount == 0 and not quest:GetStateBool("WhisperSpawned") then
            quest:SetStateBool("WhisperInCutscene", true)
            quest:SetStateBool("WhisperSpawned", true)
            quest:SetQuestCardObjective(EVIL_QUEST_NAME, "TEXT_QUEST_PROTECT_FARM_EVIL_OBJECTIVE_02", "", "Greatwood")

            local guardSpawn = quest:GetThingWithScriptName("GuardTeamSpawn")
            if guardSpawn and not guardSpawn:IsNull() then
                local whisper = quest:CreateCreature("CREATURE_RIVAL_HERO_WHISPER_ORCHARD_FARM", guardSpawn:GetPos(), "OrchardFarmWhisper")
                quest:RemoveQuestInfoElement(crateCounterGUI)
                if whisper and not whisper:IsNull() then
                    quest:MiniMapAddMarker(whisper, "HUD_ORB_RED_SMALL")
                    quest:EntityAttachToScript(whisper, QUEST_NAME)
                    if not RunWhisperAppearanceCutscene(quest, whisper, "CS_ORCHARD_EVIL_WHISPER_FRONT", "CS_ORCHARD_EVIL_WHISPER_BACK") then
                        return
                    end
                end
            else
                quest:RemoveQuestInfoElement(crateCounterGUI)
            end
        end

        local hero = quest:GetHero()
        if hero and hero:MsgIsKilledBy("") then
            quest:SetStateInt("MissionFailed", FR_HERO_KILLED)
        end

        if quest:GetStateBool("MissionSucceeded") then
            break
        end

        local failReason = quest:GetStateInt("MissionFailed") or FR_NOT_FAILED
        if failReason ~= FR_NOT_FAILED then
            ReplaceQuestCards(quest)
            quest:RemoveQuestInfoElement(crateCounterGUI)
            quest:SetQuestAsFailed(quest:GetActiveQuestName(), true, FAIL_REASONS[failReason], true)
            quest:DeactivateQuestLater(EVIL_QUEST_NAME, 0)
            quest:DeactivateQuestLater(QUEST_NAME, 0)
            return
        end

        if not quest:NewScriptFrame() then return end
    end

    -- Evil victory
    quest:GiveHeroExperience(XP_DEFEAT_WHISPER)

    local whisper = quest:GetThingWithScriptName("OrchardFarmWhisper")
    local hero = quest:GetHero()
    local outroActors = {
        HERO    = hero,
        WHISPER = whisper,
    }
    if quest:StartCutscene(outroActors, {}, false) then
        quest:RunCutscene("CS_ORCHARD_EVIL_OUTRO", true, false)
        quest:EndCutscene()
    end

    quest:AddLogbookStoryEntry(STORY_LOG_EVIL)
    quest:GiveHeroMorality(MORALITY_EVIL)

    quest:SetMasterGameState("OrchardFarmRaidLastCompleted", 1)
    quest:RemoveQuestInfoElement(crateCounterGUI)

    local farmhouseDoor = quest:GetThingWithScriptName("OFFarmhouseDoor")
    if farmhouseDoor and not farmhouseDoor:IsNull() then
        quest:SetThingAsUsable(farmhouseDoor, true)
    end

    quest:SetQuestAsCompleted(quest:GetActiveQuestName(), false, false, false)
    quest:SetQuestAsCompleted(EVIL_QUEST_NAME, true, false, false)
    quest:DeactivateQuestLater(EVIL_QUEST_NAME, 0)
    quest:DeactivateQuestLater(QUEST_NAME, 0)

    while quest:NewScriptFrame() do end
end

function WatchForExternalScriptDeactivation(quest)
    while quest:IsQuestActive(GOOD_QUEST_NAME) or quest:IsQuestActive(EVIL_QUEST_NAME) do
        if not quest:NewScriptFrame() then return end
    end

    ReplaceQuestCards(quest)
    quest:DeactivateQuestLater(QUEST_NAME, 0)
end
