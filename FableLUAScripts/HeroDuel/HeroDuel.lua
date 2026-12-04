-- HeroDuel quest script (ported from NScript::CV_HeroDuelScript)

local CUTSCENE_BEHAVIOUR_PAUSED     = 1
local CUTSCENE_BEHAVIOUR_NOT_PAUSED = 2
local SCRIPT_AI_PRIORITY_HIGHEST    = 5
local EGP_MINION_CLIFFTOP_CHASE     = 1100

local HERO_DUEL_DEFEAT_THUNDER_MORALITY = 0.0
local HERO_DUEL_DEFEAT_THUNDER_XP       = 1000

local CONFLICTING_QUESTS = {
    "Q_AmbushTraders",
    "Q_HangingTreeEvil",
    "Q_HangingTreeGood",
    "Q_EndGameFocalSites",
    "Q_MinionClifftopChase",
}

HeroDuelState = HeroDuelState or {
    MissionSucceeded        = false,
    MissionFailed           = false,
    MissionOver             = false,
    GotToExecutionTree      = false,
    DuelStarted             = false,
    ThunderDefeated         = false,
    OkToShowHealthBar       = true,
    ThunderEnteredCaveFirst = false,
    OkToCheer               = false,
    SupportThunder          = false,
    StopSupportersCheering  = false,
    SaidSurprisedLine       = false,
    TimesHitSpectators      = 0,
    MyHealth                = 0,
}

function HeroDuelState.GetQuestName(quest)
    local name = quest:GetActiveQuestName()
    if not name or name == "" then
        return "V_HeroDuel"
    end
    return name
end

local function AnyConflictingQuestActive(quest)
    for _, qName in ipairs(CONFLICTING_QUESTS) do
        if quest:IsQuestActive(qName) then
            return true
        end
    end
    return false
end

local function WaitForLevelSafely(quest, levelName)
    while not quest:IsLevelLoaded(levelName) do
        if not quest:NewScriptFrame() then return false end
        if AnyConflictingQuestActive(quest) then
            while AnyConflictingQuestActive(quest) do
                if not quest:NewScriptFrame() then return false end
            end
            while quest:IsLevelLoaded(levelName) do
                if not quest:NewScriptFrame() then return false end
            end
        end
    end
    return true
end

local function Acquire(quest, thing, priority)
    if not thing or thing:IsNull() then return false end
    while not thing:AcquireControl(priority) do
        if not quest:NewScriptFrame() then return false end
    end
    return true
end

function HeroDuelState.CleanUpHeroDuel(quest)
    while not quest:IsLevelLoaded("GibbetWoods") do
        if not quest:NewScriptFrame() then return end
    end

    quest:SetTeleportingAsActive(true)

    local postSave = quest:GetMasterGameState("PostSavePosition") or 0
    if postSave >= EGP_MINION_CLIFFTOP_CHASE then
        if not quest:IsQuestCompleted("Q_HangingTreeEvil")
           and not quest:IsQuestCompleted("Q_HangingTreeGood") then
            quest:AddQuestCard("OBJECT_QUEST_CARD_HANGING_TREE_EVIL", "Q_HangingTreeEvil", false, false)
            quest:AddQuestCard("OBJECT_QUEST_CARD_HANGING_TREE_GOOD", "Q_HangingTreeGood", false, false)
        end
    end

    local door = quest:GetThingWithScriptName("DD_ThunderHelmet")
    if door and not door:IsNull() and door:IsAlive() then
        quest:OpenDoor(door)
    end

    quest:DeactivateQuestLater(HeroDuelState.GetQuestName(quest), 0)
end

local function DuelChallenge(quest)
    local hero = quest:GetHero()
    local hasHero = Acquire(quest, hero, SCRIPT_AI_PRIORITY_HIGHEST)

    local actors = {}
    if hero and not hero:IsNull() then actors.HERO = hero end

    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    quest:FixMovieSequenceCamera(true)

    local cs = quest:GetMasterGameState("WhisperKilledByHero")
        and "CS_GIBBETHILL_HERODUEL_CHALLENGE_W"
        or  "CS_GIBBETHILL_HERODUEL_CHALLENGE"
    quest:PlayCutscene(cs, actors, {}, {}, true)

    quest:FixMovieSequenceCamera(false)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    if hasHero and hero and not hero:IsNull() then hero:ReleaseControl() end
end

local function Duel(quest)
    local spawnPt = quest:GetThingWithScriptName("ThunderWaitPos")
    local pos     = (spawnPt and not spawnPt:IsNull()) and spawnPt:GetPos() or { x = 0, y = 0, z = 0 }
    local thunder = quest:CreateCreature("CREATURE_RIVAL_HERO_THUNDER", pos, "Thunder")
    local hero    = quest:GetHero()

    local hasThunder = Acquire(quest, thunder, SCRIPT_AI_PRIORITY_HIGHEST)
    local hasHero    = Acquire(quest, hero,    SCRIPT_AI_PRIORITY_HIGHEST)

    local actors = {}
    if hero    and not hero:IsNull()    then actors.HERO    = hero    end
    if thunder and not thunder:IsNull() then actors.THUNDER = thunder end

    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    quest:FixMovieSequenceCamera(true)

    thunder = quest:GetThingWithScriptName("Thunder")
    if thunder and not thunder:IsNull() then
        quest:EntitySetCutsceneBehaviour(thunder, CUTSCENE_BEHAVIOUR_NOT_PAUSED)
    end

    local cs = quest:GetMasterGameState("WhisperKilledByHero")
        and "CS_GIBBETHILL_HERODUEL_HILLTOP_A"
        or  "CS_GIBBETHILL_HERODUEL_HILLTOP_B"
    quest:PlayCutscene(cs, actors, {}, {}, true)

    if thunder and not thunder:IsNull() then
        quest:EntitySetCutsceneBehaviour(thunder, CUTSCENE_BEHAVIOUR_PAUSED)
    end

    quest:FixMovieSequenceCamera(false)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()

    if hasHero    and hero    and not hero:IsNull()    then hero:ReleaseControl()    end
    if hasThunder and thunder and not thunder:IsNull() then thunder:ReleaseControl() end
    quest:Pause(1.0)
end

function HeroDuelState.FirstFleeCutscene(quest)
    local S = HeroDuelState
    S.OkToShowHealthBar      = false
    S.StopSupportersCheering = true

    local thunder = quest:GetThingWithScriptName("Thunder")
    local hero    = quest:GetHero()
    local hasThunder = Acquire(quest, thunder, SCRIPT_AI_PRIORITY_HIGHEST)
    local hasHero    = Acquire(quest, hero,    SCRIPT_AI_PRIORITY_HIGHEST)

    local actors = {}
    if hero    and not hero:IsNull()    then actors.HERO    = hero    end
    if thunder and not thunder:IsNull() then actors.THUNDER = thunder end

    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    quest:FixMovieSequenceCamera(true)

    if hero and not hero:IsNull() then
        quest:EntitySetAsDamageable(hero, false)
    end
    if thunder and not thunder:IsNull() then
        quest:EntitySetCutsceneBehaviour(thunder, CUTSCENE_BEHAVIOUR_NOT_PAUSED)
    end

    quest:PlayCutscene("CS_GIBBETHILL_HERODUEL_CLIFF", actors, {}, {}, true)

    if thunder and not thunder:IsNull() then
        quest:EntitySetCutsceneBehaviour(thunder, CUTSCENE_BEHAVIOUR_PAUSED)
        quest:EntitySetCutsceneBehaviour(thunder, CUTSCENE_BEHAVIOUR_NOT_PAUSED)
    end

    local cs2 = quest:GetMasterGameState("WhisperKilledByHero")
        and "CS_GIBBETHILL_HERODUEL_CLIFF_W"
        or  "CS_GIBBETHILL_HERODUEL_CLIFF_N"
    quest:PlayCutscene(cs2, actors, {}, {}, true)

    if thunder and not thunder:IsNull() then
        quest:EntitySetCutsceneBehaviour(thunder, CUTSCENE_BEHAVIOUR_PAUSED)
    end
    if hero and not hero:IsNull() then
        quest:EntitySetAsDamageable(hero, true)
    end

    quest:FixMovieSequenceCamera(false)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()

    if hasHero    and hero    and not hero:IsNull()    then hero:ReleaseControl()    end
    if hasThunder and thunder and not thunder:IsNull() then thunder:ReleaseControl() end

    quest:SetTeleportingAsActive(false)
    if thunder and not thunder:IsNull() and hero and not hero:IsNull() then
        quest:EntitySetAsAllowedToFollowHero(thunder, true)
        quest:SetEntityAsRegionFollowing(hero, thunder, true)
    end
    S.OkToShowHealthBar = true
end

function HeroDuelState.SecondFleeCutscene(quest)
    local S = HeroDuelState
    S.OkToShowHealthBar = false

    local thunder = quest:GetThingWithScriptName("Thunder")
    local hero    = quest:GetHero()
    if thunder and not thunder:IsNull() then
        quest:MiniMapRemoveMarker(thunder)
    end

    local hasThunder = Acquire(quest, thunder, SCRIPT_AI_PRIORITY_HIGHEST)
    if thunder and not thunder:IsNull() then
        quest:EntitySetCutsceneBehaviour(thunder, CUTSCENE_BEHAVIOUR_NOT_PAUSED)
    end
    local hasHero = Acquire(quest, hero, SCRIPT_AI_PRIORITY_HIGHEST)

    local actors = {}
    if hero    and not hero:IsNull()    then actors.HERO    = hero    end
    if thunder and not thunder:IsNull() then actors.THUNDER = thunder end

    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    quest:FixMovieSequenceCamera(true)

    quest:PlayCutscene("CS_GIBBETHILL_HERODUEL_FLEE", actors, {}, {}, true)

    quest:FixMovieSequenceCamera(false)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()

    if hasHero    and hero    and not hero:IsNull()    then hero:ReleaseControl()    end
    if hasThunder and thunder and not thunder:IsNull() then thunder:ReleaseControl() end

    if thunder and not thunder:IsNull() then
        quest:EntitySetCutsceneBehaviour(thunder, CUTSCENE_BEHAVIOUR_PAUSED)
    end
    S.OkToShowHealthBar       = true
    S.ThunderEnteredCaveFirst = true
end

function HeroDuelState.DuelLost(quest)
    local S = HeroDuelState
    S.ThunderDefeated = true

    local thunder = quest:GetThingWithScriptName("Thunder")
    local hero    = quest:GetHero()
    local hasThunder = Acquire(quest, thunder, SCRIPT_AI_PRIORITY_HIGHEST)
    local hasHero    = Acquire(quest, hero,    SCRIPT_AI_PRIORITY_HIGHEST)

    local actors = {}
    if hero    and not hero:IsNull()    then actors.HERO    = hero    end
    if thunder and not thunder:IsNull() then actors.THUNDER = thunder end

    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    quest:FixMovieSequenceCamera(true)

    if thunder and not thunder:IsNull() then
        quest:EntitySetCutsceneBehaviour(thunder, CUTSCENE_BEHAVIOUR_NOT_PAUSED)
    end

    local cs = quest:GetMasterGameState("WhisperKilledByHero")
        and "CS_GIBBETHILL_HERODUEL_END_W"
        or  "CS_GIBBETHILL_HERODUEL_END"
    quest:PlayCutscene(cs, actors, {}, {}, true)

    if thunder and not thunder:IsNull() then
        quest:EntitySetCutsceneBehaviour(thunder, CUTSCENE_BEHAVIOUR_PAUSED)
    end

    quest:FixMovieSequenceCamera(false)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()

    if hasHero    and hero    and not hero:IsNull()    then hero:ReleaseControl()    end
    if hasThunder and thunder and not thunder:IsNull() then thunder:ReleaseControl() end

    quest:GiveHeroExperience(HERO_DUEL_DEFEAT_THUNDER_XP)
    quest:GiveHeroMorality(HERO_DUEL_DEFEAT_THUNDER_MORALITY)
    quest:GiveHeroObject("OBJECT_TROPHY_THUNDER", -1, false)
    quest:SetMasterGameState("DefeatedThunder", true)

    if hero and not hero:IsNull() and thunder and not thunder:IsNull() then
        quest:SetEntityAsRegionFollowing(hero, thunder, false)
    end
    S.MissionSucceeded = true
    S.MissionOver      = true
end

function Init(quest)
    local S = HeroDuelState
    S.MissionSucceeded        = false
    S.MissionFailed           = false
    S.MissionOver             = false
    S.GotToExecutionTree      = false
    S.DuelStarted             = false
    S.ThunderDefeated         = false
    S.OkToShowHealthBar       = true
    S.ThunderEnteredCaveFirst = false
    S.OkToCheer               = false
    S.SupportThunder          = false
    S.StopSupportersCheering  = false
    S.SaidSurprisedLine       = false
    S.TimesHitSpectators      = 0
    S.MyHealth                = 0
end

function WatchForLeaving(quest)
    local S = HeroDuelState
    while not S.DuelStarted do
        if not quest:NewScriptFrame() then return end
    end

    local heroDied = false
    while true do
        local hero = quest:GetHero()
        if not hero or hero:IsNull() or not hero:IsAlive() then
            heroDied = true
            break
        end
        if S.MissionSucceeded then
            heroDied = false
            break
        end
        if not quest:NewScriptFrame() then return end
    end

    if heroDied then
        S.MissionFailed = true
        S.MissionOver   = true
        quest:SetMasterGameState("LostToThunder", true)
    end

    quest:SetQuestCardObjective("V_MayorsInvitation", "TEXT_QUEST_MAYORS_INVITATION_OBJECTIVE_09", "BowerstonePosh", "")
    S.CleanUpHeroDuel(quest)
end

function ShowEnemyHealth(quest)
    local S = HeroDuelState
    while not S.DuelStarted do
        if not quest:NewScriptFrame() then return end
    end

    local thunder = quest:GetThingWithScriptName("Thunder")
    if thunder and not thunder:IsNull() then
        quest:AddQuestInfoBarHealth(thunder, { R = 255, G = 255, B = 0, A = 255 }, "HUD_QUEST_ICON_THUNDER", 1.0)
    end
    quest:DisplayQuestInfo(true)

    while not S.ThunderDefeated do
        if not quest:NewScriptFrame() then return end
        if not quest:NewScriptFrame() then return end

        thunder = quest:GetThingWithScriptName("Thunder")
        if thunder and not thunder:IsNull() and thunder:IsAlive() then
            S.MyHealth = math.floor(quest:GetHealth(thunder))
        end

        if S.MissionSucceeded or S.MissionFailed then
            quest:DisplayQuestInfo(false)
            break
        end
    end
end

function WatchForHeroEnteringCave(quest)
    local S = HeroDuelState
    while not S.DuelStarted do
        if not quest:NewScriptFrame() then return end
    end

    while not quest:IsLevelLoaded("HeroDualAreaCave") and not S.MissionOver do
        if not quest:NewScriptFrame() then return end
    end
    if S.MissionOver then return end

    local thunder    = quest:GetThingWithScriptName("Thunder")
    local hasThunder = (thunder and not thunder:IsNull()) and thunder:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) or false
    local hero       = quest:GetHero()
    local hasHero    = Acquire(quest, hero, SCRIPT_AI_PRIORITY_HIGHEST)

    local actors = {}
    if thunder and not thunder:IsNull() then actors.THUNDER = thunder end
    if hero    and not hero:IsNull()    then actors.HERO    = hero    end

    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    quest:FixMovieSequenceCamera(true)

    if thunder and not thunder:IsNull() then
        quest:EntitySetCutsceneBehaviour(thunder, CUTSCENE_BEHAVIOUR_NOT_PAUSED)
    end

    local cs = S.ThunderEnteredCaveFirst
        and "CS_GIBBETHILL_HERODUEL_CAVESTART_1"
        or  "CS_GIBBETHILL_HERODUEL_CAVESTART_2"
    quest:PlayCutscene(cs, actors, {}, {}, true)

    if thunder and not thunder:IsNull() then
        quest:EntitySetCutsceneBehaviour(thunder, CUTSCENE_BEHAVIOUR_NOT_PAUSED)
    end

    quest:FixMovieSequenceCamera(false)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()

    if hasHero    and hero    and not hero:IsNull()    then hero:ReleaseControl()    end
    if hasThunder and thunder and not thunder:IsNull() then thunder:ReleaseControl() end
end

function DoMission(quest)
    local S = HeroDuelState
    while not quest:IsLevelLoaded("BowerstoneJail") do
        if not quest:NewScriptFrame() then return end
    end

    DuelChallenge(quest)
    quest:SetQuestCardObjective("V_MayorsInvitation", "TEXT_QUEST_MAYORS_INVITATION_OBJECTIVE_08", "ExecutionTree", "")

    if not WaitForLevelSafely(quest, "HeroDualArea") then return end

    S.GotToExecutionTree = true
    Duel(quest)
    S.DuelStarted = true
end

function Main(quest)
    local S = HeroDuelState

    if quest:GetMasterGameState("DefeatedThunder") or quest:GetMasterGameState("LostToThunder") then
        quest:SetTeleportingAsActive(false)
        S.CleanUpHeroDuel(quest)
    end

    quest:AddEntityBinding("Thunder",   "HeroDuel/Entities/Thunder")
    quest:AddEntityBinding("Spectator", "HeroDuel/Entities/Spectator")
    quest:FinalizeEntityBindings()

    quest:RemoveQuestCardFromGuild("Q_HangingTreeEvil")
    quest:RemoveQuestCardFromGuild("Q_HangingTreeGood")
    quest:SetQuestCardObjective("V_MayorsInvitation", "TEXT_QUEST_MAYORS_INVITATION_OBJECTIVE_07", "BowerstoneJail", "")

    if not WaitForLevelSafely(quest, "BowerstoneJail") then return end

    quest:CreateThread("WatchForLeaving")
    quest:CreateThread("ShowEnemyHealth")
    quest:CreateThread("WatchForHeroEnteringCave")
    quest:CreateThread("DoMission")
end
