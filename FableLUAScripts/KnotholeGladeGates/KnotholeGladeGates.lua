-- KnotholeGladeGates quest script (ported from NScript::CV_KnotholeGladeGatesScript)

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local EXPERIENCE_GRANT_LARGE     = 100
local WBK_RENOWN_AWARD_FOR_GATES = 50

KnotholeGladeGatesState = KnotholeGladeGatesState or {
    MissionSucceeded     = false,
    MissionFailed        = false,
    MissionOver          = false,
    Cutscene1Start       = false,
    HeroAlertedToProblem = false,
    GatesOpened          = false,
    SaidBefore           = false,
    HeroKilledAVillager  = false,
    IntroductionFinished = false,
    BalvsKilled          = false,
    CutsceneStarting     = false,
    Mentioned            = false,
    ToldSuccess          = false,
    BalvKillCount        = 0,
    TheGate              = nil,
    FirstBalvDead        = false,
}

function KnotholeGladeGatesState.GetQuestName(quest)
    local name = quest:GetActiveQuestName()
    if not name or name == "" then
        return "V_KnotholeGladeGates"
    end
    return name
end

local function Acquire(quest, thing, priority)
    if not thing or thing:IsNull() then return false end
    while not thing:AcquireControl(priority) do
        if not quest:NewScriptFrame() then return false end
    end
    return true
end

function WatchForTermination(quest)
    local S = KnotholeGladeGatesState
    while not S.MissionFailed and not S.MissionSucceeded do
        if not quest:NewScriptFrame() then return end
    end
    quest:DeactivateQuestLater(S.GetQuestName(quest), 0)
end

function WatchForGates(quest)
    local S = KnotholeGladeGatesState
    while true do
        if quest:GetMasterGameState("GatesRequireClosing") then
            if S.TheGate and not S.TheGate:IsNull() then
                quest:CloseDoor(S.TheGate)
            end
            quest:SetMasterGameState("GatesRequireClosing", false)
        end
        if quest:GetMasterGameState("GatesRequireOpening") then
            if S.TheGate and not S.TheGate:IsNull() then
                quest:OpenDoor(S.TheGate)
            end
            quest:SetMasterGameState("GatesRequireOpening", false)
        end
        if not quest:NewScriptFrame() then return end
    end
end

function DoPanicBanter(quest)
    local S       = KnotholeGladeGatesState
    local lookout = quest:GetThingWithScriptName("KG_GateGuard")

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and S.TheGate and not S.TheGate:IsNull()
           and quest:IsDistanceBetweenThingsUnder(hero, S.TheGate, 30.0) then
            break
        end
        if not quest:NewScriptFrame() then return end
    end

    while not S.HeroAlertedToProblem do
        if math.random(0, 299) == 0 and lookout and not lookout:IsNull() and lookout:IsAlive() then
            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                local cid = quest:AddNewConversation(lookout, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, "TEXT_QST_050_GUARD_STOP_COMPLAINING", lookout, hero, false)
            end
        end
        if not quest:NewScriptFrame() then return end
    end
end

function WatchForCutscene1(quest)
    local S       = KnotholeGladeGatesState
    local lookout = quest:GetThingWithScriptName("KG_GateGuard")

    if lookout and not lookout:IsNull() then
        quest:SetIsPushableByHero(lookout, false)
        quest:SetIsThingForcePushable(lookout, false)
        quest:EntitySetAsKillable(lookout, false, true)
    end

    while not S.BalvsKilled do
        if not quest:NewScriptFrame() then return end
    end

    S.CutsceneStarting = true
    local chief   = quest:GetThingWithScriptName("KG_Chief")
    local hero    = quest:GetHero()
    lookout       = quest:GetThingWithScriptName("KG_GateGuard")

    local hasHero    = Acquire(quest, hero,    SCRIPT_AI_PRIORITY_HIGHEST)
    local hasChief   = Acquire(quest, chief,   SCRIPT_AI_PRIORITY_HIGHEST)
    local hasLookout = Acquire(quest, lookout, SCRIPT_AI_PRIORITY_HIGHEST)

    local actors = {}
    if hero    and not hero:IsNull()    then actors.HERO    = hero    end
    if chief   and not chief:IsNull()   then actors.CHIEF   = chief   end
    if lookout and not lookout:IsNull() then actors.LOOKOUT = lookout end

    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    quest:FixMovieSequenceCamera(true)
    quest:PlayCutscene("CS_KNOTHOLEGATES_BALVSKILLED", actors, {}, {}, true)
    quest:FixMovieSequenceCamera(false)

    S.GatesOpened = true
    S.SaidBefore  = true

    quest:GiveHeroExperience(EXPERIENCE_GRANT_LARGE)
    quest:GiveHeroRenownPoints(WBK_RENOWN_AWARD_FOR_GATES)

    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()

    if hasLookout and lookout and not lookout:IsNull() then lookout:ReleaseControl() end
    if hasHero    and hero    and not hero:IsNull()    then hero:ReleaseControl()    end
    if hasChief   and chief   and not chief:IsNull()   then chief:ReleaseControl()   end

    if lookout and not lookout:IsNull() and lookout:IsAlive() then
        quest:RemoveThing(lookout, false, true)
    end
end

local function DoInitialBalverineAttack(quest)
    local S       = KnotholeGladeGatesState
    local startPt = quest:GetThingWithScriptName("KGG_FirstBalverinePoint")
    local pos     = (startPt and not startPt:IsNull()) and startPt:GetPos() or { x = 0, y = 0, z = 0 }

    quest:CreateCreature("CREATURE_BALVERINE_01", pos, "KGG_SurpriseBalverine")
    if S.TheGate and not S.TheGate:IsNull() then
        quest:PlayCriteriaSoundOnThing(S.TheGate, "KNG_HORN")
    end

    S.FirstBalvDead = false
    while not S.FirstBalvDead do
        if not quest:NewScriptFrame() then return false end
    end

    local villager       = quest:GetRandomThingWithScriptName("KGG_VillagerOutside")
    local hasAliveTarget = (villager and not villager:IsNull() and villager:IsAlive())
    local target         = quest:GetHero()

    if hasAliveTarget and target and not target:IsNull() then
        quest:EntitySetAsOpinionSourceByString(target, "OPINION_SOURCE_INANIMATE_EVIL_HIGH")
    end

    while true do
        local p = (startPt and not startPt:IsNull()) and startPt:GetPos() or pos
        if not quest:IsCameraPosOnScreen(p) and quest:IsHeroControlledByPlayer() then
            break
        end
        if not quest:NewScriptFrame() then
            if hasAliveTarget and target and not target:IsNull() then
                quest:EntityUnsetAsOpinionSource(target, true)
            end
            return false
        end
    end

    local p        = (startPt and not startPt:IsNull()) and startPt:GetPos() or pos
    local attacker = quest:CreateCreatureNearby("CREATURE_BALVERINE_01", p, 0.5, "KGG_MurdererBalverine")
    if S.TheGate and not S.TheGate:IsNull() then
        quest:PlayCriteriaSoundOnThing(S.TheGate, "KNG_HORN")
    end

    if attacker and not attacker:IsNull() then
        quest:SetThingPersistent(attacker, true)
        target = quest:GetHero()
        if target and not target:IsNull() then
            quest:GiveThingBestEnemyTarget(attacker, target)
        end
        if hasAliveTarget then
            quest:EntitySetAsOpinionSourceByString(attacker, "OPINION_SOURCE_INANIMATE_EVIL_HIGH")
        end
    end

    S.IntroductionFinished = true

    while attacker and not attacker:IsNull() and attacker:IsAlive() do
        if not quest:NewScriptFrame() then
            if hasAliveTarget and target and not target:IsNull() then
                quest:EntityUnsetAsOpinionSource(target, true)
            end
            return false
        end
    end

    if hasAliveTarget then
        target = quest:GetHero()
        if target and not target:IsNull() then
            quest:EntityUnsetAsOpinionSource(target, true)
        end
    end
    return true
end

local function ControlMainBalverines(quest)
    local S   = KnotholeGladeGatesState
    local b2m = quest:GetThingWithScriptName("KGG_Balv1")
    local pos = (b2m and not b2m:IsNull()) and b2m:GetPos() or { x = 0, y = 0, z = 0 }

    local target      = quest:GetRandomThingWithScriptName("KGG_VillagerOutside")
    local useVillager = (target and not target:IsNull() and target:IsAlive())

    while true do
        local p = (b2m and not b2m:IsNull()) and b2m:GetPos() or pos
        if not quest:IsCameraPosOnScreen(p) then break end
        if not quest:NewScriptFrame() then return false end
    end

    local p    = (b2m and not b2m:IsNull()) and b2m:GetPos() or pos
    local balv = quest:CreateCreatureNearby("CREATURE_BALVERINE_01", p, 6.0, "KGG_Balverine")
    if S.TheGate and not S.TheGate:IsNull() then
        quest:PlayCriteriaSoundOnThing(S.TheGate, "KNG_HORN")
    end

    if balv and not balv:IsNull() then
        quest:SetThingPersistent(balv, true)
        if useVillager then
            quest:GiveThingBestEnemyTarget(balv, target)
            quest:EntitySetAsOpinionSourceByString(balv, "OPINION_SOURCE_INANIMATE_EVIL_HIGH")
        else
            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                quest:GiveThingBestEnemyTarget(balv, hero)
            end
        end
    end

    while balv and not balv:IsNull() and balv:IsAlive() do
        if not quest:NewScriptFrame() then return false end
    end
    return true
end

local function PhaseOne(quest)
    local S = KnotholeGladeGatesState
    quest:CreateThread("DoPanicBanter")

    if not DoInitialBalverineAttack(quest) then return false end
    for _ = 1, 2 do
        if not ControlMainBalverines(quest) then return false end
    end

    S.BalvsKilled = true
    while not S.GatesOpened do
        if not quest:NewScriptFrame() then return false end
    end
    return true
end

local function EndMission(quest)
    local villagers = quest:GetAllThingsWithScriptName("WB_Villager")
    if villagers then
        local removeCount = math.ceil(#villagers / 2)
        for i = #villagers, #villagers - removeCount + 1, -1 do
            local v = villagers[i]
            if v and not v:IsNull() then
                quest:RemoveThing(v, false, true)
            end
        end
    end

    local runner = quest:GetThingWithScriptName("KGG_GuardRunner")
    if runner and not runner:IsNull() then
        quest:RemoveThing(runner, false, true)
    end
    local guard = quest:GetThingWithScriptName("KG_GateGuard")
    if guard and not guard:IsNull() and guard:IsAlive() then
        quest:RemoveThing(guard, false, true)
    end
    local horn = quest:GetThingWithScriptName("WB_HornBlower")
    if horn and not horn:IsNull() then
        quest:RemoveThing(horn, false, true)
    end

    KnotholeGladeGatesState.MissionSucceeded = true
end

function DoMission(quest)
    local S = KnotholeGladeGatesState

    while not quest:IsLevelLoaded("KnotholeGlade") do
        if not quest:NewScriptFrame() then return end
    end

    S.TheGate = quest:GetThingWithScriptName("KG_Gate")
    if S.TheGate and not S.TheGate:IsNull() then
        quest:CloseDoor(S.TheGate)
    end

    quest:CreateThread("WatchForGates")
    quest:CreateThread("WatchForCutscene1")

    if not PhaseOne(quest) then return end
    if not quest:NewScriptFrame() then return end

    if not S.MissionFailed then
        EndMission(quest)
    end
end

function Main(quest)
    local S = KnotholeGladeGatesState
    S.MissionSucceeded     = false
    S.MissionFailed        = false
    S.MissionOver          = false
    S.Cutscene1Start       = false
    S.HeroAlertedToProblem = false
    S.GatesOpened          = false
    S.SaidBefore           = false
    S.HeroKilledAVillager  = false
    S.IntroductionFinished = false
    S.BalvsKilled          = false
    S.CutsceneStarting     = false
    S.Mentioned            = false
    S.ToldSuccess          = false
    S.BalvKillCount        = 0
    S.TheGate              = nil
    S.FirstBalvDead        = false

    quest:AddEntityBinding("KGG_VillagerOutside",   "KnotholeGladeGates/Entities/KGG_VillagerOutside")
    quest:AddEntityBinding("KGG_SurpriseBalverine", "KnotholeGladeGates/Entities/KGG_SurpriseBalverine")
    quest:FinalizeEntityBindings()

    quest:CreateThread("WatchForTermination")
    quest:CreateThread("DoMission")
end
