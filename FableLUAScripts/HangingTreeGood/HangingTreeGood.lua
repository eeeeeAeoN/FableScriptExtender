-- HangingTreeGood.lua
-- Main quest script for Q_HangingTreeGood
-- Ported from NScript::CQ_HangingTreeGoodScript

local SCRIPT_AI_PRIORITY_HIGH    = 3
local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_WALK           = 0
local HERO_ABILITY_HEAL_LIFE     = 14

local HTG_COMPLETION_MORALITY        = 0.07
local HTG_KILLED_PRISONER_GOLD       = 2000
local HTG_KILLED_PRISONER_RENOWN     = 10

HangingTreeGoodState = HangingTreeGoodState or {}

function HangingTreeGoodState.Reset()
    local S = HangingTreeGoodState
    S.LeaderSpokenTo                = true
    S.PartySuccessfullySetUp        = false
    S.MissionSucceeded              = false
    S.MissionFailed                 = false
    S.SwitchingRegions              = false
    S.ReassignLeaderNow             = false
    S.PartyDefeated                 = false
    S.SpawnHere                     = true
    S.AtWayPoint                    = false
    S.HeroKilledPrisoner            = false
    S.QuestStartScreenShown         = false
    S.PartyReadyToTransition        = false
    S.BanditYelledOut               = false
    S.ExecutionerBeenAttacked       = false
    S.ExecutionerBeenAttackedByHero = false
    S.BanditsFlee                   = false
    S.PrisonerEscaping              = false
    S.ExitCutsceneStart             = false
    S.HTG_State                     = 0
    S.CurrentWayPoint               = 1
    S.CurrentGuards                 = 2
    S.Leader                        = nil
    S.Prisoner                      = nil
    S.PartySpawnPoint               = nil
    S.ActiveWayPoint                = nil
    S.seh_Prisoner                  = nil
    S.CurrentLevel                  = ""
    S.ReasonForFailing              = ""
    S.CurrentEnemyVector            = {}
    S.CurrentGuardVector            = {}
    S.AreasSpawnedIn                = {}
    S.GuardsHealthVector            = {}
end

function HangingTreeGoodState.GetQuestName(quest)
    local q = quest:GetActiveQuestName()
    if q and q ~= "" then return q end
    return "Q_HangingTreeGood"
end

function HangingTreeGoodState.HitByHero(me)
    if not me or me:IsNull() then return false end
    if me:MsgIsHitBy("SCRIPT_NAME_HERO") then return true end
    if me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
       and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE, "SCRIPT_NAME_HERO") then
        return true
    end
    return false
end

local function AnyAlive(list)
    if type(list) ~= "table" then return false end
    for _, t in ipairs(list) do
        if t and not t:IsNull() and t:IsAlive() then
            return true
        end
    end
    return false
end

function HangingTreeGoodState.SpawnEnemies(quest, spawnPos, enemyType, numberOfEnemies)
    local S = HangingTreeGoodState
    if S.HTG_State == 3 or not S.Leader or S.Leader:IsNull() or S.Leader:IsDead() then
        return
    end

    if S.HTG_State == 4 or S.HTG_State == 3 then
        local waitTimer = quest:RegisterTimer()
        quest:SetTimer(waitTimer, 10)
        while quest:GetTimer(waitTimer) > 0 and (S.HTG_State == 4 or S.HTG_State == 3) do
            if not quest:NewScriptFrame() then
                quest:DeregisterTimer(waitTimer)
                return
            end
        end
        local expired = quest:GetTimer(waitTimer) <= 0
        quest:DeregisterTimer(waitTimer)
        if expired then return end
    end

    quest:SetCreatureCreationDelayFrames(1)
    local prisoner = quest:GetThingWithScriptName("HTG_Prisoner")
    for _ = 1, numberOfEnemies do
        local enemy = quest:CreateCreatureNearby(enemyType, spawnPos, 1.0, "HTG_FreedomFighter")
        if enemy and not enemy:IsNull() and enemy:IsAlive() then
            if S.Leader and not S.Leader:IsNull() and S.Leader:IsAlive() then
                quest:GiveThingBestEnemyTarget(enemy, S.Leader)
            end
            if prisoner and not prisoner:IsNull() and prisoner:IsAlive() then
                quest:EntitySetThingAsAllyOfThing(enemy, prisoner)
            end
        end
    end
    quest:ResetCreatureCreationDelayFrames()

    S.CurrentEnemyVector = quest:GetAllThingsWithScriptName("HTG_FreedomFighter") or {}
    local hero = quest:GetHero()
    if #S.CurrentEnemyVector > 0 and S.CurrentEnemyVector[1]:IsAlive() and hero and not hero:IsNull() then
        local cid = quest:AddNewConversation(S.CurrentEnemyVector[1], false, false)
        quest:AddPersonToConversation(cid, hero)
        quest:AddLineToConversation(cid, "TEXT_QST_029_BANDIT_CHARGE", S.CurrentEnemyVector[1], hero, false)
    end
    S.HTG_State = 5
end

function Init(quest)
    HangingTreeGoodState.Reset()
    local activeQuest = HangingTreeGoodState.GetQuestName(quest)

    quest:AddQuestRegion(activeQuest, "BowerstoneJail")
    quest:AddQuestRegion(activeQuest, "DesertedFarm")
    quest:AddQuestRegion(activeQuest, "GibbetWoods")
    quest:AddQuestRegion(activeQuest, "ExecutionTree")

    quest:SetCreatureGeneratorsEnabled("BowerstoneJail", false)
    quest:SetCreatureGeneratorsEnabled("GibbetWoods", false)
    quest:SetCreatureGeneratorsEnabled("DesertedFarm", false)
    quest:SetCreatureGeneratorsEnabled("ExecutionTree", false)

    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NAKED",         1,  400, 1000, false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NODAMAGE",      3,  500, 1500, false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NOWEAPONS",     6,  500, 1500, false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_PROTECTGUARDS", 33, 500, 1500, false, "", 0)
end

function OnPersist(quest, context)
    local S = HangingTreeGoodState
    S.QuestStartScreenShown = quest:PersistTransferBool(context, "QuestStartScreenShown", S.QuestStartScreenShown)
end

local function UpdateWayPoint(quest)
    local S = HangingTreeGoodState
    S.ActiveWayPoint = quest:GetThingWithScriptName("HTG_WayPoint" .. tostring(S.CurrentWayPoint))
    return S.ActiveWayPoint and not S.ActiveWayPoint:IsNull() and S.ActiveWayPoint:IsAlive()
end

local function ReassignLeader(quest)
    local S = HangingTreeGoodState
    if S.MissionSucceeded or S.MissionFailed then return end

    S.CurrentGuardVector = quest:GetAllThingsWithScriptName("HTG_Guard") or {}
    if #S.CurrentGuardVector > 0 and S.CurrentGuardVector[1]:IsAlive() then
        S.Leader               = S.CurrentGuardVector[1]
        S.ReassignLeaderNow    = false
        S.PartySuccessfullySetUp = true
    else
        S.Leader               = quest:GetHero()
        S.PartySuccessfullySetUp = true
    end
end

local function GetGuardsHealth(quest)
    local S = HangingTreeGoodState
    S.GuardsHealthVector = {}
    for _, g in ipairs(S.CurrentGuardVector) do
        if g and not g:IsNull() then
            table.insert(S.GuardsHealthVector, quest:GetHealth(g))
        end
    end
end

local function SetGuardsHealth(quest)
    local S = HangingTreeGoodState
    if #S.GuardsHealthVector == 0 then return end
    for i, g in ipairs(S.CurrentGuardVector) do
        local savedHP = S.GuardsHealthVector[i]
        if savedHP and savedHP ~= 0.0 and g and not g:IsNull() and g:IsAlive() then
            local curHP = math.floor(quest:GetHealth(g))
            quest:ModifyThingHealth(g, savedHP - curHP, false)
        end
    end
    S.GuardsHealthVector = {}
end

local function RemoveParty(quest, doMovie)
    local S = HangingTreeGoodState
    S.CurrentGuardVector = quest:GetAllThingsWithScriptName("HTG_Guard") or {}
    local exitCam = quest:GetThingWithScriptName("HTG_ExitCam")

    if doMovie then
        quest:StartMovieSequence("")
        quest:PauseAllNonScriptedEntities(true)
        if exitCam and not exitCam:IsNull() and exitCam:IsAlive() then
            quest:CameraUseCameraPoint(exitCam, {}, {}, -1.0, 0, -1)
        end
        S.ExitCutsceneStart = true
        quest:Pause(3.0)
        quest:FadeScreenOut(1.0, 1.0)
        quest:Pause(1.0)
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
    end

    for _, g in ipairs(S.CurrentGuardVector) do
        if g and not g:IsNull() and g:IsAlive() then
            quest:RemoveThing(g, false, true)
        end
    end
    S.CurrentGuardVector = {}

    local prisoner = quest:GetThingWithScriptName("HTG_Prisoner")
    if prisoner and not prisoner:IsNull() and prisoner:IsAlive() then
        quest:RemoveThing(prisoner, false, true)
    end
    S.Prisoner = nil
    S.ExitCutsceneStart = false

    if doMovie then
        quest:CameraDefault()
        quest:FadeScreenIn()
    end
    S.PartySuccessfullySetUp = false
end

local function RemoveDregs(quest)
    local S = HangingTreeGoodState
    for _, e in ipairs(S.CurrentEnemyVector) do
        if e and not e:IsNull() and e:IsAlive() then
            e:FadeOutAndKillEntity(true, 0.5, true)
        end
    end
    S.CurrentEnemyVector = {}
end

local function CleanUp(quest)
    for _, scriptName in ipairs({ "HTG_FreedomFighter", "HTG_Audience" }) do
        local list = quest:GetAllThingsWithScriptName(scriptName) or {}
        for _, t in ipairs(list) do
            if t and not t:IsNull() and t:IsAlive() then
                quest:RemoveThing(t, false, true)
            end
        end
    end
    for _, singleName in ipairs({ "HTG_Prisoner", "HTG_Executioner" }) do
        local t = quest:GetThingWithScriptName(singleName)
        if t and not t:IsNull() and t:IsAlive() then
            quest:RemoveThing(t, false, true)
        end
    end
end

local function DoCutscene(quest, cutsceneID)
    local S = HangingTreeGoodState
    local hero = quest:GetHero()

    if cutsceneID == 0 then
        if hero and not hero:IsNull() then
            while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame() then return end
            end
        end
        quest:StartMovieSequence("")
        quest:PauseAllNonScriptedEntities(true)
        quest:FixMovieSequenceCamera(true)
        quest:PlayCutscene("CS_HANGINGTREE_GOOD", { HERO = hero }, nil, nil, true)
        quest:FixMovieSequenceCamera(false)
        if not S.QuestStartScreenShown then
            quest:KickOffQuestStartScreen(S.GetQuestName(quest), true, false)
            S.QuestStartScreenShown = true
        end
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
        if hero and not hero:IsNull() then hero:ReleaseControl() end
    elseif cutsceneID == 1 then
        local executioner = quest:GetThingWithScriptName("HTG_Executioner")
        local prisoner    = quest:GetThingWithScriptName("HTG_Prisoner")
        for _, t in ipairs({ executioner, prisoner, hero }) do
            if t and not t:IsNull() and t:IsAlive() then
                while not t:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not t:IsAlive() or not quest:NewScriptFrame() then break end
                end
            end
        end
        quest:StartMovieSequence("")
        quest:PauseAllNonScriptedEntities(true)
        quest:FixMovieSequenceCamera(true)
        quest:PlayCutscene("CS_HANGINGTREE_GOOD_EXECUTION", {
            HERO = hero,
            PRIS = prisoner,
            EXEC = executioner,
        }, nil, nil, true)
        quest:FixMovieSequenceCamera(false)
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()

        for _, t in ipairs({ executioner, prisoner, hero }) do
            if t and not t:IsNull() and t:IsAlive() then t:ReleaseControl() end
        end
    end
end

function HTG_WatchForHeroNearExit(quest)
    local S     = HangingTreeGoodState
    local exits = quest:GetAllThingsWithDefName("REGION_EXIT_POINT") or {}
    while true do
        local hero     = quest:GetHero()
        local prisoner = quest:GetThingWithScriptName("HTG_Prisoner")
        if hero and not hero:IsNull() then
            for _, exitPt in ipairs(exits) do
                if exitPt and not exitPt:IsNull() and exitPt:IsAlive()
                   and quest:IsDistanceBetweenThingsUnder(hero, exitPt, 8.0)
                   and (not prisoner or prisoner:IsNull() or quest:IsDistanceBetweenThingsOver(hero, prisoner, 3.0)) then
                    if S.Leader and not S.Leader:IsNull() and S.Leader:IsAlive() then
                        local cid = quest:AddNewConversation(S.Leader, false, false)
                        quest:AddPersonToConversation(cid, hero)
                        quest:AddLineToConversation(cid, "TEXT_QST_030_GUARD_DONT_EXIT", S.Leader, hero, false)
                    end
                    return
                end
            end
        end
        if not quest:NewScriptFrame() then return end
    end
end

local function SpawnParty(quest, remainingGuards, spawnPoint)
    local S = HangingTreeGoodState
    UpdateWayPoint(quest)
    local activeQuest = S.GetQuestName(quest)
    local executioner = quest:GetThingWithScriptName("HTG_Executioner")
    local execAlive   = executioner and not executioner:IsNull() and executioner:IsAlive()

    local curSpawn = spawnPoint
    for _ = 1, remainingGuards do
        if curSpawn and not curSpawn:IsNull() and curSpawn:IsAlive() then
            local newGuard = quest:CreateCreatureNearby("CREATURE_BS_GUARD", curSpawn:GetPos(), 7.0, "HTG_Guard")
            if newGuard and not newGuard:IsNull() and newGuard:IsAlive() then
                quest:AddQuestInfoBarHealth(newGuard, { R = 255, G = 255, B = 255, A = 255 }, "HUD_QUEST_ICON_GUARD", 1.0)
                quest:EntityAttachToScript(newGuard, activeQuest)
                if execAlive then
                    quest:EntitySetThingAsAllyOfThing(newGuard, executioner)
                end
                curSpawn = newGuard
            end
        end
    end

    quest:DisplayQuestInfo(true)
    ReassignLeader(quest)

    if curSpawn and not curSpawn:IsNull() and curSpawn:IsAlive() then
        local prisoner = quest:CreateCreatureNearby("CREATURE_PRISONER", curSpawn:GetPos(), 1.0, "HTG_Prisoner")
        if prisoner and not prisoner:IsNull() and prisoner:IsAlive() then
            quest:EntityAttachToScript(prisoner, activeQuest)
        end
        S.Prisoner = prisoner
    end

    S.PartySuccessfullySetUp = true
    quest:CreateThread("HTG_WatchForHeroNearExit")
end

local function ContainsString(list, target)
    for _, v in ipairs(list) do
        if v == target then return true end
    end
    return false
end

function HTG_MonitorRegionPresence(quest)
    local S = HangingTreeGoodState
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

        local startMarker = quest:GetThingWithScriptName("HTG_PartySpawnPoint")
        if startMarker and not startMarker:IsNull() and startMarker:IsAlive() then
            S.SpawnHere = true
            if ContainsString(S.AreasSpawnedIn, S.CurrentLevel) then
                S.SpawnHere = false
            end
            if not S.PartyReadyToTransition then
                S.SpawnHere = false
            end
            if S.SpawnHere then
                table.insert(S.AreasSpawnedIn, S.CurrentLevel)
            end
        else
            S.SpawnHere        = false
            S.ReasonForFailing = "TEXT_QST_030_FAILURE_LEFT_MAIN_ROUTE"
            S.MissionFailed    = true
        end

        if not quest:NewScriptFrame() then return end
        if not quest:NewScriptFrame() then return end
    end
end

function HTG_WatchForMissionEnd(quest)
    local S = HangingTreeGoodState
    while true do
        if S.CurrentGuards == 0 then
            S.ReasonForFailing = "TEXT_QST_030_FAILURE_GUARDS_KILLED"
            S.MissionFailed    = true
            return
        end
        if not quest:NewScriptFrame() then return end
    end
end

function HTG_MonitorHeroProximity(quest)
    local S = HangingTreeGoodState
    while true do
        local hero     = quest:GetHero()
        local prisoner = quest:GetThingWithScriptName("HTG_Prisoner")
        if S.HTG_State == 2
           and hero and not hero:IsNull()
           and prisoner and not prisoner:IsNull() and prisoner:IsAlive()
           and quest:IsDistanceBetweenThingsOver(hero, prisoner, 15.0) then
            S.HTG_State = 4
            if S.Leader and not S.Leader:IsNull() and S.Leader:IsAlive() then
                local cid = quest:AddNewConversation(S.Leader, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, "TEXT_QST_030_GUARD_GET_BACK_HERE", S.Leader, hero, false)
            end
            while not S.SwitchingRegions
                  and prisoner:IsAlive()
                  and quest:IsDistanceBetweenThingsOver(hero, prisoner, 15.0) do
                if not quest:NewScriptFrame() then return end
                hero = quest:GetHero()
            end
            S.HTG_State = 2
        end
        if not quest:NewScriptFrame() then return end
    end
end

local CONV_TWO_GUARDS = {
    [1] = {
        { 1, 2, "TEXT_QST_030_BSJ_CONVERSATION_GUARD1_1" },
        { 2, 1, "TEXT_QST_030_BSJ_CONVERSATION_GUARD2_1" },
        { 1, 2, "TEXT_QST_030_BSJ_CONVERSATION_GUARD1_2", checkState4 = true },
    },
    [2] = {
        { 1, 0, "TEXT_QST_030_DFO_CONVERSATION_GUARD1_1" },
        { 3, 1, "TEXT_QST_030_DFO_CONVERSATION_PRISONER_1" },
        { 1, 2, "TEXT_QST_030_DFO_CONVERSATION_GUARD1_2", checkState4 = true },
    },
    [3] = {
        { 1, 2, "TEXT_QST_030_DFT_CONVERSATION_GUARD1_1" },
        { 2, 1, "TEXT_QST_030_DFT_CONVERSATION_GUARD2_1" },
        { 1, 2, "TEXT_QST_030_DFT_CONVERSATION_GUARD1_2", checkState4 = true },
    },
    [4] = {
        { 2, 1, "TEXT_QST_030_GW_CONVERSATION_GUARD2_1" },
        { 1, 2, "TEXT_QST_030_GW_CONVERSATION_GUARD1_1" },
        { 2, 1, "TEXT_QST_030_GW_CONVERSATION_GUARD2_2", checkState4 = true },
    },
}

local CONV_ONE_GUARD = {
    [1] = {
        { 1, 3, "TEXT_QST_030_BSJ_CONVERSATION_GUARDSOLO_1" },
        { 3, 1, "TEXT_QST_030_BSJ_CONVERSATION_PRISONERSOLO_1" },
    },
    [2] = {
        { 1, 0, "TEXT_QST_030_DFO_CONVERSATION_GUARDSOLO_1" },
        { 3, 1, "TEXT_QST_030_DFO_CONVERSATION_PRISONERSOLO_1" },
    },
    [3] = {
        { 1, 0, "TEXT_QST_030_DFT_CONVERSATION_GUARDSOLO_1" },
        { 3, 1, "TEXT_QST_030_DFT_CONVERSATION_PRISONERSOLO_1" },
    },
    [4] = {
        { 1, 3, "TEXT_QST_030_GW_CONVERSATION_GUARDSOLO_1" },
        { 3, 1, "TEXT_QST_030_GW_CONVERSATION_PRISONER_1" },
    },
}

function HTG_DoConversations(quest)
    local S = HangingTreeGoodState
    while not S.PartySuccessfullySetUp do
        if not quest:NewScriptFrame() then return end
    end

    local guards   = quest:GetAllThingsWithScriptName("HTG_Guard") or {}
    local prisoner = quest:GetThingWithScriptName("HTG_Prisoner")
    if #guards == 0 or not guards[1]:IsAlive() then return end

    local nearestTP = quest:GetNearestWithScriptName(guards[1], "HTG_TalkingPoint")

    while AnyAlive(guards) do
        if not nearestTP or nearestTP:IsNull() or not nearestTP:IsAlive() then
            return
        end

        while not prisoner or prisoner:IsNull() or not prisoner:IsAlive()
              or quest:IsDistanceBetweenThingsOver(prisoner, nearestTP, 7.0) do
            prisoner = quest:GetThingWithScriptName("HTG_Prisoner")
            if not AnyAlive(guards) or not quest:NewScriptFrame() then return end
        end

        guards = quest:GetAllThingsWithScriptName("HTG_Guard") or {}
        local aliveGuards = {}
        for _, g in ipairs(guards) do
            if g and not g:IsNull() and g:IsAlive() then table.insert(aliveGuards, g) end
        end

        local pointID = tonumber(nearestTP:GetDataString()) or 1
        local hero    = quest:GetHero()

        if #aliveGuards >= 2 and prisoner and prisoner:IsAlive() then
            local scriptLines = CONV_TWO_GUARDS[pointID]
            if scriptLines then
                local roles = { [0] = hero, [1] = aliveGuards[1], [2] = aliveGuards[2], [3] = prisoner }
                local cid = quest:AddNewConversation(aliveGuards[1], false, false)
                quest:AddPersonToConversation(cid, aliveGuards[2])
                quest:AddPersonToConversation(cid, prisoner)
                if hero and not hero:IsNull() then quest:AddPersonToConversation(cid, hero) end
                for _, entry in ipairs(scriptLines) do
                    if not entry.checkState4 or S.HTG_State ~= 4 then
                        local spk = roles[entry[1]]
                        local dst = roles[entry[2]]
                        if spk and not spk:IsNull() and dst and not dst:IsNull() then
                            quest:AddLineToConversation(cid, entry[3], spk, dst, false)
                        end
                    end
                end
            end
        elseif #aliveGuards == 1 and prisoner and prisoner:IsAlive() then
            local scriptLines = CONV_ONE_GUARD[pointID]
            if scriptLines then
                local roles = { [0] = hero, [1] = aliveGuards[1], [3] = prisoner }
                local cid = quest:AddNewConversation(aliveGuards[1], false, false)
                quest:AddPersonToConversation(cid, prisoner)
                if hero and not hero:IsNull() then quest:AddPersonToConversation(cid, hero) end
                for _, entry in ipairs(scriptLines) do
                    local spk = roles[entry[1]]
                    local dst = roles[entry[2]]
                    if spk and not spk:IsNull() and dst and not dst:IsNull() then
                        quest:AddLineToConversation(cid, entry[3], spk, dst, false)
                    end
                end
            end
        end

        quest:RemoveThing(nearestTP, false, true)
        if #aliveGuards > 0 then
            nearestTP = quest:GetNearestWithScriptName(aliveGuards[1], "HTG_TalkingPoint")
        else
            return
        end
        if not quest:NewScriptFrame() then return end
    end
end

local function FinalRound(quest)
    local S = HangingTreeGoodState
    local activeQuest = S.GetQuestName(quest)
    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_HANGING_TREE_GOOD_OBJECTIVE_02", "", "BowerstoneSlums")

    local finalAmbush   = quest:GetThingWithScriptName("HTG_FinalAmbushPoint")
    local boss          = quest:GetThingWithScriptName("HTG_Boss")
    local execStand     = quest:GetThingWithScriptName("HTG_ExecutionerStandPoint")
    local choppingBlock = quest:GetThingWithScriptName("HTG_ChoppingBlock")
    local executioner   = quest:GetThingWithScriptName("HTG_Executioner")
    local prisoner      = quest:GetThingWithScriptName("HTG_Prisoner")
    local hero          = quest:GetHero()

    if (not executioner or executioner:IsNull() or not executioner:IsAlive())
       and execStand and not execStand:IsNull() and execStand:IsAlive() then
        executioner = quest:CreateCreature("CREATURE_EXECUTIONER", execStand:GetPos(), "HTG_Executioner")
    end

    if executioner and not executioner:IsNull() and executioner:IsAlive() then
        quest:MiniMapAddMarker(executioner, "HUD_ORB_QUEST_CORE")
        quest:EntitySetInFaction(executioner, "FACTION_VILLAGER")
        if hero and not hero:IsNull() then
            quest:EntitySetThingAsAllyOfThing(executioner, hero)
            quest:EntitySetThingAsAllyOfThing(hero, executioner)
        end
        for _, g in ipairs(S.CurrentGuardVector) do
            if g and not g:IsNull() and g:IsAlive() then
                quest:EntitySetThingAsAllyOfThing(executioner, g)
                quest:EntitySetThingAsAllyOfThing(g, executioner)
            end
        end
        quest:EntitySetAsOpinionSourceByString(executioner, "OPINION_SOURCE_INANIMATE_EVIL_HIGH")
    end

    if boss and not boss:IsNull() and boss:IsAlive() then
        quest:EntitySetAsOpinionSourceByString(boss, "OPINION_SOURCE_INANIMATE_EVIL_HIGH")
    end
    if hero and not hero:IsNull() then
        quest:EntitySetAsOpinionSourceByString(hero, "OPINION_SOURCE_INANIMATE_GOOD_HIGH")
    end

    if executioner and not executioner:IsNull() and executioner:IsAlive() then
        while not executioner:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not executioner:IsAlive() or not quest:NewScriptFrame() then break end
        end
    end
    if prisoner and not prisoner:IsNull() and prisoner:IsAlive() then
        while not prisoner:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not prisoner:IsAlive() or not quest:NewScriptFrame() then break end
        end
    end
    if boss and not boss:IsNull() and boss:IsAlive() then
        while not boss:AcquireControl(SCRIPT_AI_PRIORITY_HIGH) do
            if not boss:IsAlive() or not quest:NewScriptFrame() then break end
        end
    end

    if executioner and not executioner:IsNull() and executioner:IsAlive()
       and prisoner and not prisoner:IsNull() and prisoner:IsAlive() then
        executioner:FollowThing(prisoner, 1.0, true)
        while quest:IsDistanceBetweenThingsOver(executioner, prisoner, 5.0) do
            if not executioner:IsAlive() or not prisoner:IsAlive() or not quest:NewScriptFrame() then break end
        end
        executioner:ClearCommands()
        prisoner:FollowThing(executioner, 1.0, true)
        if execStand and not execStand:IsNull() and execStand:IsAlive() then
            executioner:MoveToPosition(execStand:GetPos(), 0.0, ENTITY_MOVE_WALK, false, true)
        end
    end

    if finalAmbush and not finalAmbush:IsNull() and finalAmbush:IsAlive() then
        local enemyDef = finalAmbush:GetDataString()
        local pos      = finalAmbush:GetPos()
        for _ = 1, 4 do
            local attacker = quest:CreateCreatureNearby(enemyDef, pos, 1.0, "FinalHTG_FreedomFighter")
            if attacker and not attacker:IsNull() and attacker:IsAlive() then
                if math.random(0, 1) == 0 and executioner and not executioner:IsNull() and executioner:IsAlive() then
                    quest:GiveThingBestEnemyTarget(attacker, executioner)
                elseif hero and not hero:IsNull() then
                    quest:GiveThingBestEnemyTarget(attacker, hero)
                end
                quest:EntitySetAsOpinionSourceByString(attacker, "OPINION_SOURCE_INANIMATE_EVIL_HIGH")
            end
        end
    end

    local finalEnemies = quest:GetAllThingsWithScriptName("FinalHTG_FreedomFighter") or {}
    if boss and not boss:IsNull() and boss:IsAlive() and executioner and not executioner:IsNull() and executioner:IsAlive() then
        quest:GiveThingBestEnemyTarget(boss, executioner)
        boss:FollowThing(executioner, 1.0, true)
    end

    while AnyAlive(finalEnemies) or (boss and not boss:IsNull() and boss:IsAlive()) do
        if S.MissionSucceeded or S.MissionFailed then break end

        if not executioner or executioner:IsNull() or not executioner:IsAlive() then
            S.ReasonForFailing = "TEXT_QST_030_FAILURE_EXECUTIONER_KILLED"
            S.MissionFailed    = true
            break
        end

        if not S.ExecutionerBeenAttackedByHero and S.ExecutionerBeenAttacked then
            executioner:ClearCommands()
            quest:EntitySetCombatAbility(executioner, 20.0)
            executioner:ReleaseControl()

            local attacker = quest:GetNearestWithScriptName(executioner, "FinalHTG_FreedomFighter")
            if attacker and not attacker:IsNull() and attacker:IsAlive() then
                quest:GiveThingBestEnemyTarget(executioner, attacker)
                while executioner:IsAlive() and attacker:IsAlive() do
                    if not quest:NewScriptFrame() then return end
                end
            end

            quest:EntitySetCombatAbility(executioner, 100.0)
            while not executioner:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not executioner:IsAlive() or not quest:NewScriptFrame() then break end
            end
            S.ExecutionerBeenAttacked = false
        end

        if execStand and not execStand:IsNull() and execStand:IsAlive()
           and quest:IsDistanceBetweenThingsUnder(executioner, execStand, 1.0)
           and prisoner and not prisoner:IsNull() and prisoner:IsAlive()
           and choppingBlock and not choppingBlock:IsNull() and choppingBlock:IsAlive() then
            prisoner:ClearCommands()
            prisoner:MoveToPosition(choppingBlock:GetPos(), 0.0, ENTITY_MOVE_WALK, false, true)
        end

        if not executioner:IsPerformingScriptTask() and execStand and not execStand:IsNull() and execStand:IsAlive() then
            executioner:MoveToPosition(execStand:GetPos(), 1.0, ENTITY_MOVE_WALK, false, true)
        end

        if not quest:NewScriptFrame() then return end
    end

    if executioner and not executioner:IsNull() and executioner:IsAlive() then executioner:ReleaseControl() end
    if prisoner and not prisoner:IsNull() and prisoner:IsAlive() then prisoner:ReleaseControl() end
    if boss and not boss:IsNull() and boss:IsAlive() then boss:ReleaseControl() end
end

function HTG_DoMission(quest)
    local S = HangingTreeGoodState
    quest:CreateThread("HTG_MonitorRegionPresence")
    quest:CreateThread("HTG_WatchForMissionEnd")
    quest:CreateThread("HTG_MonitorHeroProximity")

    while not quest:IsLevelLoaded("BowerstoneJail") do
        if not quest:NewScriptFrame() then return end
    end

    DoCutscene(quest, 0)

    S.PartySpawnPoint = quest:GetThingWithScriptName("HTG_PartySpawnPoint")
    S.HTG_State       = 1
    quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_HANGING_TREE_GOOD_OBJECTIVE_01", "ExecutionTree", "BowerstoneSlums")
    UpdateWayPoint(quest)

    while S.HTG_State ~= 7 do
        while S.HTG_State == 1 do
            while S.SwitchingRegions do
                if not quest:NewScriptFrame() then return end
            end
            if not S.PartyDefeated then
                if S.SpawnHere then
                    S.PartySpawnPoint = quest:GetThingWithScriptName("HTG_PartySpawnPoint")
                    if S.PartySpawnPoint and not S.PartySpawnPoint:IsNull() and S.PartySpawnPoint:IsAlive() then
                        S.CurrentWayPoint = tonumber(S.PartySpawnPoint:GetDataString()) or 1
                    end
                    SpawnParty(quest, S.CurrentGuards, S.PartySpawnPoint)
                    SetGuardsHealth(quest)
                    quest:CreateThread("HTG_DoConversations")
                end
                S.HTG_State = 2
            end
            if not quest:NewScriptFrame() then return end
        end

        while S.HTG_State == 2 do
            if S.ReassignLeaderNow then
                S.PartySuccessfullySetUp = false
                if S.SwitchingRegions then
                    S.HTG_State = 1
                else
                    ReassignLeader(quest)
                end
            elseif S.AtWayPoint then
                S.CurrentWayPoint = S.CurrentWayPoint + 1
                if not UpdateWayPoint(quest) then
                    if S.CurrentWayPoint <= 14 then
                        S.PartyReadyToTransition = true
                    else
                        S.HTG_State = 7
                    end
                end
                S.AtWayPoint = false
            end
            if S.SwitchingRegions then
                S.HTG_State = 1
            end
            if S.HTG_State ~= 2 then break end
            if not quest:NewScriptFrame() then return end
        end

        if S.HTG_State == 5 then
            if not quest:NewScriptFrame() then return end
            S.PartyReadyToTransition = false
            while AnyAlive(S.CurrentEnemyVector) do
                if not quest:NewScriptFrame() then return end
            end
            S.HTG_State = 2
        end

        while S.HTG_State == 3 or S.HTG_State == 4 do
            if S.HTG_State == 3 then
                local hero = quest:GetHero()
                while hero and not hero:IsNull() and S.Leader and not S.Leader:IsNull() and S.Leader:IsAlive()
                      and quest:IsDistanceBetweenThingsOver(hero, S.Leader, 8.0) do
                    if not quest:NewScriptFrame() then return end
                    hero = quest:GetHero()
                end
                local prevLevel = S.CurrentLevel
                GetGuardsHealth(quest)
                RemoveParty(quest, true)
                S.PartyReadyToTransition = true
                while not S.SwitchingRegions and S.CurrentLevel == prevLevel do
                    if not quest:NewScriptFrame() then return end
                end
                S.HTG_State = 1
            else
                S.PartyReadyToTransition = false
            end
            if S.SwitchingRegions then
                S.HTG_State = 1
            end
            if S.HTG_State ~= 3 and S.HTG_State ~= 4 then break end
            if not quest:NewScriptFrame() then return end
        end

        if not quest:NewScriptFrame() then return end
    end

    -- State 7: FinalRound at ExecutionTree
    FinalRound(quest)
    if not quest:NewScriptFrame() then return end
    if not quest:NewScriptFrame() then return end
    if not S.MissionFailed and not S.MissionSucceeded then
        DoCutscene(quest, 1)
        S.MissionSucceeded = true
    end
end

function Main(quest)
    local S = HangingTreeGoodState
    while not quest:IsLevelLoaded("BowerstoneJail") do
        if not quest:NewScriptFrame() then return end
    end

    quest:AddEntityBinding("HTG_Prisoner",          "HangingTreeGood/Entities/HTG_Prisoner")
    quest:AddEntityBinding("HTG_Guard",             "HangingTreeGood/Entities/HTG_Guard")
    quest:AddEntityBinding("HTG_AmbushPoint",       "HangingTreeGood/Entities/HTG_AmbushPoint")
    quest:AddEntityBinding("HTG_AmbushPointRear",   "HangingTreeGood/Entities/HTG_AmbushPointRear")
    quest:AddEntityBinding("HTG_AmbushPointCond",   "HangingTreeGood/Entities/HTG_AmbushPointCond")
    quest:AddEntityBinding("HTG_AmbushPointBackup", "HangingTreeGood/Entities/HTG_AmbushPointBackup")
    quest:AddEntityBinding("HTG_Executioner",       "HangingTreeGood/Entities/HTG_Executioner")
    quest:AddEntityBinding("HTG_Audience",          "HangingTreeGood/Entities/HTG_Audience")
    quest:AddEntityBinding("HTG_Boss",              "HangingTreeGood/Entities/HTG_Boss")
    quest:AddEntityBinding("HTG_FreedomFighter",    "HangingTreeGood/Entities/HTG_FreedomFighter")
    quest:FinalizeEntityBindings()

    quest:CreateThread("HTG_DoMission")

    while not S.MissionSucceeded and not S.MissionFailed and not S.PartyDefeated do
        if not quest:NewScriptFrame() then return end
    end

    local activeQuest = S.GetQuestName(quest)
    if S.MissionSucceeded then
        quest:FadeScreenOut(2.0, 0.5)
        if S.HeroKilledPrisoner then
            quest:SetQuestGoldReward(activeQuest, HTG_KILLED_PRISONER_GOLD)
            quest:SetQuestRenownReward(activeQuest, HTG_KILLED_PRISONER_RENOWN)
            quest:NewScriptFrame()
        end
        quest:GiveHeroMorality(HTG_COMPLETION_MORALITY)
        quest:SetQuestAsCompleted(activeQuest, true, true, false)
        quest:RemoveQuestCardFromGuild("Q_HangingTreeEvil")
        RemoveParty(quest, false)
        CleanUp(quest)
        quest:FadeScreenIn()
    else
        quest:FadeScreenOut(2.0, 0.5)
        quest:SetQuestAsFailed(activeQuest, true, S.ReasonForFailing, true)
        RemoveParty(quest, false)
        RemoveDregs(quest)
        quest:FadeScreenIn()
    end

    quest:SetCreatureGeneratorsEnabled("BowerstoneJail", true)
    quest:SetCreatureGeneratorsEnabled("GibbetWoods", true)
    quest:SetCreatureGeneratorsEnabled("DesertedFarm", true)
    quest:SetCreatureGeneratorsEnabled("ExecutionTree", true)
    quest:DeactivateQuestLater(activeQuest, 0)
end
