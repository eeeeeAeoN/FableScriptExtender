-- UndeadRising quest script (ported from NScript::CQ_UndeadRisingScript)

local SCRIPT_AI_PRIORITY_HIGHEST = 5

UndeadRisingState = UndeadRisingState or {
    STATUS_NOT_ACTIVE   = 0,
    STATUS_GRUNT_BATTLE = 1,
    STATUS_BOSS_BATTLE  = 2,
    STATUS_FINISHED     = 3,

    NumberOfZombieTokens = 0,
    NumberOfBossKills    = 0,
    QuestStatus          = 0,
    HeroReachedCentre    = false,
    BossCutscenePlayed   = false,
    MissionSucceeded     = false,
    MissionFailed        = false,
    LightsActivated      = { false, false, false, false, false, false, false, false },
    ActivationPoints     = {},
    BossPoints           = {},
    SpectralStateByUID   = {},
}

function UndeadRisingState.GetQuestName(quest)
    local name = quest:GetActiveQuestName()
    if not name or name == "" then
        return "Q_UndeadRising"
    end
    return name
end

function UndeadRisingState.UpdateSpectralState(quest, thing, centre)
    if not thing or thing:IsNull() or not thing:IsAlive() then return end
    if not centre or centre:IsNull() then return end

    local inside = quest:IsDistanceBetweenThingsUnder(thing, centre, 6.0)
    local S = UndeadRisingState
    S.SpectralStateByUID = S.SpectralStateByUID or {}
    local uid = thing.GetUniqueID and thing:GetUniqueID() or 0
    if uid ~= 0 and S.SpectralStateByUID[uid] == inside then
        return
    end
    if uid ~= 0 then
        S.SpectralStateByUID[uid] = inside
    end

    quest:EntitySetAbleToBeEngagedInCombat(thing, inside)
    quest:EntitySetTargetable(thing, inside)
    quest:EntitySetAsDamageable(thing, inside)
    quest:EntitySetAsKillable(thing, inside, true)
    quest:EntitySetAlpha(thing, inside and 1.0 or 0.6, true)
    quest:EntitySetEvadeAllHits(thing, not inside)
    quest:SetIsPushableByHero(thing, inside)
    quest:EntitySetAsCollidableToThings(thing, inside)
    quest:SetIsThingForcePushable(thing, inside)
    quest:SetIsThingEpicSpellable(thing, inside)
end

function UndeadRisingState.ActivateNextLamp(quest)
    local S = UndeadRisingState
    if S.NumberOfZombieTokens >= #S.ActivationPoints then return end

    local chosen = nil
    for i = 1, 8 do
        if not S.LightsActivated[i] and S.ActivationPoints[i] and not S.ActivationPoints[i]:IsNull() then
            if quest:IsCameraPosOnScreen(S.ActivationPoints[i]:GetPos()) then
                chosen = i
                break
            end
        end
    end

    if not chosen then
        for i = 1, 8 do
            if not S.LightsActivated[i] and S.ActivationPoints[i] and not S.ActivationPoints[i]:IsNull() then
                chosen = i
                break
            end
        end
    end

    if chosen then
        S.LightsActivated[chosen] = true
        quest:CreateEffectAtPos("GRAVEYARD_CIRCLE_LIGHT_SMALL", S.ActivationPoints[chosen]:GetPos(), 0.0, false, false)
        S.NumberOfZombieTokens = S.NumberOfZombieTokens + 1
    end
end

local function Acquire(quest, thing)
    if not thing or thing:IsNull() then return false end
    while not thing:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() then return false end
    end
    return true
end

function Init(quest)
    local S = UndeadRisingState
    quest:AddQuestRegion(S.GetQuestName(quest), "Graveyard")

    S.NumberOfZombieTokens = 0
    S.NumberOfBossKills    = 0
    S.QuestStatus          = S.STATUS_NOT_ACTIVE
    S.HeroReachedCentre    = false
    S.BossCutscenePlayed   = false
    S.MissionSucceeded     = false
    S.MissionFailed        = false
    S.LightsActivated      = { false, false, false, false, false, false, false, false }
    S.ActivationPoints     = {}
    S.BossPoints           = {}
    S.SpectralStateByUID   = {}
end

function WatchForTermination(quest)
    local S = UndeadRisingState
    while not S.MissionFailed and not S.MissionSucceeded do
        if not quest:NewScriptFrame() then return end
    end

    local activeQuest = S.GetQuestName(quest)
    if S.MissionSucceeded then
        quest:SetQuestAsCompleted(activeQuest, false, false, false)
        quest:GiveHeroQuestCardDirectly("OBJECT_QUEST_CARD_PRISON_SECRET_PASSAGE", "Q_SecretPassage", false)
    else
        quest:SetQuestAsFailed(activeQuest, false, "", true)
    end
    quest:DeactivateQuestLater(activeQuest, 0)
end

function LampChecker(quest)
    local S = UndeadRisingState
    while not quest:IsLevelLoaded("GraveYard_2") do
        if not quest:NewScriptFrame() then return end
    end

    local pending = { false, false, false, false, false, false, false, false }

    while true do
        while quest:IsLevelLoaded("GraveYard_2") do
            if not quest:NewScriptFrame() then return end
        end
        while not quest:IsLevelLoaded("GraveYard_2") do
            if not quest:NewScriptFrame() then return end
        end

        local anyPending = false
        for i = 1, 8 do
            if S.LightsActivated[i] and S.ActivationPoints[i] and not S.ActivationPoints[i]:IsNull() then
                local fx = quest:CreateEffectAtPos("GRAVEYARD_CIRCLE_LIGHT_SMALL", S.ActivationPoints[i]:GetPos(), 0.0, false, false)
                if not fx or fx:IsNull() or not fx:IsAlive() then
                    pending[i] = true
                    anyPending = true
                end
            end
        end

        while anyPending and quest:IsLevelLoaded("GraveYard_2") do
            if not quest:NewScriptFrame() then return end
            quest:Pause(1.0)
            anyPending = false
            for i = 1, 8 do
                if pending[i] and S.ActivationPoints[i] and not S.ActivationPoints[i]:IsNull() then
                    local fx = quest:CreateEffectAtPos("GRAVEYARD_CIRCLE_LIGHT_SMALL", S.ActivationPoints[i]:GetPos(), 0.0, false, false)
                    if fx and not fx:IsNull() and fx:IsAlive() then
                        pending[i] = false
                    else
                        anyPending = true
                    end
                end
            end
        end

        if not quest:NewScriptFrame() then return end
    end
end

function Main(quest)
    local S = UndeadRisingState

    quest:AddEntityBinding("UndeadRisingFirefly",            "UndeadRising/Entities/UndeadRisingFirefly")
    quest:AddEntityBinding("UndeadRisingZombieAttacker",     "UndeadRising/Entities/UndeadRisingZombieAttacker")
    quest:AddEntityBinding("UndeadRisingZombieAttackerBoss", "UndeadRising/Entities/UndeadRisingZombieAttackerBoss")
    quest:AddEntityBinding("UndeadRisingBoss",               "UndeadRising/Entities/UndeadRisingBoss")
    quest:AddEntityBinding("UndeadRisingCentre",             "UndeadRising/Entities/UndeadRisingCentre")
    quest:FinalizeEntityBindings()

    while not quest:IsLevelLoaded("GraveYard_2") do
        if not quest:NewScriptFrame() then return end
    end

    quest:CreateThread("WatchForTermination")
    quest:CreateThread("LampChecker")

    local rock = quest:GetThingWithScriptName("UndeadRisingBigRock")
    local particleEffect = nil
    if rock and not rock:IsNull() then
        particleEffect = quest:CreateEffectAtPos("GRAVEYARD_SPARKLES_DOOR", rock:GetPos(), rock:GetAngleXY(), false, false)
    end

    local centre = quest:GetThingWithScriptName("UndeadRisingCentre")
    local startObject = nil
    if centre and not centre:IsNull() then
        startObject = quest:CreateEffectAtPos("GRAVEYARD_PORTAL_IDLE", centre:GetPos(), 0.0, false, false)
    end

    -- Wait until hero reaches the circle centre
    while not S.HeroReachedCentre do
        if not quest:NewScriptFrame() then return end
        while not quest:IsLevelLoaded("GraveYard_2") do
            if not quest:NewScriptFrame() then return end
        end

        if not particleEffect or particleEffect:IsNull() or not particleEffect:IsAlive() then
            rock = quest:GetThingWithScriptName("UndeadRisingBigRock")
            if rock and not rock:IsNull() then
                particleEffect = quest:CreateEffectAtPos("GRAVEYARD_SPARKLES_DOOR", rock:GetPos(), rock:GetAngleXY(), false, false)
            end
        end

        if not startObject or startObject:IsNull() or not startObject:IsAlive() then
            centre = quest:GetThingWithScriptName("UndeadRisingCentre")
            if centre and not centre:IsNull() then
                startObject = quest:CreateEffectAtPos("GRAVEYARD_PORTAL_IDLE", centre:GetPos(), 0.0, false, false)
            end
        end
    end

    -- Intro cutscene & transition to grunt battle
    quest:SetQuestCardObjective("Q_OpeningGraveyardSecretPassage", "TEXT_QUEST_GRAVEYARD_SECRET_PASSAGE_OBJECTIVE_06", "", "Graveyard")
    S.QuestStatus = S.STATUS_GRUNT_BATTLE

    local hero    = quest:GetHero()
    local hasHero = Acquire(quest, hero)
    if startObject and not startObject:IsNull() then
        quest:RemoveThing(startObject, false, true)
    end

    local introActors = {}
    if hero and not hero:IsNull() then introActors.HERO = hero end
    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    quest:PlayCutscene("CS_UNDEADRISING_INTRO", introActors, {}, {}, true)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    if hasHero and hero and not hero:IsNull() then hero:ReleaseControl() end

    S.ActivationPoints = quest:GetAllThingsWithScriptName("UndeadRisingActivationPoint") or {}
    S.BossPoints       = quest:GetAllThingsWithScriptName("UndeadRisingBoss") or {}

    while S.NumberOfZombieTokens < #S.ActivationPoints do
        if not quest:NewScriptFrame() then return end
    end

    -- Boss battle phase
    S.QuestStatus = S.STATUS_BOSS_BATTLE

    local grunts = quest:GetAllThingsWithScriptName("UndeadRisingZombieAttacker")
    if grunts then
        for _, z in ipairs(grunts) do
            if z and not z:IsNull() and z:IsAlive() then
                quest:ModifyThingHealth(z, -quest:GetHealth(z) - 10.0, false)
            end
        end
    end

    quest:Pause(0.1)

    local bosses = quest:GetAllThingsWithScriptName("UndeadRisingZombieAttackerBoss") or {}
    local b0 = bosses[1]
    local b1 = bosses[2]
    local b2 = bosses[3]
    local hasB0 = Acquire(quest, b0)
    local hasB1 = Acquire(quest, b1)
    local hasB2 = Acquire(quest, b2)
    hero    = quest:GetHero()
    hasHero = Acquire(quest, hero)

    local bossActors = {}
    if hero and not hero:IsNull() then bossActors.HERO = hero end
    if b0   and not b0:IsNull()   then bossActors.BOSS0 = b0 end
    if b1   and not b1:IsNull()   then bossActors.BOSS1 = b1 end
    if b2   and not b2:IsNull()   then bossActors.BOSS2 = b2 end

    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    quest:PlayCutscene("CS_UNDEADRISING_BOSSES", bossActors, {}, {}, true)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()

    if hasHero and hero and not hero:IsNull() then hero:ReleaseControl() end
    quest:Pause(0.5)
    if hasB2 and b2 and not b2:IsNull() then b2:ReleaseControl() end
    if hasB1 and b1 and not b1:IsNull() then b1:ReleaseControl() end
    if hasB0 and b0 and not b0:IsNull() then b0:ReleaseControl() end

    S.BossCutscenePlayed = true

    while S.NumberOfBossKills < #S.BossPoints do
        if not quest:NewScriptFrame() then return end
    end

    -- Exit cutscene & completion
    rock = quest:GetThingWithScriptName("UndeadRisingBigRock")
    if rock and not rock:IsNull() then
        quest:SetThingPersistent(rock, true)
    end

    hero    = quest:GetHero()
    hasHero = Acquire(quest, hero)
    local exitActors = {}
    if hero and not hero:IsNull() then exitActors.HERO = hero end

    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    quest:PlayCutscene("CS_UNDEADRISING_EXIT", exitActors, {}, {}, true)

    if particleEffect and not particleEffect:IsNull() then
        quest:RemoveThing(particleEffect, false, true)
    end

    S.QuestStatus      = S.STATUS_FINISHED
    S.MissionSucceeded = true

    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    if hasHero and hero and not hero:IsNull() then hero:ReleaseControl() end

    while true do
        if not quest:NewScriptFrame() then return end
    end
end
