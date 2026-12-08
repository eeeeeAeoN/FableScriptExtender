-- GuildTraining.lua
-- Main quest script for the Guild Training quest (Q_GuildTraining.c)
-- Functional parity port of NScript::CQ_GuildTrainingScript

Quest = nil

local QUEST_NAME = "Q_GuildTraining"

-- Constants from main.def / game defs
local GUI_RaceGold             = 25
local GUI_RearDummySegements   = 40
local GUI_MiddleDummySegements = 60
local GUI_FrontDummySegements  = 80
local GUI_RearDummyWorth       = 9
local GUI_MiddleDummyWorth     = 3
local GUI_FrontDummyWorth      = 1
local GUI_GoldPerBird          = 5
local GUI_BirdGoldBonus        = 20
local GUI_SkillTimer           = 60
local GUI_WillTimer            = 30
local GUI_DepartureBeetles     = 15
local GUI_MeleeBeetles         = 10
local GUI_LampCost             = 50
local GUI_EndGuildXP           = 600
local GUI_WillDummySpinTimer   = 3.0

-- Tutorial Categories (ETutorialCategory)
local TUTORIAL_CATEGORY_TAKING_QUESTS = 30

-- Hero Ability Enums
local HERO_ABILITY_LIGHTNING_SPELL  = 11
local HERO_ABILITY_HEAL_LIFE_SPELL  = 14

-- AI Priority
local SCRIPT_AI_PRIORITY_HIGHEST = 5

--------------------------------------------------------------------------------
-- Helpers
--------------------------------------------------------------------------------
local function SafeWaitFrames(quest, count)
    for _ = 1, count do
        if not quest:NewScriptFrame() then
            return false
        end
    end
    return true
end

local function RemoveAliveThingByName(quest, scriptName)
    local thing = quest:GetThingWithScriptName(scriptName)
    if thing and thing:IsAlive() then
        quest:RemoveThing(thing, false, true)
    end
end

local function RespawnTeenWhisper(quest)
    RemoveAliveThingByName(quest, "MeleeApprentice")
    local marker = quest:GetThingWithScriptName("M_MeleeOpponentStand")
    if marker then
        quest:CreateCreature("CREATURE_RIVAL_HERO_WHISPER_TEEN_APPRENTICE", marker:GetPos(), "MeleeApprentice")
    end
end

local function EnsureEvilApprentice(quest, scriptName, markerName, keepOnUnload)
    local existing = quest:GetThingWithScriptName(scriptName)
    if not existing or not existing:IsAlive() then
        local marker = quest:GetThingWithScriptName(markerName)
        if marker then
            local created = quest:CreateCreature("CREATURE_GUILD_EVIL_APPRENTICE_MALE", marker:GetPos(), scriptName)
            if created and keepOnUnload then
                created:SetToKillOnLevelUnload(false)
            end
        end
    end
end

local function DeactivateIfActive(quest, questName)
    if quest:IsQuestActive(questName) then
        quest:DeactivateQuestLater(questName, 0)
        return quest:NewScriptFrame()
    end
    return true
end

--------------------------------------------------------------------------------
-- Init
--------------------------------------------------------------------------------
function Init(questObject)
    Quest = questObject
    Quest:Log("GuildTraining: Init() started.")

    Quest:SetStateInt("GameState", 0)
    Quest:SetStateInt("HeroWarnings", 0)
    Quest:SetStateBool("DomeCutsceneStart", false)
    Quest:SetStateBool("StartedTesting", false)
    Quest:SetStateBool("StartedMeleeTesting", false)
    Quest:SetStateBool("FightFinished", false)
    Quest:SetStateBool("DisplayBirdKilledMessage", false)
    Quest:SetStateInt("CurrentBirdsKilled", 0)

    local willHelpTimer = Quest:RegisterTimer()
    Quest:SetStateInt("WillHelpTimer", willHelpTimer)
    Quest:SetTimer(willHelpTimer, 0)

    GossipSetup(Quest)

    Quest:Log("GuildTraining: Init() completed.")
end

--------------------------------------------------------------------------------
-- OnPersist
--------------------------------------------------------------------------------
function OnPersist(questObject, context)
    local gs = questObject:GetStateInt("GameState") or 0
    gs = questObject:PersistTransferInt(context, "GameState", gs)
    questObject:SetStateInt("GameState", gs)

    local cbk = questObject:GetStateInt("CurrentBirdsKilled") or 0
    cbk = questObject:PersistTransferInt(context, "CurrentBirdsKilled", cbk)
    questObject:SetStateInt("CurrentBirdsKilled", cbk)
end

--------------------------------------------------------------------------------
-- GossipSetup
--------------------------------------------------------------------------------
function GossipSetup(quest)
    quest:Log("GuildTraining: GossipSetup() started.")

    local categories = {
        { name = "Sweet Kid",        line = "TEXT_AI_GOSSIP_SWEET_KID" },
        { name = "Young Apprentice", line = "TEXT_AI_GOSSIP_YOUNG_APPRENTICE" },
        { name = "Young Annoyance",  line = "TEXT_AI_GOSSIP_YOUNG_ANNOYANCE" },
        { name = "Wannabe Hero",     line = "TEXT_AI_GOSSIP_WANNABE_HERO" },
        { name = "Complete Melee",   line = "TEXT_AI_GOSSIP_MELEE_COMPLETE" },
        { name = "Complete Skill",   line = "TEXT_AI_GOSSIP_SKILL_COMPLETE" },
        { name = "Complete Will",    line = "TEXT_AI_GOSSIP_WILL_COMPLETE" },
    }

    for _, cat in ipairs(categories) do
        quest:AddRumourCategory(cat.name)
        quest:AddNewRumourToCategory(cat.name, cat.line)
        quest:AddGossipVillage(cat.name, "VILLAGE_GUILD_COMPLEX_INSIDE")
        quest:AddGossipFactionToCategory(cat.name, "FACTION_GUILD_SERVANTS")
        quest:AddGossipFactionToCategory(cat.name, "FACTION_VILLAGERS")
        quest:AddGossipFactionToCategory(cat.name, "FACTION_GUILD_APPRENTICES_GOOD")
    end

    quest:Log("GuildTraining: GossipSetup() completed.")
end

--------------------------------------------------------------------------------
-- Main Entry Point
--------------------------------------------------------------------------------
function Main(questObject)
    Quest = questObject
    Quest:Log("GuildTraining: Main() started.")

    local hero = Quest:GetHero()
    local currentGameState = Quest:GetStateInt("GameState") or 0

    if currentGameState == 0 then
        Quest:RemoveAllHeroWeapons()
        local arrivalHSP = Quest:GetThingWithScriptName("GuildArrivalHSP")
        if arrivalHSP then
            Quest:EntityTeleportToThing(hero, arrivalHSP)
        end

        while not Quest:IsLevelLoaded("LookoutPoint") do
            if not Quest:NewScriptFrame() then return end
        end

        Quest:GiveHeroQuestCardDirectly("OBJECT_QUEST_CARD_TRAINING_MELEE", QUEST_NAME, false)
        if not Quest:NewScriptFrame() then return end

        Quest:KickOffQuestStartScreen(QUEST_NAME, false, true)

        RunArrivalCutscene(Quest)
        if Quest:IsActiveThreadTerminating() then return end

        Quest:FadeScreenOut(0.5, 0.0)
        if not Quest:NewScriptFrame() then return end
    end

    local trainingHSP = Quest:GetThingWithScriptName("GuildTrainingHSP")
    if trainingHSP then
        Quest:EntityTeleportToThing(hero, trainingHSP)
    end

    while not Quest:IsLevelLoaded("HeroGuildComplex") do
        if not Quest:NewScriptFrame() then return end
    end

    Quest:SetAllowScreenFadingOnNextRegionChange(true)
    Quest:SetRegionTextDisplayAsActive(true)

    local entityBindings = {
        { "AppleGirl",           "GuildTraining/Entities/AppleGirl" },
        { "ApprenticeSpeedTest", "GuildTraining/Entities/ApprenticeSpeedTest" },
        { "SpeedFriend",         "GuildTraining/Entities/SpeedFriend" },
        { "RaceMarker",          "GuildTraining/Entities/RaceMarker" },
        { "MeleeApprentice",     "GuildTraining/Entities/MeleeApprentice" },
        { "CombatApprentice",    "GuildTraining/Entities/CombatApprentice" },
        { "SkillApprentice",     "GuildTraining/Entities/SkillApprentice" },
        { "WillApprentice",      "GuildTraining/Entities/WillApprentice" },
        { "HeroBed",             "GuildTraining/Entities/HeroBed" },
        { "SkillTarget",         "GuildTraining/Entities/SkillTarget" },
        { "WillDummy",           "GuildTraining/Entities/WillDummy" },
        { "BirdKiller",          "GuildTraining/Entities/BirdKiller" },
        { "KillBird",            "GuildTraining/Entities/KillBird" },
        { "PreMeleeMaze",        "GuildTraining/Entities/PreMeleeMaze" },
    }
    for _, binding in ipairs(entityBindings) do
        Quest:AddEntityBinding(binding[1], binding[2])
    end
    Quest:FinalizeEntityBindings()

    Quest:SetHeroGuideToShowQuestCardsWhenSpokenTo(false)
    Quest:SetWeaponOutCrimeEnabled(false)
    Quest:SetGuardsIgnoreCrimes(true)

    local village = Quest:GetNearestWithDefName(hero, "VILLAGE_GUILD_COMPLEX_INSIDE")
    if village then
        Quest:EnableGuards(village, false)
    end

    Quest:CreateThread("RunTutorials")
    Quest:CreateThread("CheckFriendlyAttacks")
    Quest:CreateThread("KeepTabsOnWhisper")
    Quest:CreateThread("WatchForSparrowKilled")
    Quest:CreateThread("KeepBookcaseExitRemoved")

    while not Quest:IsActiveThreadTerminating() do
        if not Quest:NewScriptFrame() then break end
    end

    Quest:Log("GuildTraining: Main() exiting.")
end

--------------------------------------------------------------------------------
-- Cutscene Helpers
--------------------------------------------------------------------------------
function RunArrivalCutscene(quest)
    quest:Log("GuildTraining: RunArrivalCutscene() started.")
    local hero = quest:GetHero()

    quest:SetTimeOfDay(19.0)
    if not quest:NewScriptFrame() then return end

    local mazeMarker = quest:GetThingWithScriptName("MK_GTA_MAZE1")
    local maze = nil
    if mazeMarker then
        maze = quest:CreateCreature("CREATURE_RIVAL_HERO_MAZE_CUTSCENE", mazeMarker:GetPos(), "CutsceneMaze")
    end

    if quest:StartCutscene({ MAZE = maze, HERO = hero }, nil, true) then
        quest:RunCutscene("CS_GUILD_ARRIVE", true, false)
        quest:FixMovieSequenceCamera(false)
        quest:FadeScreenOut(0.5, 0.0)
        quest:SetAllowScreenFadingOnNextRegionChange(false)
        quest:SetRegionTextDisplayAsActive(false)
        quest:EndCutscene()
    end

    if maze and maze:IsAlive() then
        quest:RemoveThing(maze, false, true)
    end
    quest:Log("GuildTraining: RunArrivalCutscene() ended.")
end

function RunCeremonyCutscene(quest)
    quest:Log("GuildTraining: RunCeremonyCutscene() started.")
    local hero = quest:GetHero()

    while not quest:IsLevelLoaded("FrescoDome") do
        if not quest:NewScriptFrame() then return end
    end

    local whisMarker = quest:GetThingWithScriptName("MK_GTC_WHISSTART")
    local whisper = nil
    if whisMarker then
        whisper = quest:CreateCreature("CREATURE_RIVAL_HERO_WHISPER_APPRENTICE", whisMarker:GetPos(), "Whisper")
        if whisper then
            quest:EntitySetInFaction(whisper, "FACTION_HERO")
        end
    end

    local gmMarker = quest:GetThingWithScriptName("MK_GTC_GMSTART")
    local gm = nil
    if gmMarker then
        gm = quest:CreateCreature("CREATURE_GUILDKEEPER", gmMarker:GetPos(), "GM")
    end

    quest:PlayCutscene("CS_GUILD_CEREMONY", { HERO = hero, WHIS = whisper, GM = gm }, nil, nil, true)

    if gm and gm:IsAlive() then
        quest:RemoveThing(gm, false, true)
    end
    if whisper and whisper:IsAlive() then
        quest:RemoveThing(whisper, false, true)
    end

    quest:Log("GuildTraining: RunCeremonyCutscene() ended.")
end

function RunSaveXPCutscene(quest)
    quest:Log("GuildTraining: RunSaveXPCutscene() started.")
    local hero = quest:GetHero()
    local gm = quest:GetThingWithScriptName("TheRealGuildmaster")

    quest:PlayCutscene("CS_GUILD_SAVEXP", { GM = gm, HERO = hero }, nil, nil, true)
    quest:Log("GuildTraining: RunSaveXPCutscene() ended.")
end

function RunSaveXPCutscene2(quest)
    quest:Log("GuildTraining: RunSaveXPCutscene2() started.")
    local hero = quest:GetHero()
    local gm = quest:GetThingWithScriptName("TheRealGuildmaster")

    quest:PlayCutscene("CS_GUILD_SAVEXP2", { GM = gm, HERO = hero }, nil, nil, true)
    quest:Log("GuildTraining: RunSaveXPCutscene2() ended.")
end

--------------------------------------------------------------------------------
-- RunTutorials
--------------------------------------------------------------------------------
function RunTutorials(quest)
    quest = quest or Quest
    quest:Log("GuildTraining: RunTutorials() started.")
    local hero = quest:GetHero()

    local bookcase = quest:GetThingWithScriptName("SecretBookcase")
    local bookExit = nil
    if bookcase then
        bookExit = quest:GetNearestWithDefName(bookcase, "REGION_EXIT_POINT")
        if bookExit then
            quest:SetRegionExitAsActive(bookExit, false)
        end
    end

    quest:SetExperienceSpendingAsEnabled(false)
    quest:SetHeroSleepingAsEnabled(false)

    local frontDoors = quest:GetThingWithScriptName("GuildDoors")
    local realGM = quest:GetThingWithScriptName("TheRealGuildmaster")
    if realGM then
        quest:MiniMapAddMarker(realGM, "HUD_ORB_QUEST_CORE")
    end

    local leftoverQuests = {
        "Q_GuildTrainingWoodsDeparture",
        "Q_GuildTrainingWoodsMelee",
        "Q_GuildTrainingWoodsWill",
        "Q_GuildTrainingDeparture",
        "Q_GuildTrainingMelee",
        "Q_GuildTrainingSkill",
    }
    for _, qname in ipairs(leftoverQuests) do
        if not DeactivateIfActive(quest, qname) then return end
    end

    -- GameState 0 -> 1
    if (quest:GetStateInt("GameState") or 0) == 0 then
        if frontDoors then
            quest:SetThingAsUsable(frontDoors, false)
            quest:SetThingPersistent(frontDoors, true)
        end
        if quest:IsObjectInHeroPossession("OBJECT_GUILD_SEAL_1") then
            quest:TakeObjectFromHero("OBJECT_GUILD_SEAL_1")
        end
        quest:SetStateInt("GameState", 1)
    end

    local tpMarker = quest:GetThingWithScriptName("HERO_GUILD_TELEPORT_MARKER")
    if tpMarker then
        quest:SetTeleporterAsActive(tpMarker, false)
    end

    RemoveAliveThingByName(quest, "MeleeOpponent")

    -- GameState == 1: Childhood / Pre-Melee
    if (quest:GetStateInt("GameState") or 0) == 1 then
        quest:SetMasterGameState("ScorpionsDestroyed", false)
        quest:SetMasterGameState("ScorpionsDestroyedCutscenePlayed", false)
        quest:SetMasterGameState("SkillTrainingStarted", false)

        local preMeleeDummy = quest:GetThingWithScriptName("PreMeleeDummy")
        if not preMeleeDummy or not preMeleeDummy:IsAlive() then
            local dummyMarker = quest:GetThingWithScriptName("PreMeleeDummyMarker")
            if dummyMarker then
                local dummy = quest:CreateObject("OBJECT_STRAW_DUMMY_01", dummyMarker:GetPos(), "PreMeleeDummy")
                if dummy then
                    quest:EntitySetFacingAngle(dummy, dummyMarker:GetAngleXY(), true)
                end
            end
        end

        RemoveAliveThingByName(quest, "MeleeApprentice")
        RemoveAliveThingByName(quest, "CombatApprentice")
        RemoveAliveThingByName(quest, "SkillApprentice")
        RemoveAliveThingByName(quest, "WillApprentice")
        RemoveAliveThingByName(quest, "BirdKiller")

        if quest:IsObjectInHeroPossession("OBJECT_HERO_STICK") then
            quest:TakeObjectFromHero("OBJECT_HERO_STICK")
        end

        quest:SetCategoryActivity("Sweet Kid", true)
        quest:ActivateQuest("Q_GuildTrainingPreMelee")
        quest:SetQuestAsPersistent("Q_GuildTrainingPreMelee", false)
        if not quest:NewScriptFrame() then return end

        local appleMarkers = quest:GetAllThingsWithScriptName("AppleMarker")
        if appleMarkers then
            for _, marker in ipairs(appleMarkers) do
                if marker then
                    local apple = quest:CreateObject("OBJECT_APPLE_RED_01", marker:GetPos(), "")
                    if apple then
                        quest:SetThingPersistent(apple, true)
                    end
                    quest:RemoveThing(marker, false, true)
                end
            end
        end

        while quest:IsQuestActive("Q_GuildTrainingPreMelee") do
            if not quest:NewScriptFrame() then return end
        end

        if quest:IsQuestActive("Q_GuildTrainingWoodsMelee") then
            quest:DeactivateQuestLater("Q_GuildTrainingWoodsMelee", 0)
        end

        quest:SetCategoryActivity("Sweet Kid", false)
        quest:SetStateInt("GameState", 3)
        quest:GiveHeroGold(50)
    else
        RemoveAliveThingByName(quest, "PreMeleeDummy")
        RemoveAliveThingByName(quest, "PreMeleeWhisper")
    end

    -- GameState == 3: Teenager / Melee
    if (quest:GetStateInt("GameState") or 0) == 3 then
        if quest:IsObjectInHeroPossession("OBJECT_IRON_LONGSWORD") then
            quest:TakeObjectFromHero("OBJECT_IRON_LONGSWORD")
        end
        if quest:IsObjectInHeroPossession("OBJECT_IRON_KATANA") then
            quest:TakeObjectFromHero("OBJECT_IRON_KATANA")
        end

        quest:SetMasterGameState("SkillTrainingStarted", false)

        RemoveAliveThingByName(quest, "PreMeleeDummy")
        RemoveAliveThingByName(quest, "PreMeleeWhisper")
        RemoveAliveThingByName(quest, "MeleeApprentice")
        RemoveAliveThingByName(quest, "CombatApprentice")
        RemoveAliveThingByName(quest, "SkillApprentice")
        RemoveAliveThingByName(quest, "WillApprentice")
        RemoveAliveThingByName(quest, "BirdKiller")

        quest:SetCategoryActivity("Wannabe Hero", true)
        quest:SetCategoryActivity("Young Apprentice", true)
        quest:SetCategoryActivity("Young Annoyance", true)

        quest:TurnCreatureInto(hero, "CREATURE_HERO")

        quest:GiveHeroExpression("EXPRESSION_FART", -1, true)
        quest:GiveHeroExpression("EXPRESSION_BELCH", -1, true)
        quest:GiveHeroExpression("EXPRESSION_GIGGLE", -1, true)
        quest:GiveHeroExpression("EXPRESSION_FLIRT", -1, true)
        quest:GiveHeroExpression("EXPRESSION_COSSACK", -1, true)

        if not quest:IsXbox() then
            quest:GiveHeroObject("OBJECT_TATTOO_CARD_CHEST_CUSTOM_01", 1, true)
            quest:GiveHeroObject("OBJECT_TATTOO_CARD_BACK_CUSTOM_01", 1, true)
            quest:GiveHeroObject("OBJECT_TATTOO_CARD_ARMS_CUSTOM_01", 1, true)
            quest:GiveHeroObject("OBJECT_TATTOO_CARD_LEGS_CUSTOM_01", 1, true)
            quest:GiveHeroObject("OBJECT_TATTOO_CARD_FACE_CUSTOM_01", 1, true)
        end

        quest:EntitySetAsOpinionSourceByString(hero, "OPINION_SOURCE_HERO_AS_APPRENTICE")
        quest:SetHeroAsTeenager(true)
        quest:SetHeroAsApprentice(true)
        quest:GiveHeroAbility(HERO_ABILITY_LIGHTNING_SPELL, false)

        quest:ActivateQuest("Q_GuildTrainingMelee")
        quest:SetQuestAsPersistent("Q_GuildTrainingMelee", false)
        if not quest:NewScriptFrame() then return end

        while quest:IsQuestActive("Q_GuildTrainingMelee") do
            if not quest:NewScriptFrame() then return end
        end

        quest:RemoveQuestCardFromGuild(QUEST_NAME)
        quest:SetCategoryActivity("Complete Melee", true)
        quest:SetStateInt("GameState", 5)
    else
        EnsureEvilApprentice(quest, "CombatApprentice", "CombatApprenticeMarker", true)
    end

    -- GameState == 5: Skill Training
    if (quest:GetStateInt("GameState") or 0) == 5 then
        if quest:IsObjectInHeroPossession("OBJECT_YEW_LONGBOW") then
            quest:TakeObjectFromHero("OBJECT_YEW_LONGBOW")
        end
        if quest:IsObjectInHeroPossession("OBJECT_YEW_CROSSBOW") then
            quest:TakeObjectFromHero("OBJECT_YEW_CROSSBOW")
        end

        quest:SetMasterGameState("SkillTrainingStarted", false)
        quest:SetMasterGameState("MovingDummiesNeeded", false)

        RespawnTeenWhisper(quest)

        RemoveAliveThingByName(quest, "SkillApprentice")
        RemoveAliveThingByName(quest, "WillApprentice")
        RemoveAliveThingByName(quest, "BirdKiller")

        quest:ActivateQuest("Q_GuildTrainingSkill")
        quest:SetQuestAsPersistent("Q_GuildTrainingSkill", false)
        if not quest:NewScriptFrame() then return end

        while quest:IsQuestActive("Q_GuildTrainingSkill") do
            if not quest:NewScriptFrame() then return end
        end

        quest:SetCategoryActivity("Complete Skill", true)
        quest:SetStateInt("GameState", 7)
    else
        quest:SetMasterGameState("SkillTrainingStarted", true)
        quest:SetMasterGameState("MovingDummiesNeeded", true)
        EnsureEvilApprentice(quest, "SkillApprentice", "SkillApprenticeMarker", true)
        EnsureEvilApprentice(quest, "BirdKiller", "BirdKillerMarker", false)
    end

    -- GameState == 7: Will Training
    if (quest:GetStateInt("GameState") or 0) == 7 then
        quest:GiveHeroAbility(HERO_ABILITY_LIGHTNING_SPELL, false)
        RespawnTeenWhisper(quest)

        quest:ActivateQuest("Q_GuildTrainingWill")
        if not quest:NewScriptFrame() then return end

        while quest:IsQuestActive("Q_GuildTrainingWill") do
            if not quest:NewScriptFrame() then return end
        end

        quest:SetCategoryActivity("Complete Will", true)
        quest:SetStateInt("GameState", 9)
    else
        EnsureEvilApprentice(quest, "WillApprentice", "WillApprenticeMarker", true)
    end

    -- Departure & Graduation Ceremony
    RemoveAliveThingByName(quest, "MeleeApprentice")
    local meleeAppMarker = quest:GetThingWithScriptName("MeleeApprenticeMarker")
    if meleeAppMarker then
        quest:CreateCreature("CREATURE_RIVAL_HERO_WHISPER_APPRENTICE", meleeAppMarker:GetPos(), "MeleeApprentice")
    end

    quest:ActivateQuest("Q_GuildTrainingDeparture")
    if not quest:NewScriptFrame() then return end

    while quest:IsQuestActive("Q_GuildTrainingDeparture") do
        if not quest:NewScriptFrame() then return end
    end

    quest:SetQuestCardObjective(QUEST_NAME, "TEXT_QUEST_GUILD_TRAINING_OBJECTIVE_13", "HeroGuildComplexInside", "")

    while not quest:IsLevelLoaded("HeroGuildComplex") do
        if not quest:NewScriptFrame() then return end
    end

    local gm = quest:GetThingWithScriptName("TheRealGuildmaster")
    quest:PlayCutscene("CS_GUILD_DEPARTURE_EXIT_WOODS", { HERO = hero, GM = gm }, nil, nil, true)

    local frescoHSP = quest:GetThingWithScriptName("FrescoDomeHSP")
    if frescoHSP then
        quest:EntityTeleportToThing(hero, frescoHSP)
    end

    quest:SetStateBool("DomeCutsceneStart", true)
    RunCeremonyCutscene(quest)
    if quest:IsActiveThreadTerminating() then return end

    quest:GiveHeroObject("OBJECT_GUILD_SEAL_1", -1, true)
    quest:SetStateBool("DomeCutsceneStart", false)

    local insideHSP = quest:GetThingWithScriptName("HeroGuildComplexInsideHSP")
    if insideHSP then
        quest:EntityTeleportToThing(hero, insideHSP)
    end

    while not quest:IsLevelLoaded("HeroGuildComplex") do
        if not quest:NewScriptFrame() then return end
    end

    quest:FadeScreenOut(0.5, 0.0)
    if bookcase then
        quest:OpenDoor(bookcase)
        quest:SetThingPersistent(bookcase, true)
    end
    if bookExit then
        quest:SetRegionExitAsActive(bookExit, true)
    end

    quest:GiveHeroExperience(GUI_EndGuildXP)

    quest:GiveHeroObject("OBJECT_HERO_BOOTS", 1, true)
    quest:GiveHeroObject("OBJECT_HERO_TROUSERS", 1, true)
    quest:GiveHeroObject("OBJECT_HERO_SHIRT", 1, true)
    quest:GiveHeroObject("OBJECT_HERO_GLOVES", 1, true)
    if not quest:NewScriptFrame() then return end

    quest:SetHeroAsWearing("OBJECT_HERO_BOOTS")
    quest:SetHeroAsWearing("OBJECT_HERO_TROUSERS")
    quest:SetHeroAsWearing("OBJECT_HERO_SHIRT")
    quest:SetHeroAsWearing("OBJECT_HERO_GLOVES")

    RemoveAliveThingByName(quest, "SkillApprentice")
    RemoveAliveThingByName(quest, "WillApprentice")
    RemoveAliveThingByName(quest, "MeleeApprentice")
    RemoveAliveThingByName(quest, "CombatApprentice")
    RemoveAliveThingByName(quest, "BirdKiller")

    RunSaveXPCutscene(quest)
    if quest:IsActiveThreadTerminating() then return end

    gm = quest:GetThingWithScriptName("TheRealGuildmaster")
    if gm then
        quest:SetIsPushableByHero(gm, false)
    end

    quest:SetQuestCardObjective(QUEST_NAME, "TEXT_QUEST_GUILD_TRAINING_OBJECTIVE_14", "HeroGuildComplexInside", "")

    local guildmasterReminder = quest:RegisterTimer()
    quest:SetTimer(guildmasterReminder, 10)
    while not quest:MsgOnLeavingExperienceSpendingScreen() do
        if quest:GetTimer(guildmasterReminder) <= 0 then
            if gm then
                local reminderConvo = quest:AddNewConversation(gm, false, false)
                quest:AddPersonToConversation(reminderConvo, hero)
                quest:AddLineToConversation(reminderConvo, "TEXT_CS_028_LEAVING_TOUR_45", gm, hero, false)
            end
            quest:SetTimer(guildmasterReminder, 10)
        end
        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(guildmasterReminder)
            return
        end
    end
    quest:DeregisterTimer(guildmasterReminder)

    RunSaveXPCutscene2(quest)
    if quest:IsActiveThreadTerminating() then return end

    quest:FadeScreenOut(0.0, 0.5)

    gm = quest:GetThingWithScriptName("TheRealGuildmaster")
    local gmMarker = quest:GetThingWithScriptName("M_GuildmasterMarker")
    if gm and gmMarker then
        quest:EntityTeleportToThing(gm, gmMarker)
    end

    while not quest:IsHeroControlledByPlayer() do
        if not quest:NewScriptFrame() then return end
    end

    quest:EntityUnsetAsOpinionSource(hero)
    quest:SetHeroAsApprentice(false)

    quest:GiveHeroExpression("EXPRESSION_FOLLOW", -1, true)
    quest:GiveHeroExpression("EXPRESSION_WAIT", -1, true)

    if frontDoors then
        quest:SetThingAsUsable(frontDoors, true)
    end
    quest:SetHeroGuideToShowQuestCardsWhenSpokenTo(true)

    RemoveAliveThingByName(quest, "TheRealGuildmaster")
    RemoveAliveThingByName(quest, "PreMeleeMaze")

    if not SafeWaitFrames(quest, 5) then return end
    quest:FadeScreenIn()
    quest:SetTimeOfDay(10.0)
    quest:SetWeaponOutCrimeEnabled(true)
    quest:SetGuardsIgnoreCrimes(false)

    local village = quest:GetNearestWithDefName(hero, "VILLAGE_GUILD_COMPLEX_INSIDE")
    if village then
        quest:EnableGuards(village, true)
    end
    quest:SetHeroSleepingAsEnabled(true)

    while quest:IsObjectInHeroPossession("OBJECT_APPLE_RED_01") do
        quest:TakeObjectFromHero("OBJECT_APPLE_RED_01")
        if not quest:NewScriptFrame() then return end
    end

    local allApples = quest:GetAllThingsWithDefName("OBJECT_APPLE_RED_01")
    if allApples then
        for _, apple in ipairs(allApples) do
            if apple and apple:IsAlive() then
                quest:RemoveThing(apple, false, true)
            end
        end
    end

    quest:SetQuestAsCompleted(QUEST_NAME, true, false, false)
    if not SafeWaitFrames(quest, 5) then return end

    quest:AddLogbookTutorialEntry("TEXT_QST_LOG_GUILD_THEGUILD")
    if quest:DisplayTutorial(TUTORIAL_CATEGORY_TAKING_QUESTS) then
        while not quest:MsgIsTutorialClickedPast() do
            if not quest:NewScriptFrame() then return end
        end
    end

    local willHelpTimer = quest:GetStateInt("WillHelpTimer")
    if willHelpTimer and willHelpTimer > 0 then
        quest:DeregisterTimer(willHelpTimer)
        quest:SetStateInt("WillHelpTimer", 0)
    end

    quest:DeactivateQuestLater(QUEST_NAME, 0)
    quest:Log("GuildTraining: RunTutorials() completed.")
end

--------------------------------------------------------------------------------
-- CheckFriendlyAttacks
--------------------------------------------------------------------------------
local function ProtectGuildCreatures(quest)
    local allCreatures = quest:GetAllCreaturesExcludingHero()
    if not allCreatures then return end

    for _, creature in ipairs(allCreatures) do
        if creature and creature:IsAlive() then
            local defName = creature:GetDefName()
            if defName ~= "CREATURE_BIRD_GUILD_SPARROW"
                and defName ~= "CREATURE_RIVAL_HERO_WHISPER_APPRENTICE"
                and defName ~= "CREATURE_RIVAL_HERO_WHISPER_TEEN_APPRENTICE"
                and defName ~= "CREATURE_RIVAL_HERO_MAZE" then
                creature:SetFriendsWithEverythingFlag(true)
                quest:EntitySetAsKillable(creature, false, true)
            end
        end
    end
end

function CheckFriendlyAttacks(quest)
    quest = quest or Quest
    quest:Log("GuildTraining: CheckFriendlyAttacks() started.")
    local hero = quest:GetHero()

    ProtectGuildCreatures(quest)

    while not quest:IsActiveThreadTerminating() do
        if not quest:IsLevelLoaded("HeroGuildComplex") then
            while not quest:IsLevelLoaded("HeroGuildComplex") do
                if not quest:NewScriptFrame() then return end
            end
            ProtectGuildCreatures(quest)
        end

        local hitFriend = hero:MsgHitFriendWithBareHands()
            or hero:MsgHitFriendWithMeleeWeapon()
            or hero:MsgHitFriendWithRangedWeapon()

        local shouldWarn = false
        if hitFriend and quest:IsLevelLoaded("HeroGuildComplex") then
            local maze = quest:GetThingWithScriptName("PreMeleeMaze")
            local hitMazeDirectly = maze and maze:MsgIsHitBy("SCRIPT_NAME_HERO")
            local hitMazeWithNonHealSpell = maze
                and maze:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not maze:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO")

            if not hitMazeDirectly and not hitMazeWithNonHealSpell then
                shouldWarn = true
            end
        end

        if shouldWarn then
            local warnings = quest:GetStateInt("HeroWarnings") or 0
            if warnings >= 3 then
                quest:SetMasterGameState("GuildWarningOccuring", true)
                if not (quest:GetMasterGameState("SkillTestOccuring") or quest:GetMasterGameState("WillTestOccuring")) then
                    local maze = quest:GetThingWithScriptName("PreMeleeMaze")
                    if quest:StartCutscene({ HERO = hero, MAZE = maze }, nil, false) then
                        local conv = quest:AddNewConversation(hero, false, false)
                        quest:AddLineToConversation(conv, "TEXT_QST_028_GUILD_SEAL_FOURTH_WARNING", hero, hero, false)
                        quest:Pause(2.0)
                        quest:FixMovieSequenceCamera(true)
                        quest:RunCutscene("CS_GUILD_BADHERO", true, false)
                        quest:FixMovieSequenceCamera(false)
                        quest:EndCutscene()
                    end
                else
                    while quest:GetMasterGameState("SkillTestOccuring") or quest:GetMasterGameState("WillTestOccuring") do
                        if not quest:NewScriptFrame() then
                            quest:SetMasterGameState("GuildWarningOccuring", false)
                            return
                        end
                    end
                end
                quest:SetStateInt("HeroWarnings", 0)
                quest:SetMasterGameState("GuildWarningOccuring", false)
            else
                local conv = quest:AddNewConversation(hero, false, false)
                if warnings == 0 then
                    quest:AddLineToConversation(conv, "TEXT_QST_028_GUILD_SEAL_FIRST_WARNING", hero, hero, false)
                elseif warnings == 1 then
                    quest:AddLineToConversation(conv, "TEXT_QST_028_GUILD_SEAL_SECOND_WARNING", hero, hero, false)
                elseif warnings == 2 then
                    quest:AddLineToConversation(conv, "TEXT_QST_028_GUILD_SEAL_THIRD_WARNING", hero, hero, false)
                end
                quest:SetStateInt("HeroWarnings", warnings + 1)
            end
        end

        if not quest:NewScriptFrame() then break end
    end
end

--------------------------------------------------------------------------------
-- KeepBookcaseExitRemoved
--------------------------------------------------------------------------------
function KeepBookcaseExitRemoved(quest)
    quest = quest or Quest
    quest:Log("GuildTraining: KeepBookcaseExitRemoved() started.")

    local bookcase = quest:GetThingWithScriptName("SecretBookcase")
    local bookExit = nil
    if bookcase then
        bookExit = quest:GetNearestWithDefName(bookcase, "REGION_EXIT_POINT")
    end

    while (quest:GetStateInt("GameState") or 0) ~= 9 do
        while quest:IsLevelLoaded("HeroGuildComplex") do
            if not quest:NewScriptFrame() then return end
        end
        while not quest:IsLevelLoaded("HeroGuildComplex") do
            if not quest:NewScriptFrame() then return end
        end
        if (quest:GetStateInt("GameState") or 0) ~= 9 and bookExit then
            quest:SetRegionExitAsActive(bookExit, false)
        end
    end
end

--------------------------------------------------------------------------------
-- KeepTabsOnWhisper
--------------------------------------------------------------------------------
function KeepTabsOnWhisper(quest)
    quest = quest or Quest
    quest:Log("GuildTraining: KeepTabsOnWhisper() started.")

    while not (quest:IsLevelLoaded("GuildWoods") and quest:IsQuestActive("Q_GuildTrainingWoodsWill")) do
        if not quest:NewScriptFrame() then return end
    end

    while quest:IsLevelLoaded("HeroGuildComplex") do
        if not quest:NewScriptFrame() then return end
    end

    if quest:IsQuestActive("Q_GuildTrainingWoodsWill") then
        RemoveAliveThingByName(quest, "MeleeApprentice")

        while quest:IsQuestActive("Q_GuildTrainingWoodsWill") do
            if not quest:NewScriptFrame() then return end
        end

        if not quest:IsQuestActive("Q_GuildTrainingDeparture") then
            if not SafeWaitFrames(quest, 3) then return end
            while not quest:IsLevelLoaded("HeroGuildComplex") do
                if not quest:NewScriptFrame() then return end
            end
            local marker = quest:GetThingWithScriptName("M_MeleeOpponentStand")
            if marker then
                quest:CreateCreature("CREATURE_RIVAL_HERO_WHISPER_TEEN_APPRENTICE", marker:GetPos(), "MeleeApprentice")
            end
        end
    end
end

--------------------------------------------------------------------------------
-- WatchForSparrowKilled
--------------------------------------------------------------------------------
function WatchForSparrowKilled(quest)
    quest = quest or Quest
    quest:Log("GuildTraining: WatchForSparrowKilled() started.")

    while not quest:GetStateBool("DisplayBirdKilledMessage") do
        if not quest:NewScriptFrame() then return end
    end

    quest:DisplayGameInfo("TEXT_QST_028_HERO_KILL_BIRD")
    while not quest:MsgIsGameInfoClickedPast() do
        if not quest:NewScriptFrame() then return end
    end
end
