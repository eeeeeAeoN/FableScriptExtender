-- OakValeBanditRaid quest script (ported from NScript::CQ_OakValeBanditRaidScript)

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local MUSIC_SET_NULL             = 1
local TUTORIAL_CATEGORY_SNEAK    = 0x22

OakValeBanditRaidConstants = {
    BanditSightRadius = 6.0,
    BanditSoundRadius = 7.0,
}

OakValeBanditRaidState = OakValeBanditRaidState or {
    BanditsAwareOfPlayer      = false,
    BanditsAwareOfPlayerAgain = false,
    GateClosed                = false,
    HerosFollowers            = {},
    OpenGates                 = false,
    FirstSetup                = true,
    SoundPlayed               = 0,
    StopWhistling             = false,
    BanditsKilled             = false,
    IsBanditInRange           = false,
    BanditInRange             = nil,
    BanditsStopChasing        = 0,
    NoPersistence             = false,
}

function OakValeBanditRaidState.GetQuestName(quest)
    local name = quest:GetActiveQuestName()
    if not name or name == "" then
        return "Q_OakValeBanditRaid"
    end
    return name
end

function OakValeBanditRaidState.CanThingSeeAnythingInVector(quest, observer, vect)
    if not observer or observer:IsNull() or not vect then return nil end
    for idx, target in ipairs(vect) do
        if target and not target:IsNull() and target:IsAlive()
           and quest:CanThingBe_Seen_ByOtherThing(target, observer) then
            return idx
        end
    end
    return nil
end

local function DepopulateLevel(quest)
    local bandits = quest:GetAllThingsWithScriptName("OakValeBanditRaidBandit")
    if bandits then
        for _, b in ipairs(bandits) do
            if b and not b:IsNull() and b:IsAlive() then
                quest:RemoveThing(b, false, false)
            end
        end
    end
end

function OakValeBanditRaidState.PopulateLevel(quest)
    local S            = OakValeBanditRaidState
    S.BanditsAwareOfPlayer = false
    local anyRespawned = false
    local village      = quest:GetThingWithScriptName("OVBR_Village")

    if not S.FirstSetup and S.OpenGates then
        local restartMarkers = quest:GetAllThingsWithScriptName("OakValeRestart") or {}
        local currentBandits = quest:GetAllThingsWithScriptName("OakValeBanditRaidBandit") or {}

        if not S.NoPersistence then
            S.BanditsStopChasing = #currentBandits
        end
        S.NoPersistence = false

        local deficit = #restartMarkers - #currentBandits
        if deficit > 0 then
            anyRespawned = true
            for i = 1, deficit do
                local mkr = restartMarkers[i]
                if mkr and not mkr:IsNull() then
                    local b = quest:CreateCreature("CREATURE_BANDIT_GRUNT", mkr:GetPos(), "OakValeBanditRaidBandit")
                    if b and not b:IsNull() and village and not village:IsNull() then
                        quest:EntityAttachToVillage(b, village)
                    end
                end
            end
        end
    else
        DepopulateLevel(quest)
        local markers = quest:GetAllThingsWithScriptName("M_BanditSpawn") or {}
        S.FirstSetup = false
        for _, mkr in ipairs(markers) do
            if mkr and not mkr:IsNull() then
                local b = quest:CreateCreature("CREATURE_BANDIT_GRUNT", mkr:GetPos(), "OakValeBanditRaidBandit")
                if b and not b:IsNull() and village and not village:IsNull() then
                    quest:EntityAttachToVillage(b, village)
                end
            end
        end
    end

    local hero = quest:GetHero()
    S.HerosFollowers = (hero and not hero:IsNull()) and (quest:GetFollowingEntityList(hero) or {}) or {}
    return anyRespawned
end

function Init(quest)
    local S = OakValeBanditRaidState
    S.BanditsAwareOfPlayer      = false
    S.BanditsAwareOfPlayerAgain = false
    S.GateClosed                = false
    S.HerosFollowers            = {}
    S.OpenGates                 = false
    S.FirstSetup                = true
    S.SoundPlayed               = 0
    S.StopWhistling             = false
    S.BanditsKilled             = false
    S.IsBanditInRange           = false
    S.BanditInRange             = nil
    S.BanditsStopChasing        = 0
    S.NoPersistence             = false
end

function WatchForGateTimer(quest)
    local S           = OakValeBanditRaidState
    local soundMarker = quest:GetThingWithScriptName("DoorSoundMarker")

    while true do
        while not S.GateClosed do
            if not quest:NewScriptFrame() then return end
        end

        local gateTimer  = quest:RegisterTimer()
        local shoutTimer = quest:RegisterTimer()
        quest:SetTimer(gateTimer, 30)
        quest:SetTimer(shoutTimer, 0)

        quest:DisplayQuestInfo(true)
        local leftRegion = false
        local infoBar = quest:AddQuestInfoBar(
            30.0,
            0.0,
            { R = 0,   G = 255, B = 0, A = 255 },
            { R = 255, G = 0,   B = 0, A = 255 },
            "HUD_CLOCK_ICON",
            "",
            1.0
        )

        while quest:GetTimer(gateTimer) > 0 and S.GateClosed and not leftRegion do
            if not quest:NewScriptFrame() then
                quest:DisplayQuestInfo(false)
                quest:RemoveQuestInfoElement(infoBar)
                quest:DeregisterTimer(shoutTimer)
                quest:DeregisterTimer(gateTimer)
                return
            end

            quest:UpdateQuestInfoBar(infoBar, 30.0 - quest:GetTimer(gateTimer), -1.0, -1.0)

            if not quest:IsRegionLoaded("BanditCampPathEntrance") then
                leftRegion = true
            end

            if S.BanditsAwareOfPlayerAgain then
                S.BanditsAwareOfPlayerAgain = false
                quest:SetTimer(gateTimer, 30)
            end

            local hero = quest:GetHero()
            soundMarker = quest:GetThingWithScriptName("DoorSoundMarker")
            if hero and not hero:IsNull() and soundMarker and not soundMarker:IsNull()
               and quest:IsDistanceBetweenThingsUnder(hero, soundMarker, 16.0) then
                quest:SetTimer(gateTimer, 30)
                if quest:GetTimer(shoutTimer) <= 0 then
                    local cid = quest:AddNewConversation(soundMarker, false, false)
                    quest:AddPersonToConversation(cid, hero)
                    quest:AddLineToConversation(cid, "TEXT_QST_047_HERO_AT_GATE", soundMarker, hero, false)
                    quest:SetTimer(shoutTimer, 8)
                end
            end
        end

        quest:DisplayQuestInfo(false)
        quest:RemoveQuestInfoElement(infoBar)
        S.NoPersistence = false

        if leftRegion then
            while not quest:IsRegionLoaded("BanditCampPathEntrance") do
                if not quest:NewScriptFrame() then
                    quest:DeregisterTimer(shoutTimer)
                    quest:DeregisterTimer(gateTimer)
                    return
                end
            end
            S.NoPersistence = true
            if S.BanditsKilled then
                S.OpenGates     = true
                S.BanditsKilled = false
            else
                S.PopulateLevel(quest)
                local gate = quest:GetThingWithScriptName("OakValeBanditRaidGate")
                if gate and not gate:IsNull() then
                    quest:OpenDoor(gate)
                end
                S.GateClosed    = false
                S.BanditsKilled = false
            end
        else
            S.OpenGates = true
        end

        quest:DeregisterTimer(shoutTimer)
        quest:DeregisterTimer(gateTimer)
        if not quest:NewScriptFrame() then return end
    end
end

function WatchForLevelChanges(quest)
    local S = OakValeBanditRaidState
    while true do
        while quest:IsRegionLoaded("BanditCampPathEntrance") do
            if not quest:NewScriptFrame() then return end

            local gate = quest:GetThingWithScriptName("OakValeBanditRaidGate")
            local hero = quest:GetHero()
            if gate and not gate:IsNull() and hero and not hero:IsNull()
               and quest:IsDistanceBetweenThingsUnder(hero, gate, 5.0) and not S.GateClosed then
                while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not quest:NewScriptFrame() then return end
                end
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                quest:PlayCutscene("CS_BANDITRAID_GATEWALK", { HERO = hero }, {}, {}, true)

                local dest = quest:GetThingWithScriptName("BanditCampPath2HSP")
                if dest and not dest:IsNull() then
                    quest:EntityTeleportToThing(hero, dest, false)
                end

                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                hero:ReleaseControl()
            end
        end

        if quest:IsRegionLoaded("BanditCampPath1") then
            quest:RemoveRumourCategory("OAKVALE_BANDITRAID")
            quest:SetQuestCardObjective("Q_BanditCamp", "TEXT_QUEST_BANDIT_CAMP_OBJECTIVE_04", "", "OakBay")
            quest:ActivateQuest("V_BanditCampPath")
            quest:ActivateQuest("Q_BanditCampHoldingScript")
            quest:DeactivateQuestLater(S.GetQuestName(quest), 0)
            quest:StopOverrideMusic(false)
        else
            quest:StopOverrideMusic(false)
            while not quest:IsRegionLoaded("BanditCampPathEntrance") do
                if not quest:NewScriptFrame() then return end
            end
            quest:OverrideMusic(MUSIC_SET_NULL, false, false)
        end

        if not quest:NewScriptFrame() then return end
    end
end

function WatchForWhistling(quest)
    local S       = OakValeBanditRaidState
    local hero    = quest:GetHero()
    local nearest = (hero and not hero:IsNull()) and quest:GetNearestWithScriptName(hero, "OakValeBanditRaidBandit") or nil
    if nearest and not nearest:IsNull() and nearest:IsAlive() then
        S.SoundPlayed = quest:PlaySoundOnThing(nearest, "SND_BANDIT_WHISTLE_01")
    end

    while true do
        if not quest:IsRegionLoaded("BanditCampPathEntrance") then
            while not quest:IsRegionLoaded("BanditCampPathEntrance") do
                if not quest:NewScriptFrame() then return end
            end
        end
        if S.StopWhistling then
            while S.StopWhistling do
                if not quest:NewScriptFrame() then return end
            end
        end

        if not quest:IsSoundPlaying(S.SoundPlayed) then
            hero    = quest:GetHero()
            nearest = (hero and not hero:IsNull()) and quest:GetNearestWithScriptName(hero, "OakValeBanditRaidBandit") or nil
            if nearest and not nearest:IsNull() and nearest:IsAlive() then
                local sounds = {
                    [0] = "SND_BANDIT_WHISTLE_01",
                    [1] = "SND_BANDIT_WHISTLE_02",
                    [2] = "SND_BANDIT_WHISTLE_03",
                }
                S.SoundPlayed = quest:PlaySoundOnThing(nearest, sounds[math.random(0, 2)])
            end
        end

        if not quest:NewScriptFrame() then return end
    end
end

function Main(quest)
    local S = OakValeBanditRaidState

    while not quest:IsRegionLoaded("BanditCampPathEntrance") do
        if not quest:NewScriptFrame() then return end
    end

    quest:SetQuestCardObjective("Q_BanditCamp", "TEXT_QUEST_BANDIT_CAMP_OBJECTIVE_02", "", "OakBay")

    local gate = quest:GetThingWithScriptName("OakValeBanditRaidGate")
    if gate and not gate:IsNull() then
        quest:SetThingPersistent(gate, true)
    end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not quest:NewScriptFrame() then return end
        end
        quest:StartMovieSequence()
        quest:PauseAllNonScriptedEntities(true)
        quest:PlayCutscene("CS_BANDITRAID_GATESTART", { HERO = hero }, {}, {}, true)
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
        hero:ReleaseControl()
    end

    quest:KickOffQuestStartScreen("Q_BanditCamp", true, false)

    quest:AddEntityBinding("OakValeBanditRaidBandit", "OakValeBanditRaid/Entities/OakValeBanditRaidBandit")
    quest:AddEntityBinding("M_RestartMarker",         "OakValeBanditRaid/Entities/M_RestartMarker")
    quest:FinalizeEntityBindings()

    quest:AddRumourCategory("OAKVALE_BANDITRAID")
    quest:AddNewRumourToCategory("OAKVALE_BANDITRAID", "TEXT_SCR_BANDITRAID")
    quest:SetCategoryActivity("OAKVALE_BANDITRAID", true)

    quest:OverrideMusic(MUSIC_SET_NULL, false, false)
    S.PopulateLevel(quest)

    quest:CreateThread("WatchForLevelChanges")
    quest:CreateThread("WatchForGateTimer")
    quest:CreateThread("WatchForWhistling")

    for _ = 1, 5 do
        if not quest:NewScriptFrame() then return end
    end

    if quest:DisplayTutorial(TUTORIAL_CATEGORY_SNEAK) then
        while not quest:MsgIsTutorialClickedPast() do
            if not quest:NewScriptFrame() then return end
        end
    end

    while true do
        if not quest:NewScriptFrame() then return end
    end
end
