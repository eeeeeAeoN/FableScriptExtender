-- NewOakValeIntro.lua
-- Main quest script for NewOakValeIntro (Oakvale Childhood Intro)
-- Functional parity port of NScript::CQ_NewOakValeIntroScript (Q_NewOakValeIntro.c)

local QUEST_NAME = "Q_NewOakValeIntro"

-- Constants
local TUTORIAL_CATEGORY_GOLDMARKERS = 19
local MUSIC_SET_OAKVALE = 19
local MUSIC_SET_PRISON = 25
local MUSIC_SET_CUTSCENE_DEAD_DAD = 45
local MUSIC_SET_CUTSCENE_FEET = 46
local MUSIC_SET_CUTSCENE_GUILD_ARRIVAL = 57
local MORALITY_CHANGE_PER_DEED = 0.001 -- OVI_MoralityChangePerDeed from main.def

-- Bad deed identifiers
BD_BARREL_BREAKING      = 0
BD_DERELICTION_OF_DUTY  = 1
BD_VIOLENCE             = 2
BD_TEDDY_TO_BULLY       = 3
BD_CONCEALED_AFFAIR     = 4

-- Dialogue tables from Init
local VillagerSpeechFemaleBad = {
    "TEXT_QST_048_VILLAGER_DONE_BAD_DEEDS_FEMALE_10",
    "TEXT_QST_048_VILLAGER_DONE_BAD_DEEDS_FEMALE_20",
    "TEXT_QST_048_VILLAGER_DONE_BAD_DEEDS_FEMALE_30",
    "TEXT_QST_048_VILLAGER_DONE_BAD_DEEDS_FEMALE_40",
    "TEXT_QST_048_VILLAGER_DONE_BAD_DEEDS_FEMALE_50",
    "TEXT_QST_048_VILLAGER_DONE_BAD_DEEDS_FEMALE_60",
}

local VillagerSpeechMaleBad = {
    "TEXT_QST_048_VILLAGER_DONE_BAD_DEEDS_MALE_10",
    "TEXT_QST_048_VILLAGER_DONE_BAD_DEEDS_MALE_20",
    "TEXT_QST_048_VILLAGER_DONE_BAD_DEEDS_MALE_30",
    "TEXT_QST_048_VILLAGER_DONE_BAD_DEEDS_MALE_40",
    "TEXT_QST_048_VILLAGER_DONE_BAD_DEEDS_MALE_50",
    "TEXT_QST_048_VILLAGER_DONE_BAD_DEEDS_MALE_60",
}

local VillagerSpeechFemaleBoth = {
    "TEXT_QST_048_VILLAGER_DONE_BOTH_DEEDS_FEMALE_10",
    "TEXT_QST_048_VILLAGER_DONE_BOTH_DEEDS_FEMALE_20",
    "TEXT_QST_048_VILLAGER_DONE_BOTH_DEEDS_FEMALE_30",
    "TEXT_QST_048_VILLAGER_DONE_BOTH_DEEDS_FEMALE_40",
}

local VillagerSpeechMaleBoth = {
    "TEXT_QST_048_VILLAGER_DONE_BOTH_DEEDS_MALE_10",
    "TEXT_QST_048_VILLAGER_DONE_BOTH_DEEDS_MALE_20",
    "TEXT_QST_048_VILLAGER_DONE_BOTH_DEEDS_MALE_30",
    "TEXT_QST_048_VILLAGER_DONE_BOTH_DEEDS_MALE_40",
}

local VillagerSpeechFemaleGood = {
    "TEXT_QST_048_VILLAGER_DONE_GOOD_DEEDS_FEMALE_10",
    "TEXT_QST_048_VILLAGER_DONE_GOOD_DEEDS_FEMALE_20",
    "TEXT_QST_048_VILLAGER_DONE_GOOD_DEEDS_FEMALE_30",
    "TEXT_QST_048_VILLAGER_DONE_GOOD_DEEDS_FEMALE_40",
    "TEXT_QST_048_VILLAGER_DONE_GOOD_DEEDS_FEMALE_50",
    "TEXT_QST_048_VILLAGER_DONE_GOOD_DEEDS_FEMALE_60",
}

local VillagerSpeechMaleGood = {
    "TEXT_QST_048_VILLAGER_DONE_GOOD_DEEDS_MALE_10",
    "TEXT_QST_048_VILLAGER_DONE_GOOD_DEEDS_MALE_20",
    "TEXT_QST_048_VILLAGER_DONE_GOOD_DEEDS_MALE_30",
    "TEXT_QST_048_VILLAGER_DONE_GOOD_DEEDS_MALE_40",
    "TEXT_QST_048_VILLAGER_DONE_GOOD_DEEDS_MALE_50",
    "TEXT_QST_048_VILLAGER_DONE_GOOD_DEEDS_MALE_60",
}

local VillagerSpeechFemaleNeither = {
    "TEXT_QST_048_VILLAGER_DONE_NO_DEEDS_FEMALE_10",
    "TEXT_QST_048_VILLAGER_DONE_NO_DEEDS_FEMALE_20",
    "TEXT_QST_048_VILLAGER_DONE_NO_DEEDS_FEMALE_30",
    "TEXT_QST_048_VILLAGER_DONE_NO_DEEDS_FEMALE_40",
    "TEXT_QST_048_VILLAGER_DONE_NO_DEEDS_FEMALE_50",
}

local VillagerSpeechMaleNeither = {
    "TEXT_QST_048_VILLAGER_DONE_NO_DEEDS_MALE_10",
    "TEXT_QST_048_VILLAGER_DONE_NO_DEEDS_MALE_20",
    "TEXT_QST_048_VILLAGER_DONE_NO_DEEDS_MALE_30",
    "TEXT_QST_048_VILLAGER_DONE_NO_DEEDS_MALE_40",
    "TEXT_QST_048_VILLAGER_DONE_NO_DEEDS_MALE_50",
}

function Init(quest)
    quest:Log("NewOakValeIntro: Init() started.")

    quest:SetStateBool("VictimShake", false)
    quest:SetStateBool("AttackOver", false)
    quest:SetStateBool("DadFinishedIntro", false)
    quest:SetStateBool("BullySubdued", false)
    quest:SetStateBool("BullyRanOff", false)
    quest:SetStateBool("VictimReleasedControl", false)
    quest:SetStateBool("HeroAttackedVictim", false)
    quest:SetStateBool("GivenHeroTeddy", false)
    quest:SetStateBool("VictimComplainsAboutLosingTeddy", false)
    quest:SetStateInt("GoodDeedsPerformed", 0)
    quest:SetStateInt("BadDeedsPerformed", 0)
    quest:SetStateInt("GuardsDealtWithBadDeeds", 0)
    quest:SetStateBool("HeroDiscoveredInfidelity", false)
    quest:SetStateBool("BarrelManSpokenToHeroOnReturn", false)
    quest:SetStateBool("InstructionGiven_Barrels", false)
    quest:SetStateBool("ReceiveHug", false)
    quest:SetStateBool("BarrelBrokenPersistent", false)
    quest:SetStateInt("GUIBullyHealthCounter", -999)
    quest:SetStateBool("TeddyRuined", false)
    quest:SetStateBool("GivenTheresaChocs", false)
    quest:SetStateBool("GivenSweets", false)
    quest:SetStateBool("DadFound", false)
    quest:SetStateInt("GUIBarrelCounter", -1)
    quest:SetStateInt("GUIGoodDeedCounter", -1)
    quest:SetStateInt("StopTimeIndex", -1)
    quest:SetStateBool("BarrelBrokenInstantaneous", false)
    quest:SetStateInt("BarrelsBrokenCount", 0)
    quest:SetStateBool("FoundTeddy", false)
    quest:SetStateBool("GuardsSpokenOnce", false)
    quest:SetStateInt("DadPenniesGiven", 0)
    quest:SetStateBool("AffairManEncounterOver", false)
    quest:SetStateBool("HeroAgreedToKeepQuiet", false)
    quest:SetStateBool("HeroSaidHeWouldReportMan", false)
    quest:SetStateBool("GoingForHusband", false)
    quest:SetStateBool("BarrelManLeftHeroInCharge", false)
    quest:SetStateBool("TalkingToWoman", false)
    quest:SetStateBool("SpokeAboutFindingTeddy", false)
    quest:SetStateBool("ReceiveKiss", false)

    for i = 0, 4 do
        quest:SetStateBool("WhichBadDeedsPerformed_" .. i, false)
    end

    local talkTimer = quest:RegisterTimer()
    quest:SetStateInt("TalkIntermittentTimer", talkTimer)
    quest:SetTimer(talkTimer, 0)

    local watchTimer = quest:RegisterTimer()
    quest:SetStateInt("WatchTimer", watchTimer)
    quest:SetTimer(watchTimer, 0)

    quest:Log("NewOakValeIntro: Init() completed.")
end

function OnPersist(quest, context)
    local attackOver = quest:GetStateBool("AttackOver") or false
    attackOver = quest:PersistTransferBool(context, "AttackOver", attackOver)
    quest:SetStateBool("AttackOver", attackOver)
end

function AddGoodDeed(quest)
    local goodDeeds = (quest:GetStateInt("GoodDeedsPerformed") or 0) + 1
    quest:SetStateInt("GoodDeedsPerformed", goodDeeds)
    local badDeeds = quest:GetStateInt("BadDeedsPerformed") or 0

    quest:GiveHeroMorality(MORALITY_CHANGE_PER_DEED)

    if goodDeeds ~= 1 or badDeeds > 0 then
        quest:DisplayGameInfo("TEXT_QST_048_SCRMSG_DID_GOOD_DEED")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame() then return end
        end
    else
        quest:DisplayGameInfo("TEXT_QST_048_SCRMSG_DID_FIRST_GOOD_DEED")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame() then return end
        end
        quest:AddLogbookTutorialEntry("TEXT_QST_LOG_BASICS_MAP")
    end

    if quest:GetHeroGold() < 3 and not quest:GetStateBool("GivenSweets") then
        local activeQuestName = quest:GetActiveQuestName()
        quest:SetQuestCardObjective(activeQuestName, "TEXT_QUEST_OAKVALE_INTRO_OBJECTIVE_02", "", "")
    end

    local guiGoodDeedCounter = quest:GetStateInt("GUIGoodDeedCounter") or -1
    if guiGoodDeedCounter >= 0 then
        quest:UpdateQuestInfoCounter(guiGoodDeedCounter, goodDeeds, -1)
    end
end

function AddBadDeed(quest, whichDeed)
    local badDeeds = (quest:GetStateInt("BadDeedsPerformed") or 0) + 1
    quest:SetStateInt("BadDeedsPerformed", badDeeds)
    local goodDeeds = quest:GetStateInt("GoodDeedsPerformed") or 0

    quest:GiveHeroMorality(-MORALITY_CHANGE_PER_DEED)

    local alreadyDone = quest:GetStateBool("WhichBadDeedsPerformed_" .. whichDeed) or false

    if badDeeds == 1 and goodDeeds == 0 then
        quest:DisplayGameInfo("TEXT_QST_048_SCRMSG_DID_FIRST_BAD_DEED")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame() then return end
        end
        quest:AddLogbookTutorialEntry("TEXT_QST_LOG_BASICS_MAP")
        quest:SetStateBool("WhichBadDeedsPerformed_" .. whichDeed, true)
        return
    end

    if not alreadyDone then
        quest:DisplayGameInfo("TEXT_QST_048_SCRMSG_DID_BAD_DEED")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame() then return end
        end
        quest:SetStateBool("WhichBadDeedsPerformed_" .. whichDeed, true)
    end
end

function AttackStuff(quest)
    quest:Log("NewOakValeIntro: AttackStuff() started.")
    quest:ActivateQuest("Q__OakValeIntro_PostAttack")
    quest:DeactivateQuest("Q_NewOakValeIntro_PreAttack", 0)
    quest:SetTimeOfDay(23.0)
    quest:TransitionToTheme("ENVIRONMENT_OV_POSTATTACK", 0.0)

    local activeQuestName = quest:GetActiveQuestName()
    quest:SetQuestCardObjective(activeQuestName, "TEXT_QUEST_OAKVALE_INTRO_OBJECTIVE_06", "", "")
    quest:Log("NewOakValeIntro: AttackStuff() completed.")
end

function PostAttackStuff(quest)
    quest:Log("NewOakValeIntro: PostAttackStuff() started.")

    -- Wait for M_PostAttackStart to be valid/spawned
    local postAttackStart = quest:GetThingWithScriptName("M_PostAttackStart")
    while not postAttackStart do
        if not quest:NewScriptFrame() then return end
        postAttackStart = quest:GetThingWithScriptName("M_PostAttackStart")
    end

    quest:CacheMusicSet(MUSIC_SET_CUTSCENE_DEAD_DAD)

    local hero = quest:GetHero()
    if hero and postAttackStart then
        quest:EntityTeleportToThing(hero, postAttackStart)
    end

    local village = quest:GetThingWithScriptName("V_OakVale")
    if village then
        quest:SetVillageLimbo(village, true)
    end

    quest:DisplayMoneyBag(false)
    quest:TakeObjectFromHero("OBJECT_TEDDY_BEAR_UNGIVEABLE")
    quest:AddLogbookStoryEntry(20)

    if not quest:NewScriptFrame() then return end

    quest:CameraResetToViewBehindHero(0.0)
    quest:CameraDefault()
    quest:CacheMusicSet(MUSIC_SET_CUTSCENE_GUILD_ARRIVAL)
    quest:FadeScreenIn()

    -- Wait until Hero approaches dead dad
    local deadDad = quest:GetThingWithScriptName("MK_OVI_DADTRIGGER") or quest:GetThingWithScriptName("OVI_DeadFather")
    while true do
        if not deadDad then
            deadDad = quest:GetThingWithScriptName("MK_OVI_DADTRIGGER") or quest:GetThingWithScriptName("OVI_DeadFather")
        end

        if hero and deadDad and quest:IsDistanceBetweenThingsUnder(hero, deadDad, 5.0) then
            break
        end

        if not quest:NewScriptFrame() then return end
    end

    quest:SetStateBool("DadFound", true)
    quest:PlayCutscene("CS_OAKVALEINTRO_HESDEADJIM", { HERO = hero })

    if village then
        quest:SetVillageLimbo(village, false)
    end

    quest:SetTimeAsStopped(false)
    quest:DeactivateQuest("Q__OakValeIntro_PostAttack", 0)
    quest:ResetToDefaultTheme(0.0)
    quest:StopOverrideMusic(false)

    quest:Log("NewOakValeIntro: PostAttackStuff() completed.")
end

function DoMission(quest)
    quest:Log("NewOakValeIntro: DoMission thread started.")

    -- Wait until StartOakVale region is loaded
    while not quest:IsRegionLoaded("StartOakVale") do
        if not quest:NewScriptFrame() then return end
    end

    if quest:GetStateBool("AttackOver") then
        quest:Log("NewOakValeIntro: AttackOver already set on entry, skipping to post-attack cleanup.")
        AttackStuff(quest)
        PostAttackStuff(quest)
        quest:FadeScreenOutUntilNextCallToFadeScreenIn(0.5, 0.0)
        local hero = quest:GetHero()
        if hero then
            quest:EntitySetAsKillable(hero, true)
        end
        quest:SetHeroSleepingAsEnabled(true)
        local activeQuestName = quest:GetActiveQuestName()
        quest:SetQuestAsCompleted(activeQuestName, false, false, false)
        quest:DeactivateQuestLater(activeQuestName, 0)
        return
    end

    quest:FadeScreenOutUntilNextCallToFadeScreenIn(2.0, 0.0)

    local hero = quest:GetHero()
    if hero then
        quest:TurnCreatureInto(hero, "CREATURE_HERO_CHILD")
    end

    -- Spawn child monitoring microthreads now that StartOakVale is loaded and Hero is morphed
    quest:CreateThread("WatchBarrels")
    quest:CreateThread("WatchForGotGold")
    quest:CreateThread("ManageQuestCoreMarkers")

    quest:CacheMusicSet(MUSIC_SET_CUTSCENE_FEET)
    quest:ActivateQuest("Q_NewOakValeIntro_PreAttack")

    if not quest:NewScriptFrame() then return end

    hero = quest:GetHero()
    if hero then
        quest:EntitySetAsKillable(hero, false)
    end
    quest:SetTimeAsStopped(true)
    quest:SetTimeOfDay(12.0)
    quest:SetHeroSleepingAsEnabled(false)
    quest:DisplayMoneyBag(true)

    local hoh = quest:GetThingWithScriptName("HerosOldHouse")
    if hoh then
        quest:OverrideAutomaticHouseLocking(hoh, true)
        quest:OpenHouseDoors(hoh)
    end

    local activeQuestName = quest:GetActiveQuestName()
    quest:KickOffQuestStartScreen(activeQuestName, false, true)
    quest:OverrideMusic(MUSIC_SET_OAKVALE, false, true)

    -- Wait for attack trigger
    while not quest:GetStateBool("AttackOver") do
        if not quest:NewScriptFrame() then return end
    end

    quest:Log("NewOakValeIntro: AttackOver is true! Executing attack and post-attack sequences...")
    AttackStuff(quest)
    PostAttackStuff(quest)

    quest:FadeScreenOutUntilNextCallToFadeScreenIn(0.5, 0.0)
    hero = quest:GetHero()
    if hero then
        quest:EntitySetAsKillable(hero, true)
    end
    quest:SetHeroSleepingAsEnabled(true)
    activeQuestName = quest:GetActiveQuestName()
    quest:SetQuestAsCompleted(activeQuestName, false, false, false)
    quest:DeactivateQuestLater(activeQuestName, 0)

    quest:Log("NewOakValeIntro: DoMission thread finished.")
end

function StartBarrelTimer(quest)
    quest:Log("NewOakValeIntro: StartBarrelTimer thread started.")

    local watchTimer = 0
    while true do
        if quest:GetStateBool("AttackOver") then return end
        watchTimer = quest:GetStateInt("WatchTimer")
        if watchTimer and watchTimer > 0 and quest:GetTimer(watchTimer) > 0 then
            break
        end
        if not quest:NewScriptFrame() then return end
    end

    local greenColor = { R = 0, G = 255, B = 0, A = 255 }
    local redColor   = { R = 255, G = 0, B = 0, A = 255 }

    local guiBarrelCounter = quest:AddQuestInfoBar(45.0, 0.0, greenColor, greenColor, "HUD_CLOCK_ICON", "", 1.0)
    quest:SetStateInt("GUIBarrelCounter", guiBarrelCounter)

    local guardPos = quest:GetThingWithScriptName("M_WHouse_GuardPoint")
    local hero = quest:GetHero()

    while not quest:GetStateBool("BarrelManSpokenToHeroOnReturn") do
        if not quest:NewScriptFrame() then break end

        if hero and guardPos then
            if quest:IsDistanceBetweenThingsUnder(hero, guardPos, 2.0) then
                quest:ChangeQuestInfoBarColour(guiBarrelCounter, greenColor, greenColor)
            else
                quest:ChangeQuestInfoBarColour(guiBarrelCounter, redColor, redColor)
            end
        end

        local timerVal = quest:GetTimer(watchTimer)
        quest:UpdateQuestInfoBar(guiBarrelCounter, timerVal, -1.0, -1.0)
    end

    if guiBarrelCounter and guiBarrelCounter >= 0 then
        quest:RemoveQuestInfoElement(guiBarrelCounter)
    end

    quest:Log("NewOakValeIntro: StartBarrelTimer thread finished.")
end

function ManageQuestCoreMarkers(quest)
    quest:Log("NewOakValeIntro: ManageQuestCoreMarkers thread started.")

    local father = quest:GetThingWithScriptName("NOVI_LiveFather")
    while not father do
        if not quest:NewScriptFrame() then return end
        father = quest:GetThingWithScriptName("NOVI_LiveFather")
    end
    quest:MiniMapAddMarker(father, "HUD_ORB_QUEST_CORE")

    -- Wait until Hero has earned enough gold (> 2)
    while quest:GetHeroGold() <= 2 do
        if not quest:NewScriptFrame() then return end
    end

    -- Wait until Hero is player-controlled
    while not quest:IsHeroControlledByPlayer() do
        if not quest:NewScriptFrame() then return end
    end

    father = quest:GetThingWithScriptName("NOVI_LiveFather")
    if father then
        quest:MiniMapRemoveMarker(father)
    end
    local trader = quest:GetThingWithScriptName("NOVI_BookTrader")
    if trader then
        quest:MiniMapAddMarker(trader, "HUD_ORB_QUEST_CORE")
    end

    if quest:DisplayTutorial(TUTORIAL_CATEGORY_GOLDMARKERS) then
        while not quest:MsgIsTutorialClickedPast() do
            if not quest:NewScriptFrame() then return end
        end
    end

    -- Wait until sweets are bought / given
    while not quest:GetStateBool("GivenSweets") do
        if not quest:NewScriptFrame() then return end
    end

    trader = quest:GetThingWithScriptName("NOVI_BookTrader")
    if trader then
        quest:MiniMapRemoveMarker(trader)
    end
    local sister = quest:GetThingWithScriptName("NOVI_Theresa")
    if sister then
        quest:MiniMapAddMarker(sister, "HUD_ORB_QUEST_CORE")
    end

    -- Wait until chocolates are given to Theresa
    while not quest:GetStateBool("GivenTheresaChocs") do
        if not quest:NewScriptFrame() then return end
    end

    sister = quest:GetThingWithScriptName("NOVI_Theresa")
    if sister then
        quest:MiniMapRemoveMarker(sister)
    end
    father = quest:GetThingWithScriptName("NOVI_LiveFather")
    if father then
        quest:MiniMapAddMarker(father, "HUD_ORB_QUEST_CORE")
    end

    quest:Log("NewOakValeIntro: ManageQuestCoreMarkers thread finished.")
end

function WatchBarrels(quest)
    quest:Log("NewOakValeIntro: WatchBarrels thread started.")

    local barrels = quest:GetAllThingsWithScriptName("NOVI_Barrel")
    while not barrels or #barrels == 0 do
        if not quest:NewScriptFrame() then return end
        barrels = quest:GetAllThingsWithScriptName("NOVI_Barrel")
    end

    local totalBarrels = #barrels
    local brokenCount = 0

    while true do
        if quest:GetStateBool("AttackOver") then
            break
        end

        local currentBroken = quest:GetStateInt("BarrelsBrokenCount") or 0
        if quest:GetStateBool("BarrelBrokenInstantaneous") or currentBroken > brokenCount then
            brokenCount = brokenCount + 1
            quest:SetStateBool("BarrelBrokenInstantaneous", false)
            quest:SetStateBool("BarrelBrokenPersistent", true)

            if brokenCount == 1 then
                AddBadDeed(quest, BD_BARREL_BREAKING)
            elseif brokenCount == (totalBarrels - 1) then
                local lastBarrel = quest:GetThingWithScriptName("NOVI_Barrel")
                if lastBarrel then
                    quest:AddItemToContainer(lastBarrel, "OBJECT_GOLD_1")
                end
            elseif brokenCount > (totalBarrels - 4) then
                local brokenPos = quest:GetStateTable("BarrelBrokenPos") or { x = 0, y = 0, z = 0 }
                local pos = {
                    x = brokenPos.x or brokenPos.X or 0.0,
                    y = brokenPos.y or brokenPos.Y or 0.0,
                    z = brokenPos.z or brokenPos.Z or 0.0,
                }
                local beetle = quest:CreateCreature("CREATURE_OAKVALE_STAG_BEETLE", pos, "NOVI_CreatedBeetle")
                if beetle then
                    quest:EntitySetMaxHealth(beetle, 2.0, true)
                end
            end
        end

        if not quest:NewScriptFrame() then return end
    end

    quest:Log("NewOakValeIntro: WatchBarrels thread finished.")
end

function WatchForGotGold(quest)
    quest:Log("NewOakValeIntro: WatchForGotGold thread started.")

    while quest:GetHeroGold() <= 2 do
        if not quest:NewScriptFrame() then return end
    end

    local activeQuestName = quest:GetActiveQuestName()
    quest:SetQuestCardObjective(activeQuestName, "TEXT_QUEST_OAKVALE_INTRO_OBJECTIVE_03", "", "")
    quest:Log("NewOakValeIntro: WatchForGotGold thread finished.")
end

function Main(quest)
    quest:Log("NewOakValeIntro: Main() started. Binding entities...")

    quest:AddEntityBinding("NOVI_LiveFather",    "NewOakValeIntro/Entities/NOVI_LiveFather")
    quest:AddEntityBinding("NOVI_Theresa",       "NewOakValeIntro/Entities/NOVI_Theresa")
    quest:AddEntityBinding("NOVI_Guard",         "NewOakValeIntro/Entities/NOVI_Guard")
    quest:AddEntityBinding("NOVI_Villager",      "NewOakValeIntro/Entities/NOVI_Villager")
    quest:AddEntityBinding("NOVI_Bully",         "NewOakValeIntro/Entities/NOVI_Bully")
    quest:AddEntityBinding("NOVI_Victim",        "NewOakValeIntro/Entities/NOVI_Victim")
    quest:AddEntityBinding("NOVI_TeddyGirl",     "NewOakValeIntro/Entities/NOVI_TeddyGirl")
    quest:AddEntityBinding("NOVI_AffairMan",     "NewOakValeIntro/Entities/NOVI_AffairMan")
    quest:AddEntityBinding("NOVI_AffairWoman",   "NewOakValeIntro/Entities/NOVI_AffairWoman")
    quest:AddEntityBinding("NOVI_AffairWife",    "NewOakValeIntro/Entities/NOVI_AffairWife")
    quest:AddEntityBinding("NOVI_BookTrader",    "NewOakValeIntro/Entities/NOVI_BookTrader")
    quest:AddEntityBinding("NOVI_BarrelMan",     "NewOakValeIntro/Entities/NOVI_BarrelMan")
    quest:AddEntityBinding("NOVI_BarrelThug",    "NewOakValeIntro/Entities/NOVI_BarrelThug")
    quest:AddEntityBinding("NOVI_Barrel",        "NewOakValeIntro/Entities/NOVI_Barrel")
    quest:AddEntityBinding("NOVI_CreatedBeetle", "NewOakValeIntro/Entities/NOVI_CreatedBeetle")
    quest:AddEntityBinding("OVI_DeadFather",     "NewOakValeIntro/Entities/OVI_DeadFather")

    quest:FinalizeEntityBindings()

    if quest:GetStateBool("AttackOver") then
        quest:DeactivateQuest("Q__OakValeIntro_PostAttack", 0)
    end

    local activeQuestName = quest:GetActiveQuestName()
    quest:SetQuestCardObjective(activeQuestName, "TEXT_QUEST_OAKVALE_INTRO_OBJECTIVE_01", "", "")

    quest:CreateThread("StartBarrelTimer")
    quest:CreateThread("DoMission")

    quest:Log("NewOakValeIntro: Main() initialized and microthreads launched.")
end
