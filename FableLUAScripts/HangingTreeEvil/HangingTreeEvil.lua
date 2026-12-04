-- HangingTreeEvil.lua
-- Main quest script for Q_HangingTreeEvil
-- Ported from NScript::CQ_HangingTreeEvilScript

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_WALK           = 0
local ENTITY_MOVE_RUN            = 1

local HTE_MISSION_TIMER          = 225
local HTE_COMPLETION_MORALITY    = -0.07

HangingTreeEvilState = HangingTreeEvilState or {}

function HangingTreeEvilState.Reset()
    local S = HangingTreeEvilState
    S.IntroCutscenePlayed    = false
    S.BanditsStarted         = true
    S.BanditKilled           = false
    S.PartySuccessfullySetUp = false
    S.MissionSucceeded       = false
    S.MissionFailed          = false
    S.BanditsLeftRegion      = true
    S.SpawnHere              = true
    S.AtWayPoint             = false
    S.SwitchingRegions       = false
    S.RemoveBandits          = false
    S.AllEnemiesDead         = true
    S.QuestStartScreenShown  = false
    S.BanditYelledRecently   = false
    S.ExecutionerInterrupted = false
    S.AudienceLeggit         = false
    S.ShouldFollowHero       = false
    S.ReasonForFailing       = ""
    S.HTE_State              = 0
    S.CurrentBandits         = 4
    S.BanditsAtNextRegion    = 0
    S.TimerGUIIndex          = -1
    S.CarryOverGuards        = 0
    S.Executioner            = nil
    S.Prisoner               = nil
    S.MissionTimer           = -1
    S.CurrentLevel           = ""
    S.CurrentEnemyVector     = {}
    S.CurrentBanditVector    = {}
    S.AreasSpawnedIn         = {}
end

function HangingTreeEvilState.GetQuestName(quest)
    local q = quest:GetActiveQuestName()
    if q and q ~= "" then return q end
    return "Q_HangingTreeEvil"
end

function HangingTreeEvilState.AnyAlive(list)
    if type(list) ~= "table" then return false end
    for _, t in ipairs(list) do
        if t and not t:IsNull() and t:IsAlive() then
            return true
        end
    end
    return false
end

function HangingTreeEvilState.SpawnEnemies(quest, spawnPos, enemyType, numberOfEnemies)
    local S = HangingTreeEvilState
    local activeQuest = S.GetQuestName(quest)
    local total = numberOfEnemies + S.CarryOverGuards
    S.CarryOverGuards = 0

    for _ = 1, total do
        local enemy = quest:CreateCreatureNearby(enemyType, spawnPos, 5.0, "HTE_AssaultGuard")
        if enemy and not enemy:IsNull() and enemy:IsAlive() then
            quest:EntityAttachToScript(enemy, activeQuest)
        end
    end

    S.CurrentEnemyVector = quest:GetAllThingsWithScriptName("HTE_AssaultGuard") or {}
    quest:CreateThread("HTE_MonitorEnemies")
end

function Init(quest)
    HangingTreeEvilState.Reset()
    local activeQuest = HangingTreeEvilState.GetQuestName(quest)

    quest:AddQuestRegion(activeQuest, "BowerstoneJail")
    quest:AddQuestRegion(activeQuest, "DesertedFarm")
    quest:AddQuestRegion(activeQuest, "GibbetWoods")
    quest:AddQuestRegion(activeQuest, "ExecutionTree")

    quest:SetCreatureGeneratorsEnabled("BowerstoneJail", false)
    quest:SetCreatureGeneratorsEnabled("GibbetWoods", false)
    quest:SetCreatureGeneratorsEnabled("DesertedFarm", false)
    quest:SetCreatureGeneratorsEnabled("ExecutionTree", false)

    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NAKED",          1,  400, 1000, false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NODAMAGE",       3,  500, 1500, false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NOWEAPONS",      6,  500, 1500, false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_PROTECTBANDITS", 32, 500, 1500, true,  "", 0)
end

function OnPersist(quest, context)
    local S = HangingTreeEvilState
    S.QuestStartScreenShown = quest:PersistTransferBool(context, "QuestStartScreenShown", S.QuestStartScreenShown)
end

local function CleanUp(quest)
    local S = HangingTreeEvilState
    local bandits = quest:GetAllThingsWithScriptName("HTE_FreedomFighter") or {}
    for _, b in ipairs(bandits) do
        if b and not b:IsNull() and b:IsAlive() then
            quest:RemoveThing(b, false, true)
        end
    end
    if S.Prisoner and not S.Prisoner:IsNull() and S.Prisoner:IsAlive() then
        quest:RemoveThing(S.Prisoner, false, true)
    end
    for _, gName in ipairs({ "GUARD1", "GUARD2" }) do
        local g = quest:GetThingWithScriptName(gName)
        if g and not g:IsNull() and g:IsAlive() then
            quest:RemoveThing(g, false, true)
        end
    end
end

function HTE_BanditYells(quest)
    local S = HangingTreeEvilState
    while true do
        if S.BanditYelledRecently then
            quest:Pause(5.0)
            S.BanditYelledRecently = false
        end
        if not quest:NewScriptFrame() then return end
    end
end

function HTE_WatchForMissionEnd(quest)
    local S = HangingTreeEvilState
    while true do
        if S.MissionTimer >= 0
           and quest:GetTimer(S.MissionTimer) <= 0
           and not S.MissionSucceeded
           and not S.ExecutionerInterrupted then
            if not quest:NewScriptFrame() then return end
            quest:Pause(1.0)
            S.ReasonForFailing = "TEXT_QST_029_FAILURE_TIME_UP"
            if not quest:IsLevelLoaded("HeroDualArea") then
                S.MissionFailed = true
            end
            return
        end
        if not quest:NewScriptFrame() then return end
    end
end

local function ContainsString(list, target)
    for idx, v in ipairs(list) do
        if v == target then return idx end
    end
    return nil
end

function HTE_MonitorRegionPresence(quest)
    local S = HangingTreeEvilState
    S.CurrentLevel = "BowerstoneJail"
    table.insert(S.AreasSpawnedIn, "BowerstoneJail")

    while not quest:IsRegionLoaded(S.CurrentLevel) do
        if not quest:NewScriptFrame() then return end
    end

    while true do
        S.SwitchingRegions = false
        while quest:IsRegionLoaded(S.CurrentLevel) do
            if not quest:NewScriptFrame() then return end
        end

        S.SwitchingRegions = true
        while true do
            local loaded = quest:MsgOnRegionLoaded()
            if type(loaded) == "string" and loaded ~= "" then
                S.CurrentLevel = loaded
                break
            end
            if not quest:NewScriptFrame() then return end
        end

        local startMarker = quest:GetThingWithScriptName("HTE_PartySpawnPoint")
        if startMarker and not startMarker:IsNull() and startMarker:IsAlive() then
            S.SpawnHere = true
            local foundIdx = ContainsString(S.AreasSpawnedIn, S.CurrentLevel)
            if foundIdx then
                S.SpawnHere = false
                if foundIdx ~= #S.AreasSpawnedIn then
                    S.RemoveBandits = true
                end
            end
            if S.SpawnHere then
                table.insert(S.AreasSpawnedIn, S.CurrentLevel)
            end
        else
            S.SpawnHere = false
            S.ReasonForFailing = "TEXT_QST_029_FAILURE_LEFT_MAIN_ROUTE"
            S.MissionFailed    = true
        end

        if S.RemoveBandits then
            S.RemoveBandits = false
        end
        if not quest:NewScriptFrame() then return end
        if not quest:NewScriptFrame() then return end
    end
end

function HTE_WatchForHeroNearExit(quest)
    local exits = quest:GetAllThingsWithDefName("REGION_EXIT_POINT") or {}
    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            for _, exitPt in ipairs(exits) do
                if exitPt and not exitPt:IsNull() and exitPt:IsAlive()
                   and quest:IsDistanceBetweenThingsUnder(hero, exitPt, 8.0) then
                    local cid = quest:AddNewConversation(hero, false, false)
                    quest:AddPersonToConversation(cid, hero)
                    quest:AddLineToConversation(cid, "TEXT_QST_029_BANDIT_DONT_EXIT", hero, hero, false)
                    return
                end
            end
        end
        if not quest:NewScriptFrame() then return end
    end
end

function HTE_MonitorBanditRegion(quest)
    local S = HangingTreeEvilState
    S.BanditsLeftRegion = false
    S.CurrentBanditVector = quest:GetAllThingsWithScriptName("HTE_FreedomFighter") or {}

    while S.BanditsAtNextRegion < #S.CurrentBanditVector do
        if S.BanditKilled then
            S.CurrentBanditVector = quest:GetAllThingsWithScriptName("HTE_FreedomFighter") or {}
            S.BanditKilled = false
        end
        if not quest:NewScriptFrame() then return end
    end

    S.BanditsLeftRegion = true
end

function HTE_CheckBanditFollowStatus(quest)
    local S = HangingTreeEvilState
    local correctExit = quest:GetThingWithScriptName("HTE_BanditExitPoint")

    while true do
        local hero = quest:GetHero()
        if not S.ShouldFollowHero
           and hero and not hero:IsNull()
           and correctExit and not correctExit:IsNull() and correctExit:IsAlive()
           and quest:IsDistanceBetweenThingsUnder(hero, correctExit, 20.0) then
            S.ShouldFollowHero = true
            while not S.SwitchingRegions do
                if not quest:NewScriptFrame() then return end
            end
            S.ShouldFollowHero = false
            while S.SwitchingRegions do
                if not quest:NewScriptFrame() then return end
            end
            if not quest:NewScriptFrame() then return end
            correctExit = quest:GetThingWithScriptName("HTE_BanditExitPoint")
        end
        if not quest:NewScriptFrame() then return end
    end
end

function HTE_MonitorEnemies(quest)
    local S = HangingTreeEvilState
    S.AllEnemiesDead = false

    while S.AnyAlive(S.CurrentEnemyVector) do
        if S.SwitchingRegions then
            while S.SwitchingRegions do
                if not quest:NewScriptFrame() then return end
            end
            S.CurrentEnemyVector = {}
            S.AllEnemiesDead = true
            local remaining = quest:GetAllThingsWithScriptName("HTE_AssaultGuard") or {}
            if S.AnyAlive(remaining) then
                S.CurrentEnemyVector = remaining
                quest:CreateThread("HTE_MonitorEnemies")
            end
            return
        end
        if not quest:NewScriptFrame() then return end
    end

    S.AllEnemiesDead = true
end

local function SpawnParty(quest, numBandits, spawnPoint)
    local S = HangingTreeEvilState
    if numBandits > 0 and spawnPoint and not spawnPoint:IsNull() and spawnPoint:IsAlive() then
        while not S.BanditsLeftRegion do
            if not quest:NewScriptFrame() then return end
        end

        local hero = quest:GetHero()
        local pos  = spawnPoint:GetPos()
        for _ = 1, numBandits do
            local member = quest:CreateCreatureNearby("CREATURE_BANDIT_GRUNT", pos, 3.0, "HTE_FreedomFighter")
            if member and not member:IsNull() and member:IsAlive() then
                if hero and not hero:IsNull() then
                    quest:EntitySetThingAsAllyOfThing(member, hero)
                    quest:EntitySetThingAsAllyOfThing(hero, member)
                    quest:SetEntityAsRegionFollowing(hero, member, true)
                    quest:EntitySetAsAllowedToFollowHero(member, true)
                end
                quest:EntitySetInFaction(member, "FACTION_BANDITS_FRIENDLY")
                quest:AddQuestInfoBarHealth(member, { R = 255, G = 255, B = 255, A = 255 }, "HUD_QUEST_ICON_BANDIT", 1.0)
                quest:MiniMapAddMarker(member, "HUD_ORB_GREEN_SMALL")
            end
        end
    end

    quest:CreateThread("HTE_WatchForHeroNearExit")
    quest:CreateThread("HTE_MonitorBanditRegion")
    quest:CreateThread("HTE_CheckBanditFollowStatus")
end

local function Introduction(quest)
    local S = HangingTreeEvilState
    local bandits = quest:GetAllThingsWithScriptName("HTE_FreedomFighter") or {}
    local actors  = {}

    for i = 1, math.min(4, #bandits) do
        local b = bandits[i]
        if b and not b:IsNull() and b:IsAlive() then
            while not b:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not b:IsAlive() or not quest:NewScriptFrame() then break end
            end
            if b:IsAlive() then
                actors["BAN" .. tostring(i)] = b
            end
        end
    end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not quest:NewScriptFrame() then break end
        end
        actors.HERO = hero
    end

    quest:StartMovieSequence("")
    quest:PauseAllNonScriptedEntities(true)
    quest:FixMovieSequenceCamera(true)
    quest:PlayCutscene("CS_HANGINGTREE_EVIL_INTRO", actors, nil, nil, true)
    quest:FixMovieSequenceCamera(false)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()

    for _, t in pairs(actors) do
        if t and not t:IsNull() and t:IsAlive() then t:ReleaseControl() end
    end

    for _ = 1, 3 do
        if not quest:NewScriptFrame() then return end
    end

    if not S.QuestStartScreenShown then
        quest:KickOffQuestStartScreen(S.GetQuestName(quest), true, false)
        S.QuestStartScreenShown = true
    end
    S.IntroCutscenePlayed = true

    while not S.BanditsStarted do
        if not quest:NewScriptFrame() then return end
    end
end

local function AmbientLine(quest, speaker, listener, key)
    if not speaker or speaker:IsNull() or not speaker:IsAlive() then return end
    local dst = (listener and not listener:IsNull()) and listener or speaker
    local cid = quest:AddNewConversation(speaker, false, false)
    quest:AddPersonToConversation(cid, dst)
    quest:AddLineToConversation(cid, key, speaker, dst, false)
end

local function SpeakWait(quest, speaker, target, key)
    if not speaker or speaker:IsNull() or not speaker:IsAlive() then return end
    local dst = (target and not target:IsNull()) and target or speaker
    speaker:Speak(dst, key, 0, false, true, false)
    while speaker:IsPerformingScriptTask() do
        if not speaker:IsAlive() or not quest:NewScriptFrame() then return end
    end
end

local function Conclusion(quest)
    local S = HangingTreeEvilState
    local activeQuest = S.GetQuestName(quest)
    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_HANGING_TREE_EVIL_OBJECTIVE_02", "ExecutionTree", "BowerstoneSlums")

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetAsOpinionSourceByString(hero, "OPINION_SOURCE_HERO_EVIL_HIGH")
    end

    local executionerReadyToChop = false

    local prisoner = quest:GetThingWithScriptName("HTE_Prisoner")
    if not prisoner or prisoner:IsNull() or not prisoner:IsAlive() then
        local m = quest:GetThingWithScriptName("MK_HTE_OUTRO_PRIS1")
        if m and not m:IsNull() and m:IsAlive() then
            prisoner = quest:CreateCreature("CREATURE_PRISONER", m:GetPos(), "HTE_Prisoner")
            if prisoner and not prisoner:IsNull() and prisoner:IsAlive() then
                quest:MiniMapAddMarker(prisoner, "HUD_ORB_GREEN_SMALL")
            end
        end
    end
    S.Prisoner = prisoner

    local executioner = quest:GetThingWithScriptName("HTE_Executioner")
    if not executioner or executioner:IsNull() or not executioner:IsAlive() then
        local m = quest:GetThingWithScriptName("MK_HTE_OUTRO_EXEC")
        if m and not m:IsNull() and m:IsAlive() then
            executioner = quest:CreateCreature("CREATURE_EXECUTIONER", m:GetPos(), "HTE_Executioner")
        end
    end
    S.Executioner = executioner
    if executioner and not executioner:IsNull() and executioner:IsAlive() then
        quest:ModifyThingHealth(executioner, 150.0, false)
    end

    local g1PosMarker = quest:GetThingWithScriptName("MK_HTE_GUARD1")
    local g2PosMarker = quest:GetThingWithScriptName("MK_HTE_GUARD2")
    local guard1 = (g1PosMarker and not g1PosMarker:IsNull() and g1PosMarker:IsAlive())
        and quest:CreateCreature("CREATURE_BS_GUARD", g1PosMarker:GetPos(), "GUARD1") or nil
    local guard2 = (g2PosMarker and not g2PosMarker:IsNull() and g2PosMarker:IsAlive())
        and quest:CreateCreature("CREATURE_BS_GUARD", g2PosMarker:GetPos(), "GUARD2") or nil

    local helperBandit = quest:GetRandomThingWithScriptName("HTE_FreedomFighter")
    if not helperBandit or helperBandit:IsNull() or not helperBandit:IsAlive() then
        if hero and not hero:IsNull() then
            helperBandit = quest:CreateCreatureNearby("CREATURE_BANDIT_GRUNT", hero:GetPos(), 3.0, "HTE_FreedomFighter")
            if helperBandit and not helperBandit:IsNull() and helperBandit:IsAlive() then
                quest:MiniMapAddMarker(helperBandit, "HUD_ORB_GREEN_SMALL")
                quest:AddQuestInfoBarHealth(helperBandit, { R = 255, G = 255, B = 255, A = 255 }, "HUD_QUEST_ICON_BANDIT", 1.0)
            end
        end
    end

    local execMarker = quest:GetThingWithScriptName("MK_HTG_EXEC_EXEC")
    local prisMarker = quest:GetThingWithScriptName("MK_HTG_EXEC_PRIS")
    local executionerPos = (execMarker and not execMarker:IsNull() and execMarker:IsAlive()) and execMarker:GetPos() or nil
    local prisonerPos    = (prisMarker and not prisMarker:IsNull() and prisMarker:IsAlive()) and prisMarker:GetPos() or nil

    if executioner and not executioner:IsNull() and executioner:IsAlive() then
        quest:EntitySetInFaction(executioner, "FACTION_VILLAGER")
        if hero and not hero:IsNull() then
            quest:EntitySetThingAsEnemyOfThing(executioner, hero)
        end
    end

    for _, t in ipairs({ prisoner, executioner, guard1, guard2, hero }) do
        if t and not t:IsNull() and t:IsAlive() then
            while not t:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not t:IsAlive() or not quest:NewScriptFrame() then break end
            end
        end
    end

    quest:StartMovieSequence("")
    quest:PauseAllNonScriptedEntities(true)
    quest:PlayCutscene("CS_HANGINGTREE_EVIL_OUTRO", {
        HERO   = hero,
        PRIS   = prisoner,
        EXEC   = executioner,
        GUARD1 = guard1,
        GUARD2 = guard2,
    }, nil, nil, true)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()

    if hero and not hero:IsNull() then hero:ReleaseControl() end

    AmbientLine(quest, executioner, executioner, "TEXT_QST_029_EXECUTIONER_INTRODUCTION")
    quest:DisplayQuestInfo(true)

    if not prisoner or prisoner:IsNull() or not prisoner:IsAlive() then
        S.ReasonForFailing = "TEXT_QST_029_FAILURE_PRISONER_KILLED"
        S.MissionFailed    = true
    end

    AmbientLine(quest, guard1, guard2, "TEXT_QST_029_GUARD_SPOTTED_HERO")

    if guard1 and not guard1:IsNull() and guard1:IsAlive() then guard1:ReleaseControl() end
    if guard2 and not guard2:IsNull() and guard2:IsAlive() then guard2:ReleaseControl() end

    hero = quest:GetHero()
    if hero and not hero:IsNull() then
        if guard1 and not guard1:IsNull() and guard1:IsAlive() then quest:GiveThingBestEnemyTarget(guard1, hero) end
        if guard2 and not guard2:IsNull() and guard2:IsAlive() then quest:GiveThingBestEnemyTarget(guard2, hero) end
    end
    if helperBandit and not helperBandit:IsNull() and helperBandit:IsAlive()
       and guard1 and not guard1:IsNull() and guard1:IsAlive() then
        quest:GiveThingBestEnemyTarget(helperBandit, guard1)
    end

    AmbientLine(quest, executioner, executioner, "TEXT_QST_029_EXECUTIONER_RABBLE_ROUSING")

    if prisoner and not prisoner:IsNull() and prisoner:IsAlive() and prisonerPos then
        prisoner:MoveToPosition(prisonerPos, 0.0, ENTITY_MOVE_WALK, false, true)
    end
    quest:Pause(1.0)
    if executioner and not executioner:IsNull() and executioner:IsAlive() and executionerPos then
        executioner:MoveToPosition(executionerPos, 0.0, ENTITY_MOVE_WALK, false, true)
    end

    -- Wait loop until Executioner interrupted or timer hits 0
    while true do
        hero = quest:GetHero()
        if S.MissionTimer >= 0 and quest:GetTimer(S.MissionTimer) <= 0 then
            if not quest:NewScriptFrame() then return end
            quest:Pause(1.0)
            if executioner and not executioner:IsNull() and executioner:IsAlive() then
                executionerReadyToChop = true
            end
        end

        if executioner and not executioner:IsNull() then
            if executioner:MsgIsHitBy("") or executioner:MsgIsKilledBy("")
               or (hero and not hero:IsNull() and executioner:IsAlive() and quest:IsDistanceBetweenThingsUnder(executioner, hero, 3.0)) then
                S.ExecutionerInterrupted = true
                S.AudienceLeggit         = true
                break
            end
        else
            S.ExecutionerInterrupted = true
            S.AudienceLeggit         = true
            break
        end

        if prisoner and not prisoner:IsNull() and prisoner:MsgIsKilledBy("") then
            S.ReasonForFailing = "TEXT_QST_029_FAILURE_PRISONER_KILLED"
            S.MissionFailed    = true
        end

        if executionerReadyToChop then
            break
        end
        if not quest:NewScriptFrame() then return end
    end

    if not S.ExecutionerInterrupted and executioner and not executioner:IsNull() and executioner:IsAlive()
       and prisoner and not prisoner:IsNull() and prisoner:IsAlive() then
        hero = quest:GetHero()
        if hero and not hero:IsNull() then
            while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame() then return end
            end
        end
        quest:StartMovieSequence("")
        quest:PauseAllNonScriptedEntities(true)
        quest:PlayCutscene("CS_HANGINGTREE_EVIL_EXECUTION", {
            HERO = hero,
            PRIS = prisoner,
            EXEC = executioner,
        }, nil, nil, true)
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()

        if hero and not hero:IsNull() then hero:ReleaseControl() end
        if executioner and not executioner:IsNull() and executioner:IsAlive() then executioner:ReleaseControl() end
        if prisoner and not prisoner:IsNull() and prisoner:IsAlive() then prisoner:ReleaseControl() end

        S.ReasonForFailing = "TEXT_QST_029_FAILURE_PRISONER_KILLED"
        S.MissionFailed    = true
        quest:DisplayQuestInfo(false)
        return
    else
        if S.TimerGUIIndex >= 0 then
            quest:RemoveQuestInfoElement(S.TimerGUIIndex)
            S.TimerGUIIndex = -1
        end
        quest:DisplayQuestInfo(false)

        if executioner and not executioner:IsNull() and executioner:IsAlive() then
            executioner:ReleaseControl()
            hero = quest:GetHero()
            if hero and not hero:IsNull() then
                quest:GiveThingBestEnemyTarget(executioner, hero)
            end
            while not executioner:IsDead() do
                if not quest:NewScriptFrame() then return end
            end
        end

        if prisoner and not prisoner:IsNull() and prisoner:IsAlive() then
            prisoner:ClearCommands()
        end
        if not quest:NewScriptFrame() then return end
        if not quest:NewScriptFrame() then return end
        if prisoner and not prisoner:IsNull() and prisoner:IsAlive() then
            prisoner:ClearCommands()
        end

        hero = quest:GetHero()
        if hero and not hero:IsNull() then
            while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame() then return end
            end
        end
        quest:StartMovieSequence("")
        quest:PauseAllNonScriptedEntities(true)
        quest:FixMovieSequenceCamera(true)
        quest:PlayCutscene("CS_HANGINGTREE_EVIL_ESCAPE", {
            HERO = hero,
            PRIS = prisoner,
        }, nil, nil, true)
        quest:FixMovieSequenceCamera(false)
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()

        if hero and not hero:IsNull() then hero:ReleaseControl() end
        if prisoner and not prisoner:IsNull() and prisoner:IsAlive() then prisoner:ReleaseControl() end

        S.MissionSucceeded = true
        quest:DisplayQuestInfo(false)
    end
end

function HTE_DoMission(quest)
    local S = HangingTreeEvilState
    quest:CreateThread("HTE_WatchForMissionEnd")
    quest:CreateThread("HTE_MonitorRegionPresence")

    while not quest:IsLevelLoaded("BowerstoneJail") do
        if not quest:NewScriptFrame() then return end
    end

    S.HTE_State = 1

    while true do
        while S.HTE_State == 1 do
            while S.SwitchingRegions do
                if not quest:NewScriptFrame() then return end
            end
            if S.SpawnHere then
                local sp = quest:GetThingWithScriptName("HTE_PartySpawnPoint")
                SpawnParty(quest, S.CurrentBandits, sp)
                Introduction(quest)
            end
            while not S.BanditsStarted do
                if not quest:NewScriptFrame() then return end
            end
            quest:SetTimer(S.MissionTimer, HTE_MISSION_TIMER)
            S.TimerGUIIndex = quest:AddQuestInfoTimer(S.MissionTimer, "HUD_CLOCK_ICON", 1.0)
            quest:DisplayQuestInfo(true)
            S.HTE_State = 2
            if not quest:NewScriptFrame() then return end
        end

        while S.HTE_State == 2 do
            if quest:IsLevelLoaded("HeroDualArea") then
                S.HTE_State = 6
                break
            end
            if not quest:NewScriptFrame() then return end
        end

        if S.HTE_State == 6 then
            Conclusion(quest)
            if not S.MissionFailed then
                S.MissionSucceeded = true
            end
            return
        end

        if not quest:NewScriptFrame() then return end
    end
end

function Main(quest)
    local S = HangingTreeEvilState
    local activeQuest = S.GetQuestName(quest)

    S.MissionTimer = quest:RegisterTimer()
    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_HANGING_TREE_EVIL_OBJECTIVE_01", "ExecutionTree", "BowerstoneSlums")

    while not quest:IsLevelLoaded("BowerstoneJail") do
        if not quest:NewScriptFrame() then return end
    end

    quest:SetTimer(S.MissionTimer, 1000)
    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_HANGING_TREE_EVIL_OBJECTIVE_01", "ExecutionTree", "BowerstoneSlums")

    quest:AddEntityBinding("HTE_AmbushPoint",    "HangingTreeEvil/Entities/HTE_AmbushPoint")
    quest:AddEntityBinding("HTE_AssaultGuard",   "HangingTreeEvil/Entities/HTE_AssaultGuard")
    quest:AddEntityBinding("HTE_FreedomFighter", "HangingTreeEvil/Entities/HTE_FreedomFighter")
    quest:AddEntityBinding("HTE_Audience",       "HangingTreeEvil/Entities/HTE_Audience")
    quest:AddEntityBinding("HTE_Prisoner",       "HangingTreeEvil/Entities/HTE_Prisoner")
    quest:AddEntityBinding("HTE_Executioner",    "HangingTreeEvil/Entities/HTE_Executioner")
    quest:AddEntityBinding("GUARD1",             "HangingTreeEvil/Entities/GUARD1")
    quest:AddEntityBinding("GUARD2",             "HangingTreeEvil/Entities/GUARD2")
    quest:FinalizeEntityBindings()

    quest:CreateThread("HTE_DoMission")
    quest:CreateThread("HTE_BanditYells")

    while not S.MissionSucceeded and not S.MissionFailed do
        if not quest:NewScriptFrame() then return end
    end

    if S.MissionSucceeded then
        CleanUp(quest)
        quest:Pause(1.0)
        quest:SetQuestAsCompleted(activeQuest, true, true, false)
        quest:GiveHeroMorality(HTE_COMPLETION_MORALITY)
        quest:RemoveQuestCardFromGuild("Q_HangingTreeGood")
    else
        quest:FadeScreenOut(2.0, 0.5)
        CleanUp(quest)
        quest:Pause(2.0)
        quest:SetQuestAsFailed(activeQuest, true, S.ReasonForFailing, true)
    end

    quest:FadeScreenIn()
    quest:SetCreatureGeneratorsEnabled("BowerstoneJail", true)
    quest:SetCreatureGeneratorsEnabled("GibbetWoods", true)
    quest:SetCreatureGeneratorsEnabled("DesertedFarm", true)
    quest:SetCreatureGeneratorsEnabled("ExecutionTree", true)
    quest:DeactivateQuestLater(activeQuest, 0)
end
