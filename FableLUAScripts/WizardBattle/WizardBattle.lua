-- WizardBattle.lua
-- Main quest script for Q_WizardBattle
-- Ported from NScript::CQ_WizardBattleScript

local MUSIC_SET_BOSS                         = 23
local MUSIC_SET_CUTSCENE_WIZARD_BATTLE_INTRO = 51
local MUSIC_SET_CUTSCENE_WIZARD_BATTLE_OUTRO = 52
local HERO_ABILITY_HEAL_LIFE_SPELL           = 14
local WIZARD_BATTLE_DEFEAT_MAZE_XP           = 2000

WizardBattleState = WizardBattleState or {}

function WizardBattleState.Reset()
    local S = WizardBattleState
    S.VillagersTurnOnHero   = false
    S.VillagersChased       = false
    S.FightersStart         = false
    S.MissionSucceeded      = false
    S.MissionFailed         = false
    S.MissionOver           = false
    S.QuestStartScreenShown = false
    S.MazeDefeated          = false
    S.MazePhase             = -1
    S.NumberOfScreamersAlive = 0
    S.MazeConversation      = 0
    S.Maze                  = nil
    S.TopOfLighthouse       = nil
    S.MiddleOfLighthouse    = nil
end

function WizardBattleState.GetQuestName(quest)
    local q = quest:GetActiveQuestName()
    if q and q ~= "" then return q end
    return "Q_WizardBattle"
end

function Init(quest)
    WizardBattleState.Reset()
    local activeQuest = WizardBattleState.GetQuestName(quest)
    quest:AddQuestRegion(activeQuest, "HookCoast")
end

function WizardBattle_MonitorMazePhases(quest, maze)
    local S = WizardBattleState
    if not maze or maze:IsNull() or not maze:IsAlive() then return end

    quest:MiniMapAddMarker(maze, "HUD_ORB_QUEST_CORE")
    S.MazePhase = quest:EntityGetBossPhase(maze)
    quest:EntitySetAsOpinionSourceByString(maze, "OPINION_SOURCE_HERO_EVIL_HIGH")

    while maze:IsAlive() do
        if not quest:NewScriptFrame() then return end
        local prevPhase = S.MazePhase
        while S.MazePhase == prevPhase do
            if not maze:IsAlive() or not quest:NewScriptFrame() then return end
            local hero = quest:GetHero()
            while hero and not hero:IsNull() and maze:IsAlive()
                  and not quest:IsDistanceBetweenThingsOver(hero, maze, 5.0) do
                if not quest:NewScriptFrame() then return end
                hero = quest:GetHero()
            end
            if maze:IsAlive() then
                S.MazePhase = quest:EntityGetBossPhase(maze)
            end
        end
    end
end

function WizardBattle_CutsceneScreamers(quest)
    local S = WizardBattleState
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        if quest:StartCutscene({ Hero = hero }, nil, nil, false) then
            quest:RunCutscene("CS_HOOK_COAST_SCREAMERS", true, false)
            if not S.QuestStartScreenShown and not quest:IsActiveThreadTerminating() then
                quest:KickOffQuestStartScreen(S.GetQuestName(quest), true, false)
                S.QuestStartScreenShown = true
            end
            quest:EndCutscene()
            return
        end
    end

    if not S.QuestStartScreenShown and not quest:IsActiveThreadTerminating() then
        quest:KickOffQuestStartScreen(S.GetQuestName(quest), true, false)
        S.QuestStartScreenShown = true
    end
end

local function PhaseOne(quest)
    local S = WizardBattleState
    local forceField = quest:GetThingWithScriptName("EndGameBarrier")
    if forceField and not forceField:IsNull() then
        quest:MiniMapAddMarker(forceField, "HUD_ORB_QUEST_CORE")
        while true do
            local hero = quest:GetHero()
            if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(hero, forceField, 5.0) then
                break
            end
            if not quest:NewScriptFrame() then return end
        end
    end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        local cid = quest:AddNewConversation(hero, false, false)
        quest:AddLineToConversation(cid, "TEXT_CS_075_GM_CHANT", hero, hero, false)
        while quest:IsConversationActive(cid) do
            if not quest:NewScriptFrame() then return end
        end
    end

    local barrier = quest:GetThingWithScriptName("EndGameBarrier")
    if barrier and not barrier:IsNull() and barrier:IsAlive() then
        quest:RemoveThing(barrier, false, true)
    end
    quest:DeactivateQuest("Q_EndGame_Barriers", 0)
    S.VillagersTurnOnHero = true

    local kickoff = quest:GetThingWithScriptName("WIZARD_INTRO_KICKOFF")
    if kickoff and not kickoff:IsNull() then
        while true do
            hero = quest:GetHero()
            if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(hero, kickoff, 8.0) then
                break
            end
            if not quest:NewScriptFrame() then return end
        end
    end

    hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:RunCutsceneWithSetup("CS_WIZARD_BATTLE_INTRO", { Hero = hero }, nil, false, true, false)
    end

    S.Maze = quest:GetThingWithScriptName("HKC_Maze")
    quest:OverrideMusic(MUSIC_SET_BOSS, false, false)
    quest:SetTeleportingAsActive(false)
    quest:DisplayQuestInfo(true)
    quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_WIZARD_BATTLE_OBJECTIVE_02", "HookCoast", "HookCoast")
end

local function PhaseTwo(quest)
    local S = WizardBattleState
    if not S.Maze or S.Maze:IsNull() or not S.Maze:IsAlive() then return end

    quest:CreateThread("WizardBattle_MonitorMazePhases", { args = { S.Maze } })

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(S.Maze, hero)
    end
    quest:AddQuestInfoBarHealth(S.Maze, { R = 255, G = 0, B = 0, A = 255 }, "HUD_QUEST_ICON_MAZE", 1.0)
    quest:EntitySetAsKillable(S.Maze, true, true)
    local _ = quest:GetHealth(S.Maze)

    if not quest:NewScriptFrame() then return end

    while S.Maze and not S.Maze:IsNull() and S.Maze:IsAlive() do
        if not quest:NewScriptFrame() then return end

        hero = quest:GetHero()
        local hitByHero = S.Maze:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (S.Maze:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not S.Maze:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

        if hitByHero and math.random(0, 9) == 0 and not quest:IsConversationActive(S.MazeConversation) then
            S.MazeConversation = quest:AddNewConversation(S.Maze, false, false)
            quest:AddLineToConversation(S.MazeConversation, "TEXT_QST_075_MAZE_TAKE_HIT", S.Maze, hero, false)
        end

        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsOver(hero, S.Maze, 30.0) then
            if math.random(0, 199) == 0 and not quest:IsConversationActive(S.MazeConversation) then
                S.MazeConversation = quest:AddNewConversation(S.Maze, false, false)
                quest:AddLineToConversation(S.MazeConversation, "TEXT_QST_075_MAZE_LOCATION_TAUNT", S.Maze, hero, false)
            end
        else
            if math.random(0, 99) == 0 and not quest:IsConversationActive(S.MazeConversation) then
                S.MazeConversation = quest:AddNewConversation(S.Maze, false, false)
                quest:AddLineToConversation(S.MazeConversation, "TEXT_QST_075_MAZE_BATTLE_TAUNT", S.Maze, hero, false)
            end
        end

        if S.MissionFailed then
            break
        end
        if not quest:NewScriptFrame() then return end
    end

    quest:NewScriptFrame()
end

local function CleanUp(quest)
    local S = WizardBattleState
    local screamers = quest:GetAllThingsWithScriptName("SpawnedScreamer") or {}
    for _, sc in ipairs(screamers) do
        if sc and not sc:IsNull() and sc:IsAlive() then
            quest:SetThingAsKilled(sc, false)
        end
    end

    if S.Maze and not S.Maze:IsNull() and S.Maze:IsAlive() then
        quest:RemoveThing(S.Maze, false, true)
    end
    quest:StopOverrideMusic(false)

    local village = quest:GetThingWithScriptName("HookCoastVillage")
    if village and not village:IsNull() then
        quest:SetVillageLimbo(village, false)
    end
end

local function CutsceneMazeDeath(quest)
    local activeQuest = WizardBattleState.GetQuestName(quest)
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        if quest:StartCutscene({ Hero = hero }, nil, nil, false) then
            quest:RunCutscene("CS_WIZARD_BATTLE_MAZE_DEATH", true, false)
            quest:SetQuestAsCompleted(activeQuest, true, false, false)
            quest:EndCutscene()
            return
        end
    end
    quest:SetQuestAsCompleted(activeQuest, true, false, false)
end

local function EndMission(quest)
    CleanUp(quest)
    quest:SetTeleportingAsActive(true)
    quest:DisplayQuestInfo(false)
    CutsceneMazeDeath(quest)
    quest:GiveHeroExperience(WIZARD_BATTLE_DEFEAT_MAZE_XP)
    WizardBattleState.MissionSucceeded = true
end

function WizardBattle_WatchForLeaving(quest)
    local S = WizardBattleState
    while true do
        local hero = quest:GetHero()
        if (hero and not hero:IsNull() and hero:MsgIsKilledBy(""))
           or S.MissionFailed or S.MissionSucceeded then
            break
        end
        if not quest:NewScriptFrame() then return end
    end
    if not S.MissionSucceeded then
        S.MissionFailed = true
    end
end

function WizardBattle_WatchForTermination(quest)
    local S = WizardBattleState
    while not S.MissionFailed and not S.MissionSucceeded do
        if not quest:NewScriptFrame() then return end
    end

    local activeQuest = S.GetQuestName(quest)
    if S.MissionFailed then
        quest:SetQuestAsFailed(activeQuest, true, "", true)
    end
    quest:DeactivateQuestLater(activeQuest, 0)
end

function WizardBattle_DoMission(quest)
    local S = WizardBattleState
    while not quest:IsLevelLoaded("HookCoast") do
        if not quest:NewScriptFrame() then return end
    end

    quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_WIZARD_BATTLE_OBJECTIVE_01", "HookCoast", "HookCoast")

    local key = quest:GetThingWithScriptName("CS_KEY")
    if key and not key:IsNull() and key:IsAlive() then
        quest:EntitySetAlpha(key, 0.0, true)
    end

    local village = quest:GetThingWithScriptName("HookCoastVillage")
    if village and not village:IsNull() then
        quest:SetVillageLimbo(village, true)
    end

    quest:CreateThread("WizardBattle_WatchForLeaving")
    quest:CreateThread("WizardBattle_CutsceneScreamers")

    S.TopOfLighthouse    = quest:GetThingWithScriptName("TopOfLighthouse")
    S.MiddleOfLighthouse = quest:GetThingWithScriptName("MazeTeleportPos3")

    PhaseOne(quest)
    if not quest:NewScriptFrame() then return end

    if not S.MissionFailed then
        PhaseTwo(quest)
        if not quest:NewScriptFrame() then return end

        if not S.MissionFailed then
            S.MazeDefeated = true
            EndMission(quest)
        end
    end
end

function Main(quest)
    local S = WizardBattleState
    S.Reset()

    quest:AddEntityBinding("HKC_VillagerScreamer", "WizardBattle/Entities/HKC_VillagerScreamer")
    quest:AddEntityBinding("HKC_ScreamerPoint",    "WizardBattle/Entities/HKC_ScreamerPoint")
    quest:AddEntityBinding("ChasingScreamer",      "WizardBattle/Entities/ChasingScreamer")
    quest:AddEntityBinding("InitialScreamerPoint", "WizardBattle/Entities/InitialScreamerPoint")
    quest:AddEntityBinding("HKC_Maze",             "WizardBattle/Entities/HKC_Maze")
    quest:AddEntityBinding("EndGameBarrier",       "WizardBattle/Entities/EndGameBarrier")
    quest:FinalizeEntityBindings()

    quest:CacheMusicSet(MUSIC_SET_CUTSCENE_WIZARD_BATTLE_INTRO)
    quest:CacheMusicSet(MUSIC_SET_CUTSCENE_WIZARD_BATTLE_OUTRO)

    quest:CreateThread("WizardBattle_WatchForTermination")
    quest:CreateThread("WizardBattle_DoMission")
end
