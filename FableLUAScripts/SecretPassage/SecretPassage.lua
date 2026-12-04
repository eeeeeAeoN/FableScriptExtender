-- SecretPassage.lua
-- Main quest script for Q_SecretPassage
-- Ported from NScript::CQ_SecretPassageScript

local SCRIPT_AI_PRIORITY_HIGHEST       = 5
local HERO_ABILITY_HEAL_LIFE           = 14
local MUSIC_SET_CUTSCENE_PRISON_MOTHER = 53
local MUSIC_SET_CUTSCENE_JACK_CAPTURES = 56

SecretPassageState = SecretPassageState or {}

function SecretPassageState.Reset()
    local S = SecretPassageState
    S.MissionSucceeded      = false
    S.MissionFailed         = false
    S.MissionOver           = false
    S.MotherFound           = false
    S.DoorsBlocked          = false
    S.DoorsBeingDone        = false
    S.QuestStartScreenShown = false
end

function SecretPassageState.GetQuestName(quest)
    local q = quest:GetActiveQuestName()
    if q and q ~= "" then return q end
    return "Q_SecretPassage"
end

function SecretPassageState.AnyAlive(list)
    if type(list) ~= "table" then return false end
    for _, t in ipairs(list) do
        if t and not t:IsNull() and t:IsAlive() then
            return true
        end
    end
    return false
end

function SecretPassageState.HitByHero(me)
    if not me or me:IsNull() then return false end
    if me:MsgIsHitBy("SCRIPT_NAME_HERO") then return true end
    if me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
       and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE, "SCRIPT_NAME_HERO") then
        return true
    end
    return false
end

function Init(quest)
    SecretPassageState.Reset()
    local activeQuest = SecretPassageState.GetQuestName(quest)

    quest:AddQuestRegion(activeQuest, "GraveyardSecretPassage_1")
    quest:AddQuestRegion(activeQuest, "KrakenChamber")
    quest:AddQuestRegion(activeQuest, "PrisonSecretPassage")
    quest:AddQuestRegion(activeQuest, "PrisonSecretPassageExterior")
    quest:AddQuestRegion(activeQuest, "PrisonTortureChamber")
end

function SP_WatchForTermination(quest)
    local S = SecretPassageState
    while not S.MissionFailed and not S.MissionSucceeded do
        if not quest:NewScriptFrame() then return end
    end

    local activeQuest = S.GetQuestName(quest)
    if S.MissionFailed then
        quest:SetQuestAsFailed(activeQuest, true, "", true)
    end
    quest:DeactivateQuestLater(activeQuest, 0)
end

function SP_WatchForLeaving(quest)
    local S = SecretPassageState
    while true do
        local hero = quest:GetHero()
        if not hero or hero:IsNull() or not hero:IsAlive() or S.MissionFailed or S.MissionSucceeded then
            break
        end
        if not quest:NewScriptFrame() then return end
    end
    if not S.MissionSucceeded then
        S.MissionFailed = true
    end
end

function SP_SwitchDoorsOnAndOff(quest)
    local S = SecretPassageState
    S.DoorsBlocked   = false
    S.DoorsBeingDone = true

    while not S.DoorsBlocked do
        if not quest:NewScriptFrame() then
            S.DoorsBeingDone = false
            return
        end
    end

    local markers = quest:GetAllThingsWithScriptName("DoorBlockerEffect") or {}
    local doors   = {}
    local effects = {}

    for i, m in ipairs(markers) do
        if m and not m:IsNull() and m:IsAlive() then
            local pos  = m:GetPos()
            local door = quest:CreateObject("OBJECT_ACTIVATION_RECEPTOR_DOOR_TEST", pos, "InvisoDoor")
            if door and not door:IsNull() then
                quest:EntitySetFacingAngle(door, m:GetAngleXY(), true)
                quest:EntitySetAlpha(door, 0.0, true)
                doors[i] = door
                local fx = quest:CreateEffectAtPos("HK_MAGIC_BARRIER", door:GetPos(), 0.0, false, false)
                effects[i] = fx
            end
        end
    end

    while S.DoorsBlocked do
        if not quest:NewScriptFrame() then break end
    end

    for i, d in pairs(doors) do
        if d and not d:IsNull() and d:IsAlive() then
            quest:RemoveThing(d, true, true)
        end
        local fx = effects[i]
        if fx and not fx:IsNull() and fx:IsAlive() then
            quest:CreateEffectAtPos("HK_MAGIC_BARRIER_OFF", fx:GetPos(), 0.0, false, false)
            quest:RemoveThing(fx, true, true)
        end
    end

    S.DoorsBeingDone = false
end

function SP_BossBlockingPrisonPassage(quest)
    local S = SecretPassageState
    while true do
        while not quest:IsLevelLoaded("PrisonSecretPassageExterior") do
            if not quest:NewScriptFrame() then return end
        end

        if not S.DoorsBeingDone then
            S.DoorsBeingDone = true
            quest:CreateThread("SP_SwitchDoorsOnAndOff")
        end

        local door        = quest:GetThingWithScriptName("EntranceToPrisonSecretPassage")
        local bossMarkers = quest:GetAllThingsWithScriptName("SP_UndeadBossSpawnPoint") or {}
        if door and not door:IsNull() and door:IsAlive() then
            quest:SetThingAsUsable(door, false)
        end

        local leftLevel = false
        while true do
            if not quest:IsLevelLoaded("PrisonSecretPassageExterior") then
                leftLevel = true
                break
            end
            local hero = quest:GetHero()
            if hero and not hero:IsNull() and door and not door:IsNull() and door:IsAlive()
               and quest:IsDistanceBetweenThingsUnder(hero, door, 3.0) then
                break
            end
            if not quest:NewScriptFrame() then return end
        end

        if not leftLevel then
            S.DoorsBlocked = true
            local bosses = {}
            local hero   = quest:GetHero()
            for _, m in ipairs(bossMarkers) do
                if m and not m:IsNull() and m:IsAlive() then
                    local boss = quest:CreateCreature("CREATURE_OK_UNDEAD_LIEUTENANT_AXE", m:GetPos(), "UndeadBoss")
                    if boss and not boss:IsNull() and boss:IsAlive() then
                        if hero and not hero:IsNull() then
                            quest:GiveThingBestEnemyTarget(boss, hero)
                        end
                        table.insert(bosses, boss)
                    end
                end
            end

            while S.AnyAlive(bosses) do
                if not quest:NewScriptFrame() then return end
            end

            S.DoorsBlocked = false
            if door and not door:IsNull() and door:IsAlive() then
                quest:SetThingAsUsable(door, true)
            end
            return
        end

        if not quest:NewScriptFrame() then return end
    end
end

local function MotherTortureThread(quest)
    while not quest:IsLevelLoaded("PrisonTortureChamber") do
        if not quest:NewScriptFrame() then return end
    end

    local marker = quest:GetThingWithScriptName("CUTSCENE_KICKOFF_MARKER")
    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and marker and not marker:IsNull() and marker:IsAlive()
           and quest:IsDistanceBetweenThingsUnder(hero, marker, 3.0) then
            break
        end
        if not quest:NewScriptFrame() then return end
    end

    local hero   = quest:GetHero()
    local mother = quest:GetThingWithScriptName("MotherTorture")
    if hero and not hero:IsNull() then
        while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not quest:NewScriptFrame() then return end
        end
    end
    if mother and not mother:IsNull() and mother:IsAlive() then
        while not mother:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not quest:NewScriptFrame() then break end
        end
    end

    quest:StartMovieSequence("")
    quest:PlayCutscene("CS_MOTHER_RESCUE_TORTURE", { Hero = hero, Mother = mother }, nil, nil, true)
    quest:EndMovieSequence()

    if hero and not hero:IsNull() then hero:ReleaseControl() end
    if mother and not mother:IsNull() and mother:IsAlive() then mother:ReleaseControl() end
end

local function PrisonEscape(quest)
    while not quest:IsLevelLoaded("PrisonSecretPassage") do
        if not quest:NewScriptFrame() then return end
    end

    local marker = quest:GetThingWithScriptName("CUTSCENE_MARKER")
    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and marker and not marker:IsNull() and marker:IsAlive()
           and quest:IsDistanceBetweenThingsUnder(hero, marker, 2.5) then
            break
        end
        if not quest:NewScriptFrame() then return end
    end

    local hero   = quest:GetHero()
    local mother = quest:GetThingWithScriptName("MotherTorture")
    if mother and not mother:IsNull() and mother:IsAlive() then
        quest:EntityStopFollowing(mother)
    end
    quest:StopOverrideMusic(false)

    if hero and not hero:IsNull() then
        while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not quest:NewScriptFrame() then return end
        end
    end
    if mother and not mother:IsNull() and mother:IsAlive() then
        while not mother:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not quest:NewScriptFrame() then break end
        end
    end

    quest:StartMovieSequence("")
    quest:PauseAllNonScriptedEntities(true)
    quest:PlayCutscene("CS_JACK_CAPTURES", { Hero = hero, Mother = mother }, {}, nil, true)
    quest:FadeScreenOut(0.5, 0.0)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()

    if hero and not hero:IsNull() then hero:ReleaseControl() end
    if mother and not mother:IsNull() and mother:IsAlive() then mother:ReleaseControl() end

    local followers = (hero and not hero:IsNull()) and quest:GetFollowingEntityList(hero) or {}
    quest:SetMasterGameState("HenchmanOverrideState", 2)
    quest:Pause(1.0)

    if type(followers) == "table" then
        for _, f in ipairs(followers) do
            if f and not f:IsNull() and f:IsAlive() then
                quest:RemoveThing(f, false, true)
            end
        end
    end

    mother = quest:GetThingWithScriptName("MotherTorture")
    if hero and not hero:IsNull() and mother and not mother:IsNull() and mother:IsAlive() then
        quest:SetEntityAsRegionFollowing(hero, mother, false)
        quest:RemoveThing(mother, false, true)
    end

    quest:GiveHeroQuestCardDirectly("OBJECT_QUEST_CARD_PRISON_ESCAPE", "Q_PrisonEscapeRescueMother", false)
end

local function EndMission(quest)
    PrisonEscape(quest)
    quest:FadeScreenOut(0.5, 0.0)
    quest:SetAllowScreenFadingOnNextRegionChange(false)

    local activeQuest = SecretPassageState.GetQuestName(quest)
    local hsp  = quest:GetThingWithScriptName("PrisonHSP")
    local hero = quest:GetHero()

    quest:SetQuestAsCompleted(activeQuest, false, false, false)
    quest:DeactivateQuestLater(activeQuest, 0)

    if hero and not hero:IsNull() and hsp and not hsp:IsNull() and hsp:IsAlive() then
        quest:EntityTeleportToThing(hero, hsp)
    end
end

function SP_DoMission(quest)
    local S = SecretPassageState
    while not quest:IsRegionLoaded("KrakenChamber") do
        if not quest:NewScriptFrame() then return end
    end

    if not S.QuestStartScreenShown then
        quest:KickOffQuestStartScreen(S.GetQuestName(quest), true, false)
        S.QuestStartScreenShown = true
    end

    quest:CreateThread("SP_WatchForLeaving")
    quest:CreateThread("SP_BossBlockingPrisonPassage")
    quest:SetTeleportingAsActive(false)

    MotherTortureThread(quest)
    while not S.MotherFound do
        if not quest:NewScriptFrame() then return end
    end

    if not quest:NewScriptFrame() then return end
    if not S.MissionFailed then
        EndMission(quest)
    end
end

function Main(quest)
    local S = SecretPassageState
    S.Reset()

    quest:AddEntityBinding("SP_AmbushGuard",              "SecretPassage/Entities/SP_AmbushGuard")
    quest:AddEntityBinding("SP_InvestigatingGuard",       "SecretPassage/Entities/SP_InvestigatingGuard")
    quest:AddEntityBinding("SP_SecretPassageGuard",       "SecretPassage/Entities/SP_SecretPassageGuard")
    quest:AddEntityBinding("SP_DeskGuard",                "SecretPassage/Entities/SP_DeskGuard")
    quest:AddEntityBinding("SP_UndeadTrigger",            "SecretPassage/Entities/SP_UndeadTrigger")
    quest:AddEntityBinding("SP_NymphTrigger",             "SecretPassage/Entities/SP_NymphTrigger")
    quest:AddEntityBinding("SP_ScreamerTrigger",          "SecretPassage/Entities/SP_ScreamerTrigger")
    quest:AddEntityBinding("MotherTorture",               "SecretPassage/Entities/MotherTorture")
    quest:AddEntityBinding("TortureDoorCourtyard",        "SecretPassage/Entities/TortureDoorCourtyard")
    quest:AddEntityBinding("DoorToMothersTortureChamber", "SecretPassage/Entities/DoorToMothersTortureChamber")
    quest:FinalizeEntityBindings()

    quest:AddLogbookStoryEntry(210)
    quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_PRISON_ESCAPE_OBJECTIVE_01", "", "")

    quest:CreateThread("SP_WatchForTermination")
    quest:CreateThread("SP_DoMission")

    quest:CacheMusicSet(MUSIC_SET_CUTSCENE_PRISON_MOTHER)
    quest:CacheMusicSet(MUSIC_SET_CUTSCENE_JACK_CAPTURES)
end
