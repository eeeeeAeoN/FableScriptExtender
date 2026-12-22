-- TraderConflictGood quest script (ported from NScript::CQ_TraderConflictGoodScript)

local HERO_ABILITY_HEAL_LIFE_SPELL = 14

TraderConflictGoodConstants = {
    NakedBoastCost        = 100,
    NakedBoastReward      = 400,
    NoDamageBoastCost     = 300,
    NoDamageBoastReward   = 1000,
    NoWeaponsBoastCost    = 300,
    NoWeaponsBoastReward  = 1000,
    KillNoBanditsCost     = 400,
    KillNoBanditsReward   = 1000,
    MadeTimeLimitCost     = 400,
    MadeTimeLimitReward   = 1000,
    TCG_TimeLimit         = 480,
}

TraderConflictGoodState = TraderConflictGoodState or {
    TradersFollowing         = 0,
    TradersReachedTeleporter = 0,
    BanditSecurityLinesSaid  = 0,
    IntroDone                = false,
    OutroStart               = false,
    OutroDone                = false,
    MissionSucceeded         = false,
    FirstRegionDead          = false,
    EnteredNewRegion         = false,
    CommentedOnBanditCostume = false,
    OpenedCage               = false,
    AllCreatures             = {},
    RescuedTraders           = {},
    EscapedTraders           = {},
    ActiveTraderUIDs         = {},
    KilledKeepers            = {},
}

function TraderConflictGoodState.GetQuestName(quest)
    local name = quest:GetActiveQuestName()
    if not name or name == "" then
        return "Q_TraderConflictGood"
    end
    return name
end

function TraderConflictGoodState.UpdateLiveEnemies(quest)
    local S    = TraderConflictGoodState
    local list = quest:GetAllCreaturesExcludingHero() or {}
    local hero = quest:GetHero()
    local followers = (hero and not hero:IsNull()) and (quest:GetFollowingEntityList(hero) or {}) or {}

    local filtered = {}
    for _, c in ipairs(list) do
        if c and not c:IsNull() then
            local def  = c:GetDefName()
            local name = c:GetName()
            if def ~= "CREATURE_NEW_CHICKEN_04"
               and name ~= "TraderToRescue"
               and name ~= "BodyGuard"
               and name ~= "RingFighter"
               and name ~= "FisticuffsMember"
               and name ~= "Tyler" then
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

local function AreAllDead(list)
    if not list then return true end
    for _, t in ipairs(list) do
        if t and not t:IsNull() and t:IsAlive() then
            return false
        end
    end
    return true
end

function Init(quest)
    local S = TraderConflictGoodState
    local C = TraderConflictGoodConstants

    S.TradersFollowing         = 0
    S.TradersReachedTeleporter = 0
    S.BanditSecurityLinesSaid  = 0
    S.IntroDone                = false
    S.OutroStart               = false
    S.OutroDone                = false
    S.MissionSucceeded         = false
    S.FirstRegionDead          = false
    S.EnteredNewRegion         = false
    S.CommentedOnBanditCostume = false
    S.OpenedCage               = false
    S.AllCreatures             = {}
    S.RescuedTraders           = {}
    S.EscapedTraders           = {}
    S.ActiveTraderUIDs         = {}
    S.KilledKeepers            = {}

    local qName = S.GetQuestName(quest)
    quest:AddQuestRegion(qName, "BanditCampEntrance")
    quest:AddQuestRegion(qName, "BanditCampCentre")

    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NAKED",        1,  C.NakedBoastCost,    C.NakedBoastReward,    false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NODAMAGE",     3,  C.NoDamageBoastCost, C.NoDamageBoastReward, false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NOWEAPONS",    6,  C.NoWeaponsBoastCost, C.NoWeaponsBoastReward, false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_TCGKILLNOONE", 34, C.KillNoBanditsCost, C.KillNoBanditsReward, false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_TCGTIMELIMIT", 35, C.MadeTimeLimitCost, C.MadeTimeLimitReward, false, "", 0)

    quest:SetMasterGameState("TCGKillNoBandits", true)
    quest:SetMasterGameState("TCGMadeTimeLimit", false)
end

function WatchTimeLimit(quest)
    local S = TraderConflictGoodState
    local C = TraderConflictGoodConstants

    local missionTimer = quest:RegisterTimer()
    quest:SetTimer(missionTimer, 5)

    while not quest:GetMasterGameState("TCGTimeLimitBoastTaken") do
        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(missionTimer)
            return
        end
        if quest:GetTimer(missionTimer) == 0 then
            quest:DeregisterTimer(missionTimer)
            return
        end
    end

    quest:SetTimer(missionTimer, C.TCG_TimeLimit)
    local barId = quest:AddQuestInfoTimer(missionTimer, "HUD_CLOCK_ICON", 1.0)
    quest:DisplayQuestInfo(true)

    while not S.MissionSucceeded do
        if not quest:NewScriptFrame() then
            quest:RemoveQuestInfoElement(barId)
            quest:DeregisterTimer(missionTimer)
            return
        end
    end

    quest:RemoveQuestInfoElement(barId)
    if quest:GetTimer(missionTimer) > 0 then
        quest:SetMasterGameState("TCGMadeTimeLimit", true)
    end
    quest:DeregisterTimer(missionTimer)
end

function WatchForRegionTransitions(quest)
    local S = TraderConflictGoodState
    while not S.OutroDone do
        if not quest:NewScriptFrame() then return end
        local reg = quest:MsgOnRegionLoaded()
        if reg and reg ~= "" then
            S.UpdateLiveEnemies(quest)
            for _, c in ipairs(S.AllCreatures) do
                if c and not c:IsNull() then
                    quest:SetCombatNearbyBreakOffRange(c, 10.0)
                    quest:EntitySetSleepEnabled(c, false)
                    quest:EntitySetInFaction(c, "FACTION_BANDITS")
                end
            end
            S.EnteredNewRegion = true
        end
    end
end

function WatchForHittingEnemies(quest)
    local S = TraderConflictGoodState
    while S.TradersFollowing < 1 do
        if not quest:NewScriptFrame() then return end
        local hero = quest:GetHero()
        for _, c in ipairs(S.AllCreatures) do
            if c and not c:IsNull() then
                local hit = c:MsgIsHitBy("")
                    or (c:MsgIsHitByAnySpecialAbilityFrom("")
                        and not c:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
                if hit and hero and not hero:IsNull() then
                    for _, other in ipairs(S.AllCreatures) do
                        if other and not other:IsNull() then
                            if quest:IsDistanceBetweenThingsUnder(c, other, 20.0)
                               or quest:IsThingAwareOfOtherThingInAnyWay(other, hero) then
                                quest:GiveThingBestEnemyTarget(other, hero)
                            end
                        end
                    end
                end
            end
        end
        S.UpdateLiveEnemies(quest)
    end

    while S.TradersReachedTeleporter < 3 do
        if not quest:NewScriptFrame() then return end
        S.UpdateLiveEnemies(quest)
    end
end

function WatchForKilledPeople(quest)
    local S = TraderConflictGoodState
    while S.TradersReachedTeleporter < 3 do
        if not quest:NewScriptFrame() then return end
        local hero   = quest:GetHero()
        local killed = hero and not hero:IsNull() and hero:MsgGetThingsKilled() or nil
        if killed and #killed > 0 then
            quest:SetMasterGameState("TCGKillNoBandits", false)
        end
    end
end

local function AttackPeople(quest)
    local S = TraderConflictGoodState
    S.UpdateLiveEnemies(quest)
    local current = {}
    for _, c in ipairs(S.AllCreatures) do
        table.insert(current, c)
    end

    local cryDelay = quest:RegisterTimer()
    quest:SetTimer(cryDelay, 0)

    while not S.EnteredNewRegion and #current > 0 and S.TradersReachedTeleporter < S.TradersFollowing do
        if not quest:NewScriptFrame() then quest:DeregisterTimer(cryDelay); return end
        local hero = quest:GetHero()

        for i = 1, #current do
            local c = current[i]
            if c and not c:IsNull() then
                local trader = quest:GetNearestWithScriptName(c, "TraderToRescue")
                if not trader or trader:IsNull() or not quest:IsEntityFollowingHero(trader) then
                    trader = nil
                end

                local heroClose  = hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(c, hero, 15.0)
                local traderClose = trader and quest:IsDistanceBetweenThingsUnder(c, trader, 15.0)
                local awareHero  = hero and not hero:IsNull() and quest:IsThingAwareOfOtherThingInAnyWay(c, hero)
                local awareTrader = trader and quest:IsThingAwareOfOtherThingInAnyWay(c, trader)
                    and (c:GetName() ~= "TC_BanditGuard")

                if heroClose or traderClose or awareHero or awareTrader then
                    if not traderClose and (not (trader and quest:IsThingAwareOfOtherThingInAnyWay(c, trader)) or not (trader and trader:IsAlive())) then
                        if hero and not hero:IsNull() then
                            quest:GiveThingBestEnemyTarget(c, hero)
                            if quest:GetTimer(cryDelay) == 0 then
                                local cid = quest:AddNewConversation(c, false, false)
                                quest:AddPersonToConversation(cid, hero)
                                quest:AddLineToConversation(cid, "TEXT_QST_B11_BANDIT_ATTACK_HERO", c, hero, false)
                                quest:SetTimer(cryDelay, 4)
                            end
                        end
                    else
                        quest:GiveThingBestEnemyTarget(c, trader)
                        if quest:GetTimer(cryDelay) == 0 and hero and not hero:IsNull() then
                            local cid = quest:AddNewConversation(c, false, false)
                            quest:AddPersonToConversation(cid, hero)
                            quest:AddLineToConversation(cid, "TEXT_QST_B11_BANDIT_ATTACK_TRADER", c, hero, false)
                            quest:SetTimer(cryDelay, 4)
                        end
                    end

                    quest:MiniMapAddMarker(c, "HUD_ORB_RED_SMALL")
                    table.remove(current, i)
                    break
                end
            end
        end

        for _ = 1, 5 do
            if not quest:NewScriptFrame() then quest:DeregisterTimer(cryDelay); return end
        end
    end

    if S.EnteredNewRegion then
        S.EnteredNewRegion = false
    end
    quest:DeregisterTimer(cryDelay)
end

function WatchForTradersFreed(quest)
    local S = TraderConflictGoodState
    while S.TradersFollowing <= 0 do
        if not quest:NewScriptFrame() then return end
    end

    local activeQuest = S.GetQuestName(quest)
    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_TRADER_CONFLICT_GOOD_OBJECTIVE_02", "BanditCampEntrance", "BanditCampEntrance")
    quest:ActivateQuest("Q_TraderConflictGood_Extras")

    local setObjFlag = false

    while S.TradersReachedTeleporter < 3 do
        if not quest:NewScriptFrame() then return end

        if S.TradersReachedTeleporter >= S.TradersFollowing then
            if not setObjFlag then
                local tradersInArea = quest:GetAllThingsWithScriptName("TraderToRescue") or {}
                local n = #tradersInArea

                if quest:IsRegionLoaded("BanditCampEntrance") then
                    if n == 1 then
                        if S.TradersReachedTeleporter >= 2 then
                            quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_TRADER_CONFLICT_GOOD_OBJECTIVE_03B_SINGLE", "BanditCampCentre", "BanditCampEntrance")
                        else
                            quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_TRADER_CONFLICT_GOOD_OBJECTIVE_03B_PLURAL", "BanditCampCentre", "BanditCampEntrance")
                        end
                    elseif n == 2 then
                        if S.TradersReachedTeleporter >= 2 then
                            quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_TRADER_CONFLICT_GOOD_OBJECTIVE_03B_SINGLE", "BanditCampCentre", "BanditCampEntrance")
                        else
                            quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_TRADER_CONFLICT_GOOD_OBJECTIVE_03A_SINGLE", "BanditCampEntrance", "BanditCampEntrance")
                        end
                    elseif n == 3 then
                        if S.TradersReachedTeleporter >= 2 then
                            quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_TRADER_CONFLICT_GOOD_OBJECTIVE_03A_SINGLE", "BanditCampEntrance", "BanditCampEntrance")
                        else
                            quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_TRADER_CONFLICT_GOOD_OBJECTIVE_03A_PLURAL", "BanditCampEntrance", "BanditCampEntrance")
                        end
                    end
                elseif quest:IsRegionLoaded("BanditCampCentre") then
                    if n == 1 then
                        quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_TRADER_CONFLICT_GOOD_OBJECTIVE_03B_SINGLE", "BanditCampCentre", "BanditCampEntrance")
                    elseif n == 0 then
                        if S.TradersReachedTeleporter >= 2 then
                            quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_TRADER_CONFLICT_GOOD_OBJECTIVE_03A_PLURAL", "BanditCampEntrance", "BanditCampEntrance")
                        else
                            quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_TRADER_CONFLICT_GOOD_OBJECTIVE_03A_SINGLE", "BanditCampEntrance", "BanditCampEntrance")
                        end
                    else
                        quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_TRADER_CONFLICT_GOOD_OBJECTIVE_03B_PLURAL", "BanditCampCentre", "BanditCampEntrance")
                    end
                end
                setObjFlag = true
            end
        else
            quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_TRADER_CONFLICT_GOOD_OBJECTIVE_02", "BanditCampEntrance", "BanditCampEntrance")
            setObjFlag = false
            AttackPeople(quest)
            if AreAllDead(S.AllCreatures) then
                while not S.EnteredNewRegion do
                    if not quest:NewScriptFrame() then return end
                end
                S.EnteredNewRegion = false
            end
        end
    end
end

function Main(quest)
    local S = TraderConflictGoodState

    quest:AddEntityBinding("TraderToRescue",        "TraderConflictGood/Entities/TraderToRescue")
    quest:AddEntityBinding("TC_BanditGuard",        "TraderConflictGood/Entities/TC_BanditGuard")
    quest:AddEntityBinding("TC_BanditHostageKeeper", "TraderConflictGood/Entities/TC_BanditHostageKeeper")
    quest:AddEntityBinding("BCMTrader",             "TraderConflictGood/Entities/BCMTrader")
    quest:AddEntityBinding("BCGameMaster",          "TraderConflictGood/Entities/BCGameMaster")
    quest:AddEntityBinding("BanditExtra",           "TraderConflictGood/Entities/BanditExtra")
    quest:AddEntityBinding("CampHostageDoor",       "TraderConflictGood/Entities/CampHostageDoor")
    quest:FinalizeEntityBindings()

    while not quest:IsRegionLoaded("BanditCampEntrance") do
        if not quest:NewScriptFrame() then return end
    end

    local g1 = quest:GetThingWithScriptName("Gate1")
    local g2 = quest:GetThingWithScriptName("Gate2Outer")
    if g1 and not g1:IsNull() then quest:OpenDoor(g1) end
    if g2 and not g2:IsNull() then quest:OpenDoor(g2) end

    local introHero = quest:GetHero()
    local introActors = (introHero and not introHero:IsNull()) and { HERO = introHero } or {}
    quest:PlayCutscene("CS_TRADERCON_GOOD_INTRO", introActors, {}, {}, true)
    S.IntroDone = true

    local activeQuest = S.GetQuestName(quest)
    quest:KickOffQuestStartScreen(activeQuest, true, false)
    quest:FadeScreenIn()
    quest:CreateThread("WatchTimeLimit")
    S.UpdateLiveEnemies(quest)
    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_TRADER_CONFLICT_GOOD_OBJECTIVE_01", "BanditCampCentre", "BanditCampMain")

    for _, c in ipairs(S.AllCreatures) do
        if c and not c:IsNull() then
            quest:SetCombatNearbyBreakOffRange(c, 10.0)
            quest:EntitySetSleepEnabled(c, false)
            quest:EntitySetInFaction(c, "FACTION_BANDITS")
        end
    end

    quest:CreateThread("WatchForRegionTransitions")
    quest:CreateThread("WatchForHittingEnemies")
    quest:CreateThread("WatchForTradersFreed")
    quest:CreateThread("WatchForKilledPeople")

    while not quest:IsRegionLoaded("BanditCampCentre") do
        if not S.FirstRegionDead and #S.AllCreatures == 0 then
            S.FirstRegionDead = true
        end
        if not quest:NewScriptFrame() then return end
    end

    local g2Inner = quest:GetThingWithScriptName("Gate2Inner")
    if g2Inner and not g2Inner:IsNull() then quest:OpenDoor(g2Inner) end

    while not S.OutroStart do
        if not quest:NewScriptFrame() then return end
    end

    if not quest:NewScriptFrame() then return end
    if not quest:NewScriptFrame() then return end

    local outroHero = quest:GetHero()
    local outroActors = (outroHero and not outroHero:IsNull()) and { HERO = outroHero } or {}
    quest:PlayCutscene("CS_TRADERCON_GOOD_OUTRO", outroActors, {}, {}, true)
    quest:FadeScreenIn()
    S.OutroDone = true

    quest:SetQuestAsCompleted(activeQuest, true, true, false)

    while quest:IsRegionLoaded("BanditCampEntrance") do
        if not quest:NewScriptFrame() then return end
    end

    quest:DeactivateQuest("Q_TraderConflictGood_Extras", 0)
    quest:DeactivateQuestLater(activeQuest, 0)
end
