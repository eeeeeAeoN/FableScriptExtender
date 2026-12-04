-- TraderConflictEvil quest script (ported from NScript::CQ_TraderConflictEvilScript)

local MUSIC_SET_BOSS              = 0x17
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

TraderConflictEvilConstants = {
    NakedBoastCost        = 100,
    NakedBoastReward      = 400,
    NoDamageBoastCost     = 1000,
    NoDamageBoastReward   = 6000,
    NoWeaponsBoastCost    = 800,
    NoWeaponsBoastReward  = 5000,
    BanditAliveCost       = 400,
    BanditAliveReward     = 1000,
    TimeLimitCost         = 400,
    TimeLimitReward       = 1000,
    TCE_TimeLimit         = 240,
    TCE_GuardRangeHighest = 14,
    TCE_GuardRangeHigh    = 11,
    TCE_GuardRangeLow     = 5,
}

TraderConflictEvilState = TraderConflictEvilState or {
    AllCreatures          = {},
    CounterID             = 0,
    NumberSpawned         = 0,
    InitialNumberInRegion = 0,
    QuestStartScreened    = false,
    NextTimeToSpawnGuards = 24,
    MissionSucceeded      = false,
    HeroAttackedBandit    = false,
    PlayerEngaged         = false,
    ScreamOutTimer        = nil,
}

function TraderConflictEvilState.GetQuestName(quest)
    local name = quest:GetActiveQuestName()
    if not name or name == "" then
        return "Q_TraderConflictEvil"
    end
    return name
end

function TraderConflictEvilState.EnsureScreamTimer(quest)
    local S = TraderConflictEvilState
    if not S.ScreamOutTimer then
        S.ScreamOutTimer = quest:RegisterTimer()
        quest:SetTimer(S.ScreamOutTimer, 15)
    end
end

function TraderConflictEvilState.UpdateLiveEnemies(quest)
    local S = TraderConflictEvilState
    local list = quest:GetAllCreaturesExcludingHero() or {}
    local hero = quest:GetHero()
    local followers = (hero and not hero:IsNull()) and (quest:GetFollowingEntityList(hero) or {}) or {}

    local filtered = {}
    for _, c in ipairs(list) do
        if c and not c:IsNull() then
            local def  = c:GetDefName()
            local name = c:GetName()
            if def ~= "CREATURE_DEMON_DOOR_FACE_01"
               and name ~= "TC_BanditFollower"
               and name ~= "TC_BanditFighter" then
                local isFollower = false
                for _, f in ipairs(followers) do
                    if f and not f:IsNull() and f:IsEqualTo(c) then
                        isFollower = true
                        break
                    end
                end
                if not isFollower then
                    table.insert(filtered, c)
                end
            end
        end
    end
    S.AllCreatures = filtered
end

function Init(quest)
    local S = TraderConflictEvilState
    local C = TraderConflictEvilConstants

    S.AllCreatures          = {}
    S.CounterID             = 0
    S.NumberSpawned         = 0
    S.InitialNumberInRegion = 0
    S.QuestStartScreened    = false
    S.NextTimeToSpawnGuards = 24
    S.MissionSucceeded      = false
    S.HeroAttackedBandit    = false
    S.PlayerEngaged         = false
    S.EnsureScreamTimer(quest)
    quest:SetTimer(S.ScreamOutTimer, 15)

    quest:AddQuestRegion(S.GetQuestName(quest), "BarrowFields")

    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NAKED",         1,  C.NakedBoastCost,     C.NakedBoastReward,     false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NODAMAGE",      3,  C.NoDamageBoastCost,  C.NoDamageBoastReward,  false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NOWEAPONS",     6,  C.NoWeaponsBoastCost, C.NoWeaponsBoastReward, false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_TCEBANDITALIVE", 36, C.BanditAliveCost,   C.BanditAliveReward,    false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_TCETIMELIMIT",   37, C.TimeLimitCost,     C.TimeLimitReward,      false, "", 0)

    quest:SetMasterGameState("TCEKeepBanditFollowerAlive", true)
    quest:SetMasterGameState("TCEMadeTimeLimit", false)
end

function WatchTimeLimit(quest)
    local S = TraderConflictEvilState
    local C = TraderConflictEvilConstants

    local missionTimer = quest:RegisterTimer()
    quest:SetTimer(missionTimer, 5)

    while not quest:GetMasterGameState("TCETimeLimitBoastTaken") do
        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(missionTimer)
            return
        end
        if quest:GetTimer(missionTimer) == 0 then
            quest:DeregisterTimer(missionTimer)
            return
        end
    end

    quest:SetTimer(missionTimer, C.TCE_TimeLimit)
    local timerElemID = quest:AddQuestInfoTimer(missionTimer, "HUD_CLOCK_ICON", 1.0)
    quest:DisplayQuestInfo(true)

    while not S.MissionSucceeded do
        if not quest:NewScriptFrame() then
            quest:RemoveQuestInfoElement(timerElemID)
            quest:DeregisterTimer(missionTimer)
            return
        end
    end

    quest:RemoveQuestInfoElement(timerElemID)
    if quest:GetTimer(missionTimer) > 0 then
        quest:SetMasterGameState("TCEMadeTimeLimit", true)
    end
    quest:DeregisterTimer(missionTimer)
end

local function HitByEntityNonHeal(thing, entityName)
    return thing:MsgIsHitBy(entityName)
        or (thing:MsgIsHitByAnySpecialAbilityFrom(entityName)
            and not thing:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
end

function Main(quest)
    local S = TraderConflictEvilState

    quest:AddEntityBinding("TC_GuardSpawnPoint", "TraderConflictEvil/Entities/TC_GuardSpawnPoint")
    quest:AddEntityBinding("TC_BanditFollower",  "TraderConflictEvil/Entities/TC_BanditFollower")
    quest:AddEntityBinding("TC_BanditFighter",   "TraderConflictEvil/Entities/TC_BanditFighter")
    quest:AddEntityBinding("TC_Villager",        "TraderConflictEvil/Entities/TC_Villager")
    quest:AddEntityBinding("IsAGuard",           "TraderConflictEvil/Entities/IsAGuard")
    quest:FinalizeEntityBindings()

    while not quest:IsRegionLoaded("BarrowFields") do
        if not quest:NewScriptFrame() then return end
    end

    quest:DeactivateQuest("V_SickChildBarrowFields", 0)
    local village = quest:GetThingWithScriptName("VILLAGE_BARROWFIELDS")
    if village and not village:IsNull() then
        quest:RepopulateVillage(village)
    end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetAsOpinionSourceByString(hero, "OPINION_SOURCE_VILLAGER_TRADER_CONFLICT_EVIL")
    end
    quest:SetGuardsIgnoreCrimes(true)
    if village and not village:IsNull() then
        quest:EnableGuards(village, false)
    end

    local brownBeds = quest:GetAllThingsWithDefName("OBJECT_BS_SLUM_BED_BROWN_01") or {}
    for _, bed in ipairs(brownBeds) do
        if bed and not bed:IsNull() then
            quest:SetThingAsUsable(bed, false)
        end
    end

    S.UpdateLiveEnemies(quest)

    local actors = (hero and not hero:IsNull()) and { HERO = hero } or {}
    local startMkr = hero and not hero:IsNull() and quest:GetNearestWithScriptName(hero, "TC_IntroCSHeroPos") or nil
    if startMkr and not startMkr:IsNull() and startMkr:GetDataString() == "SOUTH" then
        quest:PlayCutscene("CS_TRADERCON_EVIL_INTRO_SOUTH", actors, {}, {}, true)
    else
        quest:PlayCutscene("CS_TRADERCON_EVIL_INTRO_NORTH", actors, {}, {}, true)
    end

    if not S.QuestStartScreened then
        quest:KickOffQuestStartScreen(S.GetQuestName(quest), true, false)
        S.QuestStartScreened = true
    end
    quest:FadeScreenIn()
    quest:OverrideMusic(MUSIC_SET_BOSS, 0, false)
    quest:CreateThread("WatchTimeLimit")

    for _, c in ipairs(S.AllCreatures) do
        if c and not c:IsNull() then
            quest:SetCombatNearbyBreakOffRange(c, 10.0)
            quest:EntitySetInFaction(c, "FACTION_MONSTERS")
            quest:MiniMapAddMarker(c, "HUD_ORB_RED_SMALL")
            quest:EntitySetSleepEnabled(c, false)
            if c:GetName() ~= "IsAGuard" then
                if c:GetDefName() == "CREATURE_OAKVALE_VILLAGER_MALE_SHOPKEEPER" then
                    local fake = quest:CreateCreature("CREATURE_OAKVALE_VILLAGER_MALE_FAKE_SHOPKEEPER", c:GetPos(), "TC_Villager")
                    if fake and not fake:IsNull() then
                        quest:SetCombatNearbyBreakOffRange(fake, 10.0)
                        quest:EntitySetInFaction(fake, "FACTION_MONSTERS")
                        quest:MiniMapAddMarker(fake, "HUD_ORB_RED_SMALL")
                        quest:EntitySetSleepEnabled(fake, false)
                        quest:EntitySetStategroupEnabled(fake, "SG_MINION_SLEEP", false)
                    end
                end
                quest:EntitySetStategroupEnabled(c, "SG_MINION_HAWKING_FROM_STALL", false)
                quest:EntitySetStategroupEnabled(c, "SG_SELL_TO_BUYER", false)
                quest:EntitySetStategroupEnabled(c, "SG_OPEN_AND_CLOSE_SHOP", false)
                quest:EntitySetStategroupEnabled(c, "SG_SETUP_WARES", false)
                quest:EntitySetStategroupEnabled(c, "SG_MINION_SLEEP", false)
            end
        end
    end

    S.UpdateLiveEnemies(quest)
    S.InitialNumberInRegion = #S.AllCreatures
    quest:DisplayQuestInfo(true)
    S.CounterID = quest:AddQuestInfoCounter("HUD_QUEST_ICON_GUARD", 25, 1.0)

    local remaining = #S.AllCreatures - S.NumberSpawned - S.InitialNumberInRegion + 25
    quest:UpdateQuestInfoCounter(S.CounterID, remaining, -1)

    local banditFollower = quest:GetThingWithScriptName("TC_BanditFollower")

    while remaining > 0 do
        if not quest:NewScriptFrame() then
            if S.ScreamOutTimer then quest:DeregisterTimer(S.ScreamOutTimer); S.ScreamOutTimer = nil end
            return
        end

        hero = quest:GetHero()
        for _, c in ipairs(S.AllCreatures) do
            if c and not c:IsNull() then
                local nearFollower = banditFollower and not banditFollower:IsNull() and banditFollower:IsAlive()
                    and quest:IsDistanceBetweenThingsUnder(c, banditFollower, 10.0)
                if HitByEntityNonHeal(c, "SCRIPT_NAME_HERO") or nearFollower then
                    for _, other in ipairs(S.AllCreatures) do
                        if other and not other:IsNull() and other:GetName() == "IsAGuard"
                           and quest:IsDistanceBetweenThingsUnder(c, other, 10.0)
                           and hero and not hero:IsNull() then
                            quest:GiveThingBestEnemyTarget(other, hero)
                        end
                    end
                end

                if HitByEntityNonHeal(c, "TC_BanditFighter") then
                    local bandit = quest:GetNearestWithScriptName(c, "TC_BanditFighter")
                    if bandit and not bandit:IsNull() then
                        for _, other in ipairs(S.AllCreatures) do
                            if other and not other:IsNull() and other:GetName() == "IsAGuard"
                               and quest:IsDistanceBetweenThingsUnder(c, other, 10.0) then
                                quest:GiveThingBestEnemyTarget(other, bandit)
                            end
                        end
                    end
                end
            end
        end

        S.UpdateLiveEnemies(quest)
        remaining = #S.AllCreatures - S.NumberSpawned - S.InitialNumberInRegion + 25
        quest:UpdateQuestInfoCounter(S.CounterID, remaining, -1)
    end

    quest:RemoveQuestInfoElement(S.CounterID)
    quest:StopOverrideMusic(false)
    S.MissionSucceeded = true

    hero = quest:GetHero()
    local outroActors = (hero and not hero:IsNull()) and { HERO = hero } or {}
    quest:PlayCutscene("CS_TRADERCON_EVIL_OUTRO", outroActors, {}, {}, true)

    hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntityUnsetAsOpinionSource(hero, true)
    end
    quest:SetGuardsIgnoreCrimes(false)
    for _, bed in ipairs(brownBeds) do
        if bed and not bed:IsNull() then
            quest:SetThingAsUsable(bed, true)
        end
    end

    local activeQuest = S.GetQuestName(quest)
    quest:SetQuestAsCompleted(activeQuest, true, true, false)

    if quest:IsQuestActive("V_SickChild") then
        quest:ActivateQuest("V_SickChildBarrowFields")
    end

    if S.ScreamOutTimer then quest:DeregisterTimer(S.ScreamOutTimer); S.ScreamOutTimer = nil end
    quest:DeactivateQuestLater(activeQuest, 0)
end
