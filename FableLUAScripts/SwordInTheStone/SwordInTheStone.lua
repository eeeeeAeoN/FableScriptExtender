-- SwordInTheStone quest script (ported from NScript::CV_SwordInTheStoneScript)

local HERO_STAT_STRENGTH_PHYSIQUE  = 0
local HERO_STAT_STRENGTH_HEALTH    = 1
local HERO_STAT_STRENGTH_TOUGHNESS = 2
local SCRIPT_AI_PRIORITY_HIGHEST   = 5

local SWORD_SUCCESS_RENOWN = 100
local PHYSIQUE_CHANGE_REQ  = 5
local TOUGHNESS_CHANGE_REQ = 3
local HEALTH_CHANGE_REQ    = 2

SwordInTheStoneState = SwordInTheStoneState or {
    HeroHasBeenToldSwordLegend  = false,
    SwordRemovalAttemptCount    = 0,
    HeroStrengthPhysique        = 0,
    HeroStrengthToughness       = 0,
    HeroStrengthHealth          = 0,
    SwordInTheStoneIntroComplete = false,
    StatsInitialised            = false,

    SwordCutscene               = false,
    HeroHasTakenSword           = false,
    HeroCongratulated           = false,
    CrowdDisperse               = false,
    AttackedByHero              = false,
    CrowdAttemptingToPullSword  = false,
    CrowdSwordPullActive        = false,
    CrowdMemberPullingCurrent   = nil,
    CrowdSwordTimer             = nil,
    DeathWatchActive            = false,
}

function SwordInTheStoneState.GetQuestName(quest)
    local name = quest:GetActiveQuestName()
    if not name or name == "" then
        return "V_SwordInTheStone"
    end
    return name
end

function SwordInTheStoneState.ResetCrowdSwordTimer(quest)
    local S = SwordInTheStoneState
    if S.CrowdSwordTimer then
        quest:SetTimer(S.CrowdSwordTimer, math.random(10, 15))
    end
end

function Init(quest)
    local S = SwordInTheStoneState
    S.HeroHasBeenToldSwordLegend   = false
    S.SwordRemovalAttemptCount     = 0
    S.HeroStrengthPhysique         = 0
    S.HeroStrengthToughness        = 0
    S.HeroStrengthHealth           = 0
    S.SwordInTheStoneIntroComplete = false
    S.StatsInitialised             = false
    S.SwordCutscene                = false
    S.HeroHasTakenSword            = false
    S.HeroCongratulated            = false
    S.CrowdDisperse                = false
    S.AttackedByHero               = false
    S.CrowdAttemptingToPullSword   = false
    S.CrowdSwordPullActive         = false
    S.CrowdMemberPullingCurrent    = nil
    S.DeathWatchActive             = false

    if not S.CrowdSwordTimer then
        S.CrowdSwordTimer = quest:RegisterTimer()
    end
    quest:SetTimer(S.CrowdSwordTimer, 5)
end

function OnPersist(quest, context)
    local S = SwordInTheStoneState
    S.HeroHasBeenToldSwordLegend   = quest:PersistTransferBool(context, "HeroHasBeenToldSwordLegend",   S.HeroHasBeenToldSwordLegend)
    S.SwordRemovalAttemptCount     = quest:PersistTransferInt(context,  "SwordRemovalAttemptCount",     S.SwordRemovalAttemptCount)
    S.HeroStrengthPhysique         = quest:PersistTransferInt(context,  "HeroStrengthPhysique",         S.HeroStrengthPhysique)
    S.HeroStrengthToughness        = quest:PersistTransferInt(context,  "HeroStrengthToughness",        S.HeroStrengthToughness)
    S.HeroStrengthHealth           = quest:PersistTransferInt(context,  "HeroStrengthHealth",           S.HeroStrengthHealth)
    S.SwordInTheStoneIntroComplete = quest:PersistTransferBool(context, "SwordInTheStoneIntroComplete", S.SwordInTheStoneIntroComplete)
    S.StatsInitialised             = quest:PersistTransferBool(context, "StatsInitialised",             S.StatsInitialised)
end

local function SwordPullCutscene(quest)
    local S = SwordInTheStoneState

    if not S.StatsInitialised then
        S.HeroStrengthPhysique  = quest:GetHeroStatLevel(HERO_STAT_STRENGTH_PHYSIQUE)
        S.HeroStrengthToughness = quest:GetHeroStatLevel(HERO_STAT_STRENGTH_TOUGHNESS)
        S.HeroStrengthHealth    = quest:GetHeroStatLevel(HERO_STAT_STRENGTH_HEALTH)
        S.StatsInitialised      = true
    end

    local curPhys   = quest:GetHeroStatLevel(HERO_STAT_STRENGTH_PHYSIQUE)
    local maxPhys   = quest:GetHeroStatMax(HERO_STAT_STRENGTH_PHYSIQUE)
    local okPhys    = ((curPhys - S.HeroStrengthPhysique) >= PHYSIQUE_CHANGE_REQ) or (curPhys == maxPhys)

    local curTough  = quest:GetHeroStatLevel(HERO_STAT_STRENGTH_TOUGHNESS)
    local maxTough  = quest:GetHeroStatMax(HERO_STAT_STRENGTH_TOUGHNESS)
    local okTough   = ((curTough - S.HeroStrengthToughness) >= TOUGHNESS_CHANGE_REQ) or (curTough == maxTough)

    local curHealth = quest:GetHeroStatLevel(HERO_STAT_STRENGTH_HEALTH)
    local maxHealth = quest:GetHeroStatMax(HERO_STAT_STRENGTH_HEALTH)
    local okHealth  = ((curHealth - S.HeroStrengthHealth) >= HEALTH_CHANGE_REQ) or (curHealth == maxHealth)

    local allMet = okPhys and okTough and okHealth

    local hero = quest:GetHero()
    local hasHero = false
    if hero and not hero:IsNull() then
        hasHero = hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST)
    end

    local actors = {}
    if hero and not hero:IsNull() then actors.HERO = hero end

    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)

    local sword = quest:GetThingWithScriptName("SwordOfStrength")
    if allMet then
        if sword and not sword:IsNull() then
            quest:MiniMapRemoveMarker(sword)
        end
        quest:PlayCutscene("CS_SWORDINSTONE_SUCCEED", actors, {}, {}, true)

        sword = quest:GetThingWithScriptName("SwordOfStrength")
        if sword and not sword:IsNull() and sword:IsAlive() then
            quest:RemoveThing(sword, false, true)
        end

        local crowd = quest:GetAllThingsWithScriptName("SwordCrowd")
        if crowd and #crowd > 0 then
            quest:GiveHeroRenownPoints(SWORD_SUCCESS_RENOWN)
        end
        S.HeroHasTakenSword = true
    else
        quest:PlayCutscene("CS_SWORDINSTONE_FAIL", actors, {}, {}, true)

        local crowd = quest:GetAllThingsWithScriptName("SwordCrowd")
        local speaker = (crowd and #crowd > 0) and crowd[1] or nil
        if speaker and not speaker:IsNull() and speaker:IsAlive() then
            local failLine
            if not okPhys then
                failLine = "TEXT_QST_062_FAILURE_PHYSIQUE"
            elseif not okTough then
                failLine = "TEXT_QST_062_FAILURE_TOUGHNESS"
            elseif not okHealth then
                failLine = "TEXT_QST_062_FAILURE_HEALTH"
            end

            if failLine and hero and not hero:IsNull() then
                local cid = quest:AddNewConversation(speaker, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, failLine, speaker, hero, false)
            end
        end
    end

    if hasHero and hero and not hero:IsNull() then
        hero:ReleaseControl()
    end
    quest:CameraDefault()
    S.SwordRemovalAttemptCount = S.SwordRemovalAttemptCount + 1
    S.SwordCutscene = false

    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
end

function WatchForSwordPickup(quest)
    local S = SwordInTheStoneState
    while true do
        if S.SwordCutscene then
            quest:Pause(0.2)
            SwordPullCutscene(quest)
        end
        if not quest:NewScriptFrame() then return end
    end
end

function WatchForDeathDuringSwordPull(quest)
    local S   = SwordInTheStoneState
    local moi = S.CrowdMemberPullingCurrent
    if not moi or moi:IsNull() or not moi:IsAlive() then return end
    if not quest:NewScriptFrame() then return end

    while S.DeathWatchActive and moi and not moi:IsNull() and moi:IsAlive() do
        local interrupted = moi:MsgIsKilledBy("")
            or moi:MsgIsHitBy("SCRIPT_NAME_HERO")
            or moi:MsgIsHitByAnyAggressiveSpecialAbilityFrom("SCRIPT_NAME_HERO")

        if interrupted then
            local acquired = moi:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST)
            if acquired then
                moi:ClearCommands()
                moi:ReleaseControl()
            end
            S.CrowdAttemptingToPullSword = false
            S.CrowdSwordPullActive       = false
            local sword = quest:GetThingWithScriptName("SwordOfStrength")
            if sword and not sword:IsNull() then
                quest:SetThingAsUsable(sword, true)
            end
            S.ResetCrowdSwordTimer(quest)
            return
        end

        if not quest:NewScriptFrame() then return end
    end
end

function Main(quest)
    local S = SwordInTheStoneState
    if not S.CrowdSwordTimer then
        S.CrowdSwordTimer = quest:RegisterTimer()
        quest:SetTimer(S.CrowdSwordTimer, 5)
    end

    quest:AddEntityBinding("SwordOfStrength", "SwordInTheStone/Entities/SwordOfStrength")
    quest:AddEntityBinding("SwordCrowd",      "SwordInTheStone/Entities/SwordCrowd")
    quest:FinalizeEntityBindings()

    while true do
        local loaded = quest:MsgOnRegionLoaded()
        if type(loaded) == "string" and string.find(loaded, "Witchwood", 1, true) then
            break
        end
        if quest:IsRegionLoaded("Witchwood3") then
            break
        end
        if not quest:NewScriptFrame() then return end
    end

    if not S.SwordInTheStoneIntroComplete then
        quest:HeroReceiveMessageFromGuildMaster("TEXT_QST_062_GM_INTRO", "", true, true)
        S.SwordInTheStoneIntroComplete = true
    end

    quest:CreateThread("WatchForSwordPickup")

    while not S.HeroHasTakenSword do
        if not quest:NewScriptFrame() then return end
    end

    local activeQuest = S.GetQuestName(quest)
    quest:SetMasterGameState("SwordInTheStoneComplete", true)
    quest:SetQuestAsCompleted(activeQuest, false, false, false)

    while quest:IsRegionLoaded("Witchwood3") do
        if not quest:NewScriptFrame() then return end
    end

    quest:DeactivateQuestLater(activeQuest, 0)
end
