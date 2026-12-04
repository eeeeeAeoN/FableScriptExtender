-- EndGameBossBattle.lua
-- Main quest script for Q_EndGameBossBattle
-- Ported from NScript::CQ_EndGameBossBattleScript

local MUSIC_SET_GUILD_DAY                   = 5
local MUSIC_SET_BOSS                        = 23
local MUSIC_SET_CUTSCENE_JACK_FIGHT_INTRO   = 54
local MUSIC_SET_CUTSCENE_JACK_FIGHT_OUTRO   = 55
local SCRIPT_AI_PRIORITY_HIGHEST            = 5

local JACK_FIGHT_DEFEAT_XP                  = 5000
local EGJ_MORALITY_LOSS                     = -0.75
local EGJ_MORALITY_GAIN                     = 0.75

local GUILD_LIMBO_DEFS = {
    "GENERIC_SCONCE",
    "GENERIC_CHANDELIER",
    "GENERIC_CHANDELIER_LONG",
    "Candle_Flame_Round_01",
    "Candle_Flame_Trio_01",
    "OBJECT_GUILD_BOOKCASE_SELECT",
}

EndGameBossBattleState = EndGameBossBattleState or {}

function EndGameBossBattleState.Reset()
    local S = EndGameBossBattleState
    S.IntroFinished           = false
    S.FinalDecision           = false
    S.FinalDecisionMade       = false
    S.SisterNeededForCutscene = false
    S.GuildmasterChat         = false
    S.FinalCutscenePlayed     = false
    S.Jack                    = nil
end

function EndGameBossBattleState.GetQuestName(quest)
    local q = quest:GetActiveQuestName()
    if q and q ~= "" then return q end
    return "Q_EndGameBossBattle"
end

local function SetGuildPropsLimbo(quest, inLimbo)
    for _, defName in ipairs(GUILD_LIMBO_DEFS) do
        local things = quest:GetAllThingsWithDefName(defName) or {}
        for _, t in ipairs(things) do
            if t and not t:IsNull() and t:IsAlive() then
                quest:EntitySetInLimbo(t, inLimbo, true)
            end
        end
    end
end

function EndGameBossBattle_JackOfBladesPhaseWatcher(quest)
    local S = EndGameBossBattleState
    while S.Jack and not S.Jack:IsNull() and S.Jack:IsAlive() do
        if quest:EntityGetBossPhase(S.Jack) == 1 then
            break
        end
        if not quest:NewScriptFrame() then return end
    end

    if not S.Jack or S.Jack:IsNull() or not S.Jack:IsAlive() then return end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        if quest:StartCutscene({ Hero = hero }, nil, nil, false) then
            -- Retail runs CS_JOB_BOSS_PHASE_1 without pausing non-scripted entities and non-skippable.
            quest:PauseAllNonScriptedEntities(false)
            quest:RunCutscene("CS_JOB_BOSS_PHASE_1", false, false)
            quest:EndCutscene()
        end
    end
end

local function JackOfBladesBossFightCutscene(quest)
    local hero   = quest:GetHero()
    local sister = quest:GetThingWithScriptName("EndGameSister")
    local hasSister = false

    if sister and not sister:IsNull() and sister:IsAlive() then
        while not sister:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not quest:NewScriptFrame() then return end
        end
        hasSister = true
        local holdMarker = quest:GetThingWithScriptName("MK_JACK1_HOLDJACK")
        if holdMarker and not holdMarker:IsNull() then
            quest:EntityTeleportToThing(sister, holdMarker, false)
        end
        quest:EntitySetAsDrawable(sister, false)
    end

    if hero and not hero:IsNull() then
        if quest:StartCutscene({ Hero = hero }, nil, nil, false) then
            quest:RunCutscene("CS_JACK_BOSS_INTRO", true, false)

            sister = quest:GetThingWithScriptName("EndGameSister")
            if sister and not sister:IsNull() and sister:IsAlive() then
                local sisterMarker = quest:GetThingWithScriptName("MK_END1_SISTER")
                if sisterMarker and not sisterMarker:IsNull() then
                    quest:EntityTeleportToThing(sister, sisterMarker, false)
                end
                quest:EntitySetAsDrawable(sister, true)
            end

            quest:EndCutscene()
        end
    end

    if hasSister and sister and not sister:IsNull() and sister:IsAlive() then
        sister:ReleaseControl()
    end
end

local function JackOfBladesBossBattle(quest)
    local S = EndGameBossBattleState
    local activeQuest = S.GetQuestName(quest)

    -- 1. Guild Burning Setup
    quest:SetTeleportingAsActive(false)
    while not quest:IsLevelLoaded("HeroGuildComplex") do
        if not quest:NewScriptFrame() then return end
    end

    quest:TransitionToTheme("ENVIRONMENT_EOW_04", 0.0)
    local hero = quest:GetHero()
    local village = (hero and not hero:IsNull()) and quest:GetNearestWithDefName(hero, "VILLAGE_GUILD_COMPLEX_INSIDE") or nil
    if village and not village:IsNull() then
        quest:SetVillageLimbo(village, true)
    end

    local mainMap = quest:GetThingWithScriptName("MainGuildMap")
    if mainMap and not mainMap:IsNull() then
        quest:SetThingAsUsable(mainMap, false)
    end

    SetGuildPropsLimbo(quest, true)

    local teleporterMarker = quest:GetThingWithScriptName("HERO_GUILD_TELEPORT_MARKER")
    if teleporterMarker and not teleporterMarker:IsNull() then
        quest:SetTeleporterAsActive(teleporterMarker, false)
    end

    local bookcase = quest:GetThingWithScriptName("SecretBookcase")
    if bookcase and not bookcase:IsNull() then
        quest:OpenDoor(bookcase)
        quest:SetThingPersistent(bookcase, true)
    end

    quest:CacheMusicSet(MUSIC_SET_CUTSCENE_JACK_FIGHT_INTRO)
    quest:CacheMusicSet(MUSIC_SET_CUTSCENE_JACK_FIGHT_OUTRO)
    quest:FadeScreenIn()

    -- 2. Chamber of Fate (FrescoDome) Entry & Boss Intro
    while not quest:IsLevelLoaded("FrescoDome") do
        if not quest:NewScriptFrame() then return end
    end

    quest:TransitionToTheme("ENVIRONMENT_JACK_OF_BLADES_FADE", 0.0)
    quest:OverrideMusic(MUSIC_SET_BOSS, false, false)
    quest:SetAllowScreenFadingIfAlreadyFaded(true)
    quest:FadeScreenOutUntilNextCallToFadeScreenIn(0.5, 0.0)

    S.Jack = quest:GetThingWithScriptName("EndGameJackOfBladesBoss")
    local holdingJack = false
    if S.Jack and not S.Jack:IsNull() and S.Jack:IsAlive() then
        while not S.Jack:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not quest:NewScriptFrame() then return end
        end
        holdingJack = true
        quest:EntitySetAsDrawable(S.Jack, false)
        local holdMarker = quest:GetThingWithScriptName("MK_JACK1_HOLDJACK")
        if holdMarker and not holdMarker:IsNull() then
            quest:EntityTeleportToThing(S.Jack, holdMarker, false)
        end
    end

    if not quest:NewScriptFrame() then return end
    if not quest:NewScriptFrame() then return end

    local aeons = quest:GetThingWithScriptName("CS_AEONS")
    if aeons and not aeons:IsNull() then
        quest:EntityEnableGravity(aeons, false)
    end

    if not quest:NewScriptFrame() then return end
    if not quest:NewScriptFrame() then return end

    aeons = quest:GetThingWithScriptName("CS_AEONS")
    local aeonsHome = quest:GetThingWithScriptName("CS_AEONS_HOMEPOS")
    if aeons and not aeons:IsNull() and aeonsHome and not aeonsHome:IsNull() then
        quest:EntityTeleportToThing(aeons, aeonsHome, false)
    end

    local frescoDoor = quest:GetThingWithScriptName("FrescoDoor")
    if frescoDoor and not frescoDoor:IsNull() then
        quest:SetThingAsUsable(frescoDoor, false)
    end

    JackOfBladesBossFightCutscene(quest)
    quest:CreateThread("EndGameBossBattle_JackOfBladesPhaseWatcher")

    if holdingJack and S.Jack and not S.Jack:IsNull() and S.Jack:IsAlive() then
        S.Jack:ReleaseControl()
        quest:EntitySetAsDrawable(S.Jack, true)
    end

    if not quest:NewScriptFrame() then return end
    S.IntroFinished = true

    -- 3. Boss Battle Loop
    quest:DisplayQuestInfo(true)
    if S.Jack and not S.Jack:IsNull() and S.Jack:IsAlive() then
        quest:AddQuestInfoBarHealth(S.Jack, { R = 255, G = 255, B = 255, A = 255 }, "HUD_QUEST_ICON_JACK_OF_BLADES", 1.0)
    end

    while S.Jack and not S.Jack:IsNull() and S.Jack:IsAlive()
          and quest:EntityGetBossPhase(S.Jack) ~= 4
          and quest:GetHealth(S.Jack) > 10.0 do
        if not quest:NewScriptFrame() then return end
    end

    if S.Jack and not S.Jack:IsNull() and S.Jack:IsAlive() then
        quest:RemoveThing(S.Jack, false, true)
    end
    if not quest:NewScriptFrame() then return end

    local wardogs = quest:GetAllThingsWithDefName("CREATURE_MINION_WARDOG") or {}
    for _, m in ipairs(wardogs) do
        if m and not m:IsNull() and m:IsAlive() then
            quest:SetThingAsKilled(m, false)
        end
    end

    quest:GiveHeroExperience(JACK_FIGHT_DEFEAT_XP)
    S.FinalDecision = true
    quest:StopOverrideMusic(false)

    while not S.FinalCutscenePlayed do
        if not quest:NewScriptFrame() then return end
    end

    -- 4. Completion & Epilogue Movie
    quest:SetQuestAsCompleted(activeQuest, true, false, false)

    local result = quest:GetMasterGameState("JackBossBattleResult") or 0
    if result == 1 then
        quest:StartMovieSequence("")
        quest:PauseAllNonScriptedEntities(true)

        if quest:GetHeroMorality() >= 0.5 then
            quest:SetMasterGameState("JackBossBattleHeroGoodAtEnd", true)
            quest:PlayAVIMovie("Data\\Video\\9_evil_epilogue_comp_Sistersaved.xmv")
        else
            quest:SetMasterGameState("JackBossBattleHeroGoodAtEnd", false)
            quest:PlayAVIMovie("Data\\Video\\9_evil_epilogue_comp_Sisterkilled.xmv")
        end

        quest:ActivateQuest("Hook_Fresco_01_EvilEpilogue")
        quest:AddLogbookStoryEntryString("TEXT_QST_LOG_STORY_PLATINUM_295")
        quest:GiveHeroMorality(EGJ_MORALITY_LOSS)
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
    elseif result == 2 then
        quest:StartMovieSequence("")
        quest:PauseAllNonScriptedEntities(true)

        if quest:GetHeroMorality() >= 0.5 then
            quest:SetMasterGameState("JackBossBattleHeroGoodAtEnd", true)
            quest:PlayAVIMovie("Data\\Video\\10_good_epilogue_comp_Sistersaved.xmv")
        else
            quest:SetMasterGameState("JackBossBattleHeroGoodAtEnd", false)
            quest:PlayAVIMovie("Data\\Video\\10_good_epilogue_comp_Sisterkilled.xmv")
        end

        quest:ActivateQuest("Hook_Fresco_02_GoodEpilogue")
        quest:AddLogbookStoryEntryString("TEXT_QST_LOG_STORY_PLATINUM_290")
        quest:GiveHeroMorality(EGJ_MORALITY_GAIN)
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
    end

    -- 5. Post-Epilogue Guild Restoration & Memorial Garden Transition
    quest:DeactivateQuest("Q_EndGameBossBattleScenery", 0)
    quest:SetAllowScreenFadingOnNextRegionChange(false)
    quest:FadeScreenOut(1.0, 0.0)
    quest:OverrideMusic(MUSIC_SET_GUILD_DAY, false, false)
    quest:EnableSounds(false)

    frescoDoor = quest:GetThingWithScriptName("FrescoDoor")
    if frescoDoor and not frescoDoor:IsNull() then
        quest:SetThingAsUsable(frescoDoor, true)
    end
    quest:SetTeleportingAsActive(true)
    quest:SetRegionTextDisplayAsActive(false)

    hero = quest:GetHero()
    local guildHsp = quest:GetThingWithScriptName("GuildTrainingHSP")
    if hero and not hero:IsNull() and guildHsp and not guildHsp:IsNull() then
        quest:EntityTeleportToThing(hero, guildHsp, false)
    end

    while not quest:IsRegionLoaded("HeroGuildComplexInside") do
        if not quest:NewScriptFrame() then return end
    end

    quest:SetAllowScreenFadingOnNextRegionChange(false)
    quest:ResetToDefaultTheme(5.0)
    SetGuildPropsLimbo(quest, false)

    mainMap = quest:GetThingWithScriptName("MainGuildMap")
    if mainMap and not mainMap:IsNull() then
        quest:SetThingAsUsable(mainMap, true)
    end

    teleporterMarker = quest:GetThingWithScriptName("HERO_GUILD_TELEPORT_MARKER")
    if teleporterMarker and not teleporterMarker:IsNull() then
        quest:SetTeleporterAsActive(teleporterMarker, true)
    end

    local guildDoors = quest:GetThingWithScriptName("GuildDoors")
    if guildDoors and not guildDoors:IsNull() then
        quest:SetThingAsUsable(guildDoors, true)
    end

    hero = quest:GetHero()
    village = (hero and not hero:IsNull()) and quest:GetNearestWithDefName(hero, "VILLAGE_GUILD_COMPLEX_INSIDE") or nil
    if village and not village:IsNull() then
        quest:EnableVillagerDefTypes(village, true, "CREATURE_GUILD_APPRENTICE_MALE")
        quest:EnableVillagerDefTypes(village, true, "CREATURE_GUILD_APPRENTICE_FEMALE")
        quest:EnableGuards(village, true)
        quest:SetVillageLimbo(village, false)
    end

    local memHsp = quest:GetThingWithScriptName("MemorialGardenHSP")
    if hero and not hero:IsNull() and memHsp and not memHsp:IsNull() then
        quest:EntityTeleportToThing(hero, memHsp, false)
    end

    while not quest:IsRegionLoaded("OakvaleMemorialGarden") do
        if not quest:NewScriptFrame() then return end
    end

    quest:ResetToDefaultTheme(0.0)
    quest:FadeScreenIn()
    quest:SetRegionTextDisplayAsActive(true)
    quest:SetAllowScreenFadingOnNextRegionChange(true)
    quest:EnableSounds(true)
    quest:StopOverrideMusic(false)
    quest:SetQuestAsCompleted(activeQuest, false, false, false)
    quest:DeactivateQuestLater(activeQuest, 0)
end

function Main(quest)
    local S = EndGameBossBattleState
    S.Reset()

    quest:AddEntityBinding("SwordVoid",               "EndGameBossBattle/Entities/SwordVoid")
    quest:AddEntityBinding("EndGameSister",           "EndGameBossBattle/Entities/EndGameSister")
    quest:AddEntityBinding("EndGameJackOfBladesBoss", "EndGameBossBattle/Entities/EndGameJackOfBladesBoss")
    quest:AddEntityBinding("TheRealGuildmaster",      "EndGameBossBattle/Entities/TheRealGuildmaster")
    quest:FinalizeEntityBindings()

    local activeQuest = S.GetQuestName(quest)
    quest:GiveHeroQuestCardDirectly("OBJECT_QUEST_CARD_JACK_FIGHT", activeQuest, false)
    quest:ActivateQuest("Q_EndGameBossBattleScenery")

    JackOfBladesBossBattle(quest)
end
