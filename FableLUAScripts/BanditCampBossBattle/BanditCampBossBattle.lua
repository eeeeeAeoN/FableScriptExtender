-- BanditCampBossBattle quest script (ported from NScript::CQ_BanditCampBossBattleScript)

local SCRIPT_AI_PRIORITY_HIGHEST      = 5
local HERO_ABILITY_SUMMON_SPELL       = 10
local HERO_ABILITY_GHOST_SWORD_SPELL  = 15
local MUSIC_SET_NULL                  = 1
local MUSIC_SET_BOSS                  = 0x17
local MUSIC_SET_CUTSCENE_TWINBLADE    = 0x30
local MUSIC_SET_CUTSCENE_THERESA_01   = 0x31
local MUSIC_SET_CUTSCENE_THERESA_02   = 0x32

local BAC_RENOWN_AWARD                = 50
local BAC_HOSTAGE_MORALITY_GAIN       = 0.03
local BAC_SINGLE_HOSTAGE_MORALITY_LOSS = -0.01
local BAC_DOUBLE_HOSTAGE_MORALITY_LOSS = -0.02
local BAC_ENEMIES_FIRST_AREA          = 12
local BAC_ENEMIES_SECOND_AREA         = 12
local BAC_THERESA_XP_GIFT             = 10000
local BAC_TWINBLADE_KILLED_MORALITY   = -0.06
local BAC_TWINBLADE_SAVED_MORALITY    = 0.06

local REGIONS = {
    "BanditCampPathEntrance",
    "BanditCampEntrance",
    "BanditCampPath1",
    "BanditCampCentre",
    "BanditCampBoss",
    "DemonDoor_BanditCampPath",
}

BanditCampBossBattleConstants = {
    BAC_AssassinGoldAmount    = 2000,
    BAC_ForgerGoldAmount      = 1000,
    EXPERIENCE_GRANT_SMALL    = 10,
    EXPERIENCE_GRANT_MEDIUM   = 50,
    EXPERIENCE_GRANT_LARGE    = 100,
}

BanditCampBossBattleState = BanditCampBossBattleState or {
    AttackedOuterGateGuards    = false,
    AttackedGate2OuterGuard    = false,
    AttackedGate3OuterGuard    = false,
    Gate1Open                  = false,
    Gate2Open                  = false,
    Gate3Open                  = false,
    HostagesRescued            = false,
    HostageKilled              = false,
    ItsAllOver                 = false,
    TheresaFrescoShown         = false,
    BanditKingFightStarted     = false,
    BanditKingFightEnded       = false,
    BanditKingCrowdSpawn       = false,
    KingHealth                 = 0,
    SpokenToSecondGuard        = false,
    MissionSucceeded           = false,
    MissionFailed              = false,
    Gate1Passed                = false,
    AssassinsUnderAttack       = false,
    AssassinsGoneMental        = false,
    AssassinCutsceneTriggered  = false,
    TalkedToAssassin           = false,
    PlayGuardTooCloseCutscene  = false,
    TwinBladeKilled            = false,
    TwinBladeAttacked          = false,
    AngryBanditNeeded          = 0,
    BanditsNeededForCutscene   = false,
    PubGameChatted             = false,

    PendingGateDelay           = 2.0,
    PendingGateDoor            = "Gate2Outer",
}

function BanditCampBossBattleState.GetQuestName(quest)
    return "Q_BanditCampBossBattle"
end

local function Acquire(quest, thing, priority)
    if not thing or thing:IsNull() then return false end
    while not thing:AcquireControl(priority) do
        if not quest:NewScriptFrame() then return false end
    end
    return true
end

local function CountKillsThisFrame(quest)
    local count = 0
    local hero  = quest:GetHero()
    if hero and not hero:IsNull() then
        local hk = hero:MsgGetThingsKilled()
        if hk then count = count + #hk end

        local followers = quest:GetFollowingEntityList(hero)
        if followers then
            for _, f in ipairs(followers) do
                if f and not f:IsNull() then
                    local fk = f:MsgGetThingsKilled()
                    if fk then count = count + #fk end
                end
            end
        end
    end

    local summons = quest:GetHeroSummonedCreaturesList()
    if summons then
        for _, s in ipairs(summons) do
            if s and not s:IsNull() then
                local sk = s:MsgGetThingsKilled()
                if sk then count = count + #sk end
            end
        end
    end
    return count
end

local function TriggerDefensiveBandits(quest)
    local hero   = quest:GetHero()
    local guards = quest:GetAllThingsWithScriptName("DefensiveGuardBandit")
    if guards and hero and not hero:IsNull() then
        for _, b in ipairs(guards) do
            if b and not b:IsNull() and b:IsAlive() then
                quest:GiveThingBestEnemyTarget(b, hero)
            end
        end
    end
    local leaderSpawn = quest:GetThingWithScriptName("DefensiveGuardLeader")
    if leaderSpawn and not leaderSpawn:IsNull() and hero and not hero:IsNull() then
        local leader = quest:CreateCreature("CREATURE_BANDIT_LEADER_LEVEL2", leaderSpawn:GetPos(), "")
        if leader and not leader:IsNull() then
            quest:GiveThingBestEnemyTarget(leader, hero)
        end
    end
end

function Init(quest)
    local S           = BanditCampBossBattleState
    local activeQuest = S.GetQuestName(quest)

    for _, reg in ipairs(REGIONS) do
        quest:AddQuestRegion(activeQuest, reg)
    end

    S.AttackedOuterGateGuards   = false
    S.AttackedGate2OuterGuard   = false
    S.AttackedGate3OuterGuard   = false
    S.Gate1Open                 = false
    S.Gate2Open                 = false
    S.Gate3Open                 = false
    S.HostagesRescued           = false
    S.HostageKilled             = false
    S.ItsAllOver                = false
    S.TheresaFrescoShown        = false
    S.BanditKingFightStarted    = false
    S.BanditKingFightEnded      = false
    S.BanditKingCrowdSpawn      = false
    S.KingHealth                = 0
    S.SpokenToSecondGuard       = false
    S.MissionSucceeded          = false
    S.MissionFailed             = false
    S.Gate1Passed               = false
    S.AssassinsUnderAttack      = false
    S.AssassinsGoneMental       = false
    S.AssassinCutsceneTriggered = false
    S.TalkedToAssassin          = false
    S.PlayGuardTooCloseCutscene = false
    S.TwinBladeKilled           = false
    S.TwinBladeAttacked         = false
    S.AngryBanditNeeded         = 0
    S.BanditsNeededForCutscene  = false
    S.PubGameChatted            = false
end

function OpenGate(quest)
    local S = BanditCampBossBattleState
    quest:Pause(S.PendingGateDelay)
    local door = quest:GetThingWithScriptName(S.PendingGateDoor)
    if door and not door:IsNull() then
        quest:OpenDoor(door)
    end
end

function WatchForBanditCampGates(quest)
    while true do
        if quest:IsRegionLoaded("BanditCampCentre") then
            local door = quest:GetThingWithScriptName("Gate2Inner")
            if door and not door:IsNull() then
                quest:OpenDoor(door)
            end
            while quest:IsRegionLoaded("BanditCampCentre") do
                if not quest:NewScriptFrame() then return end
            end
        end
        if not quest:NewScriptFrame() then return end
    end
end

function WatchForTermination(quest)
    local S = BanditCampBossBattleState
    while not S.MissionFailed and not S.MissionSucceeded do
        if not quest:NewScriptFrame() then return end
    end

    local activeQuest = S.GetQuestName(quest)
    quest:DeactivateQuest("Q_BanditCamp_Barriers", 0)
    if S.MissionSucceeded then
        quest:SetQuestAsCompleted(activeQuest, false, false, false)
        quest:SetPrizeTavernTable(true)
        quest:Pause(1.0)
        quest:FadeScreenIn()
    else
        quest:SetQuestAsFailed(activeQuest, false, "", true)
    end
    quest:DeactivateQuestLater(activeQuest, 0)
end

function CheckForFirstAreaMassacre(quest)
    local S = BanditCampBossBattleState
    while true do
        local g1 = quest:GetThingWithScriptName("Gate1")
        if g1 and not g1:IsNull() and g1:IsOpenDoor() then break end
        if not quest:NewScriptFrame() then return end
    end

    local deaths = 0
    while true do
        if not quest:IsLevelLoaded("BanditCampMain") then
            while not quest:IsLevelLoaded("BanditCampMain") do
                if not quest:NewScriptFrame() then return end
            end
        end

        deaths = deaths + CountKillsThisFrame(quest)
        if deaths >= BAC_ENEMIES_FIRST_AREA then
            local hero    = quest:GetHero()
            local hasHero = Acquire(quest, hero, SCRIPT_AI_PRIORITY_HIGHEST)
            local actors  = {}
            if hero and not hero:IsNull() then actors.HERO = hero end

            quest:StartMovieSequence("")
            quest:PauseAllNonScriptedEntities(true)
            quest:FadeScreenOut(0.5, 0.5)
            quest:Pause(1.0)
            quest:PlayCutscene("CS_BANDITCAMP_ALARM_OUTER", actors, {}, {}, true)

            local guard = quest:GetThingWithScriptName("Gate2Guard1")
            if guard and not guard:IsNull() then
                quest:RemoveThing(guard, false, true)
            end

            if hasHero and hero and not hero:IsNull() then hero:ReleaseControl() end
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

            S.Gate2Open = true
            TriggerDefensiveBandits(quest)
            return
        end

        if not quest:NewScriptFrame() then return end
    end
end

function CheckForSecondAreaMassacre(quest)
    local S      = BanditCampBossBattleState
    local deaths = 0

    while true do
        while not quest:IsLevelLoaded("BanditCampResidential") do
            if not quest:NewScriptFrame() then return end
        end
        if S.Gate3Open then return end

        deaths = deaths + CountKillsThisFrame(quest)
        if deaths >= BAC_ENEMIES_SECOND_AREA then
            local hero    = quest:GetHero()
            local hasHero = Acquire(quest, hero, SCRIPT_AI_PRIORITY_HIGHEST)
            local actors  = {}
            if hero and not hero:IsNull() then actors.HERO = hero end

            quest:StartMovieSequence("")
            quest:PauseAllNonScriptedEntities(true)
            quest:FadeScreenOut(0.5, 0.5)
            quest:Pause(1.0)
            quest:PlayCutscene("CS_BANDITCAMP_ALARM_INNER", actors, {}, {}, true)

            local guard = quest:GetThingWithScriptName("Gate3Guard")
            if guard and not guard:IsNull() then
                quest:RemoveThing(guard, false, true)
            end

            if hasHero and hero and not hero:IsNull() then hero:ReleaseControl() end
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

            S.Gate3Open = true
            TriggerDefensiveBandits(quest)
            return
        end

        if not quest:NewScriptFrame() then return end
    end
end

function CheckForSecondAreaDoorHelp(quest)
    local S = BanditCampBossBattleState
    while not S.Gate3Open do
        if not quest:NewScriptFrame() then return end
    end

    local timer = quest:RegisterTimer()
    quest:SetTimer(timer, 5)
    local stage = 0

    local MESSAGES = {
        [0] = "TEXT_QST_009_GUILDMASTER_THROUGH_GATE_10",
        [1] = "TEXT_QST_009_GUILDMASTER_THROUGH_GATE_20",
        [2] = "TEXT_QST_009_GUILDMASTER_THROUGH_GATE_30",
        [3] = "TEXT_QST_009_GUILDMASTER_THROUGH_GATE_40",
        [4] = "TEXT_QST_009_GUILDMASTER_THROUGH_GATE_50",
    }

    while true do
        if not quest:IsLevelLoaded("BanditCampResidential") then
            while not quest:IsLevelLoaded("BanditCampResidential") do
                if quest:IsLevelLoaded("BanditCampBoss") then
                    quest:DeregisterTimer(timer)
                    return
                end
                if not quest:NewScriptFrame() then
                    quest:DeregisterTimer(timer)
                    return
                end
            end
        end

        if quest:GetTimer(timer) <= 0 then
            quest:HeroReceiveMessageFromGuildMaster(MESSAGES[stage], "", true, true)
            if stage < 4 then
                stage = stage + 1
            else
                stage = 3
            end
            quest:SetTimer(timer, 20)
        end

        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(timer)
            return
        end
    end
end

function ProcessHostageCutscenes(quest)
    local S = BanditCampBossBattleState
    while not quest:IsRegionLoaded("BanditCampCentre") do
        if not quest:NewScriptFrame() then return end
    end

    -- Swapped script names preserved from original C++
    local hostage1 = quest:GetThingWithScriptName("CampHostage2")
    local hostage2 = quest:GetThingWithScriptName("CampHostage")

    while not S.HostagesRescued and not S.HostageKilled do
        if quest:IsRegionLoaded("BanditCampCentre") then
            local h1Dead = hostage1 and not hostage1:IsNull() and (hostage1:MsgIsKilledBy("") or not hostage1:IsAlive())
            local h2Dead = hostage2 and not hostage2:IsNull() and (hostage2:MsgIsKilledBy("") or not hostage2:IsAlive())
            if h1Dead or h2Dead then
                S.HostageKilled = true
                break
            end
        end
        if not quest:NewScriptFrame() then return end
    end

    if S.HostagesRescued then
        quest:GiveHeroMorality(BAC_HOSTAGE_MORALITY_GAIN)

        local hero      = quest:GetHero()
        local hasHero   = Acquire(quest, hero,     SCRIPT_AI_PRIORITY_HIGHEST)
        local hasHost1  = Acquire(quest, hostage1, SCRIPT_AI_PRIORITY_HIGHEST)
        local hasHost2  = Acquire(quest, hostage2, SCRIPT_AI_PRIORITY_HIGHEST)

        local actors = {}
        if hero     and not hero:IsNull()     then actors.HERO  = hero     end
        if hostage1 and not hostage1:IsNull() then actors.HOST1 = hostage1 end
        if hostage2 and not hostage2:IsNull() then actors.HOST2 = hostage2 end

        quest:StartMovieSequence("")
        quest:PauseAllNonScriptedEntities(true)
        quest:FixMovieSequenceCamera(true)

        local cs = S.Gate3Open and "CS_BANDITCAMP_HOSTAGEFREE_NOTOPEN" or "CS_BANDITCAMP_HOSTAGEFREE"
        quest:PlayCutscene(cs, actors, {}, {}, true)

        quest:FixMovieSequenceCamera(false)
        local g3 = quest:GetThingWithScriptName("Gate3Guard")
        if g3 and not g3:IsNull() then
            quest:RemoveThing(g3, false, true)
        end
        S.Gate3Open = true

        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
        if hasHost2 and hostage2 and not hostage2:IsNull() then hostage2:ReleaseControl() end
        if hasHost1 and hostage1 and not hostage1:IsNull() then hostage1:ReleaseControl() end
        if hasHero  and hero     and not hero:IsNull()     then hero:ReleaseControl()     end

    elseif S.HostageKilled then
        local h1Alive = hostage1 and not hostage1:IsNull() and hostage1:IsAlive()
        local h2Alive = hostage2 and not hostage2:IsNull() and hostage2:IsAlive()
        if h1Alive or h2Alive then
            quest:GiveHeroMorality(BAC_SINGLE_HOSTAGE_MORALITY_LOSS)
        else
            quest:GiveHeroMorality(BAC_DOUBLE_HOSTAGE_MORALITY_LOSS)
        end

        if not S.Gate3Open then
            local hero    = quest:GetHero()
            local hasHero = Acquire(quest, hero, SCRIPT_AI_PRIORITY_HIGHEST)
            local actors  = {}
            if hero and not hero:IsNull() then actors.HERO = hero end

            quest:StartMovieSequence("")
            quest:PauseAllNonScriptedEntities(true)
            quest:FadeScreenOut(0.5, 0.5)
            quest:Pause(1.0)
            quest:PlayCutscene("CS_BANDITCAMP_HOSTAGEKILL", actors, {}, {}, true)

            local g3 = quest:GetThingWithScriptName("Gate3Guard")
            if g3 and not g3:IsNull() then
                quest:RemoveThing(g3, false, true)
            end

            if hasHero and hero and not hero:IsNull() then hero:ReleaseControl() end
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

            TriggerDefensiveBandits(quest)
        end
        S.Gate3Open = true
    end
end

function BanditKingMissionProcess(quest)
    local S = BanditCampBossBattleState
    while not quest:IsLevelLoaded("BanditCampBoss") do
        if not quest:NewScriptFrame() then return end
    end

    quest:CancelUsingAbility(HERO_ABILITY_GHOST_SWORD_SPELL)
    quest:CancelUsingAbility(HERO_ABILITY_SUMMON_SPELL)
    quest:SetAbilityAvailability(HERO_ABILITY_GHOST_SWORD_SPELL, false)
    quest:SetAbilityAvailability(HERO_ABILITY_SUMMON_SPELL, false)
    quest:AutoSaveCheckPoint()

    local g3Inner = quest:GetThingWithScriptName("Gate3Inner")
    if g3Inner and not g3Inner:IsNull() then
        quest:SetThingAsUsable(g3Inner, false)
    end
    quest:SetTeleportingAsActive(false)
    quest:OverrideMusic(MUSIC_SET_NULL, false, false)

    local spawnPt = quest:GetThingWithScriptName("BanditKingSpawn")
    local pos     = (spawnPt and not spawnPt:IsNull()) and spawnPt:GetPos() or { x = 0, y = 0, z = 0 }
    local king    = quest:CreateCreature("CREATURE_BOSS_BANDIT_KING", pos, "BanditKing")
    if king and not king:IsNull() then
        quest:SetThingPersistent(king, false)
    end

    -- Intro cutscenes
    local hero    = quest:GetHero()
    local hasKing = Acquire(quest, king, SCRIPT_AI_PRIORITY_HIGHEST)
    local hasHero = Acquire(quest, hero, SCRIPT_AI_PRIORITY_HIGHEST)

    quest:StartMovieSequence("")
    quest:PauseAllNonScriptedEntities(true)
    quest:FixMovieSequenceCamera(true)

    quest:SetAllowScreenFadingIfAlreadyFaded(true)
    local introBlackActors = {}
    if hero and not hero:IsNull() then introBlackActors.HERO = hero end
    quest:PlayCutscene("CS_BANDITKING_INTRO_BLACK", introBlackActors, {}, {}, false)
    quest:SetAllowScreenFadingIfAlreadyFaded(false)

    local introActors = {}
    if hero and not hero:IsNull() then introActors.HERO = hero end
    if king and not king:IsNull() then introActors.KING = king end
    quest:PlayCutscene("CS_BANDITKING_INTRO", introActors, {}, {}, true)

    local crowdAllIntro = quest:GetAllThingsWithScriptName("CROWDBANDITS")
    if crowdAllIntro then
        for _, b in ipairs(crowdAllIntro) do
            if b and not b:IsNull() then
                quest:SetThingPersistent(b, false)
            end
        end
    end

    quest:FixMovieSequenceCamera(false)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    if hasHero and hero and not hero:IsNull() then hero:ReleaseControl() end
    if hasKing and king and not king:IsNull() then king:ReleaseControl() end

    -- Boss fight setup
    local scaredHealth = (king and not king:IsNull()) and math.floor(quest:GetHealth(king) * 0.25) or 0
    quest:ActivateQuest("Q_BanditCamp_Barriers")

    local walls = quest:GetAllThingsWithScriptName("InvisibleWall")
    if walls then
        for _, w in ipairs(walls) do
            if w and not w:IsNull() then
                quest:EntitySetAsDrawable(w, false)
            end
        end
    end

    if king and not king:IsNull() then
        quest:EntitySetAsKillable(king, false, true)
    end
    S.BanditKingFightStarted = true
    quest:SetMasterGameState("BodyGuardsMustStandAndWait", true)
    quest:OverrideMusic(MUSIC_SET_BOSS, false, false)

    if king and not king:IsNull() then
        hasKing = Acquire(quest, king, SCRIPT_AI_PRIORITY_HIGHEST)
        hero    = quest:GetHero()
        if hero and not hero:IsNull() then
            quest:EntitySetFacingAngleTowardsThing(king, hero, false)
        end
        local delayTimer = quest:RegisterTimer()
        quest:SetTimer(delayTimer, 5)
        while quest:GetTimer(delayTimer) > 0 do
            if not quest:NewScriptFrame() then
                quest:DeregisterTimer(delayTimer)
                if hasKing then king:ReleaseControl() end
                return
            end
        end
        quest:DeregisterTimer(delayTimer)
        if hasKing then king:ReleaseControl() end
    end

    quest:DisplayQuestInfo(true)
    local curKingHealth = (king and not king:IsNull()) and quest:GetHealth(king) or 1.0
    local bar = quest:AddQuestInfoBar(
        curKingHealth,
        0.0,
        { R = 255, G = 0, B = 0, A = 255 },
        { R = 255, G = 0, B = 0, A = 255 },
        "HUD_QUEST_ICON_TWINBLADE",
        "",
        1.0
    )

    while king and not king:IsNull() and king:IsAlive() and quest:GetHealth(king) > scaredHealth do
        quest:UpdateQuestInfoBar(bar, quest:GetHealth(king), -1.0, -1.0)
        if not quest:NewScriptFrame() then
            quest:DisplayQuestInfo(false)
            quest:RemoveQuestInfoElement(bar)
            return
        end
    end

    -- Boss fight end & Theresa sequence
    quest:DeactivateQuest("Q_BanditCamp_Barriers", 0)
    quest:DisplayQuestInfo(false)
    quest:RemoveQuestInfoElement(bar)
    quest:StopOverrideMusic(false)

    if king and not king:IsNull() then
        quest:ModifyThingHealth(king, scaredHealth - quest:GetHealth(king), false)
    end

    if king and not king:IsNull() and king:IsAlive() then
        S.BanditKingFightEnded = true
        quest:SetMasterGameState("BodyGuardsMustStandAndWait", false)

        spawnPt = quest:GetThingWithScriptName("BanditKingSpawn")
        pos     = (spawnPt and not spawnPt:IsNull()) and spawnPt:GetPos() or king:GetPos()
        local sister = quest:CreateCreature("CREATURE_SISTER", pos, "HeroSister")

        S.BanditsNeededForCutscene = true
        hero          = quest:GetHero()
        hasKing       = Acquire(quest, king,   SCRIPT_AI_PRIORITY_HIGHEST)
        local hasSis  = Acquire(quest, sister, SCRIPT_AI_PRIORITY_HIGHEST)
        hasHero       = Acquire(quest, hero,   SCRIPT_AI_PRIORITY_HIGHEST)

        local tActors = {}
        if king   and not king:IsNull()   then tActors.KING   = king   end
        if hero   and not hero:IsNull()   then tActors.HERO   = hero   end
        if sister and not sister:IsNull() then tActors.SISTER = sister end

        quest:StartMovieSequence("")
        quest:PauseAllNonScriptedEntities(true)
        quest:FixMovieSequenceCamera(true)

        quest:PlayCutscene("CS_BANDITKING_THERESA", tActors, {}, {}, true)
        quest:PlayAVIMovie("Data\\Video\\3_theresa_flashback_comp.xmv")
        S.TheresaFrescoShown = true
        quest:PlayCutscene("CS_BANDITKING_THERESA_END", tActors, {}, {}, true)

        quest:FixMovieSequenceCamera(false)

        g3Inner = quest:GetThingWithScriptName("Gate3Inner")
        for _ = 1, 2 do
            if g3Inner and not g3Inner:IsNull() then
                local crowd = quest:GetNearestWithScriptName(g3Inner, "CROWDBANDITS")
                if crowd and not crowd:IsNull() and crowd:IsAlive() then
                    quest:RemoveThing(crowd, false, true)
                end
            end
        end

        local crowdAllEnd = quest:GetAllThingsWithScriptName("CROWDBANDITS")
        if crowdAllEnd then
            for _, b in ipairs(crowdAllEnd) do
                if b and not b:IsNull() then
                    quest:SetThingPersistent(b, false)
                end
            end
        end

        quest:ResetPlayerCreatureCombatMultiplier()
        quest:GiveHeroExperience(BAC_THERESA_XP_GIFT)
        S.BanditsNeededForCutscene = false

        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
        if hasHero and hero   and not hero:IsNull()   then hero:ReleaseControl()   end
        if hasSis  and sister and not sister:IsNull() then sister:ReleaseControl() end
        if hasKing and king   and not king:IsNull()   then king:ReleaseControl()   end

        S.ItsAllOver = true
    end

    quest:Pause(0.2)
    quest:FadeScreenIn()

    g3Inner = quest:GetThingWithScriptName("Gate3Inner")
    if g3Inner and not g3Inner:IsNull() then
        quest:OpenDoor(g3Inner)
    end

    quest:SetAbilityAvailability(HERO_ABILITY_GHOST_SWORD_SPELL, true)
    quest:SetAbilityAvailability(HERO_ABILITY_SUMMON_SPELL, true)

    while quest:IsLevelLoaded("BanditCampBoss") do
        if not quest:NewScriptFrame() then return end
    end

    if S.TwinBladeKilled then
        quest:GiveHeroRenownPoints(BAC_RENOWN_AWARD)
        quest:GiveHeroMorality(BAC_TWINBLADE_KILLED_MORALITY)
    else
        quest:GiveHeroMorality(BAC_TWINBLADE_SAVED_MORALITY)
    end

    quest:SetTeleportingAsActive(true)
    S.MissionSucceeded = true
end

function Main(quest)
    quest:AddEntityBinding("Gate2Guard1",      "BanditCampBossBattle/Entities/Gate2Guard1")
    quest:AddEntityBinding("BCGameMaster",     "BanditCampBossBattle/Entities/BCGameMaster")
    quest:AddEntityBinding("AssassinMarker",   "BanditCampBossBattle/Entities/AssassinMarker")
    quest:AddEntityBinding("Assassin1",        "BanditCampBossBattle/Entities/Assassin1")
    quest:AddEntityBinding("Assassin2",        "BanditCampBossBattle/Entities/Assassin2")
    quest:AddEntityBinding("Assassin3",        "BanditCampBossBattle/Entities/Assassin3")
    quest:AddEntityBinding("Gate3Guard",       "BanditCampBossBattle/Entities/Gate3Guard")
    quest:AddEntityBinding("CampHostage",      "BanditCampBossBattle/Entities/CampHostage")
    quest:AddEntityBinding("CampHostage2",     "BanditCampBossBattle/Entities/CampHostage2")
    quest:AddEntityBinding("CampHostageDoor",  "BanditCampBossBattle/Entities/CampHostageDoor")
    quest:AddEntityBinding("CampHostageGuard", "BanditCampBossBattle/Entities/CampHostageGuard")
    quest:AddEntityBinding("BanditForger",     "BanditCampBossBattle/Entities/BanditForger")
    quest:AddEntityBinding("BanditKing",       "BanditCampBossBattle/Entities/BanditKing")
    quest:AddEntityBinding("CROWDBANDITS",     "BanditCampBossBattle/Entities/CROWDBANDITS")
    quest:FinalizeEntityBindings()

    quest:CreateThread("BanditKingMissionProcess")
    quest:CreateThread("WatchForBanditCampGates")
    quest:CreateThread("ProcessHostageCutscenes")
    quest:CreateThread("WatchForTermination")
    quest:CreateThread("CheckForFirstAreaMassacre")
    quest:CreateThread("CheckForSecondAreaMassacre")
    quest:CreateThread("CheckForSecondAreaDoorHelp")

    quest:CacheMusicSet(MUSIC_SET_CUTSCENE_TWINBLADE)
    quest:CacheMusicSet(MUSIC_SET_CUTSCENE_THERESA_01)
    quest:CacheMusicSet(MUSIC_SET_CUTSCENE_THERESA_02)
end
