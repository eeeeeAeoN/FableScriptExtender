-- V_BanditToll quest script ported from C++ (NScript::CV_BanditTollScript)

local TOLL_BANDIT_FEE = 400
local BANDIT_TOLL_SNEAK_DISTANCE = 5.0
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

function Init(quest)
    quest:SetStateBool("BanditsAngered", false)
    quest:SetStateBool("TollPaid", false)
    quest:SetStateBool("IsFactionSet", false)
    quest:SetStateBool("LeaderDead", false)
    quest:SetStateBool("LeaderSpawned", false)
    quest:SetStateBool("TraderDead", false)
    quest:SetStateBool("SafeTraderAppeared", false)
    quest:SetStateBool("AssassinateReluctantTrader", false)
    quest:SetStateBool("BanditsFlee", false)
    quest:SetStateBool("BanditsReachedMarker", false)
    quest:SetStateInt("BanditTollFee", TOLL_BANDIT_FEE)
    quest:SetStateBool("GivenQuestCard", false)
    quest:SetStateInt("TollBandit_TollState", 1)
    quest:SetStateBool("StartCheckTollPaid", false)
end

function OnPersist(quest, context)
    quest:SetStateBool("TraderDead", quest:PersistTransferBool(context, "TraderDead", quest:GetStateBool("TraderDead") or false))
    quest:SetStateBool("SafeTraderAppeared", quest:PersistTransferBool(context, "SafeTraderAppeared", quest:GetStateBool("SafeTraderAppeared") or false))
    quest:SetStateBool("TollPaid", quest:PersistTransferBool(context, "TollPaid", quest:GetStateBool("TollPaid") or false))
    quest:SetStateBool("GivenQuestCard", quest:PersistTransferBool(context, "GivenQuestCard", quest:GetStateBool("GivenQuestCard") or false))
    quest:SetStateInt("TollBandit_TollState", quest:PersistTransferInt(context, "TollBandit_TollState", quest:GetStateInt("TollBandit_TollState") or 1))
    quest:SetStateBool("LeaderDead", quest:PersistTransferBool(context, "LeaderDead", quest:GetStateBool("LeaderDead") or false))
end

local function CollectAllBandits(quest)
    local all = {}
    for _, name in ipairs({ "TauntingBandit", "TollBandit", "BanditLeader", "BlockingBandit" }) do
        for _, b in ipairs(quest:GetAllThingsWithScriptName(name)) do
            table.insert(all, b)
        end
    end
    return all
end

function CheckForLeaderDead(quest)
    while not quest:GetStateBool("LeaderDead") do
        if quest:GetStateBool("LeaderSpawned") and quest:IsRegionLoaded("GreatwoodBanditToll") then
            local leader = quest:GetThingWithScriptName("BanditLeader")
            if not leader or leader:IsNull() or leader:IsDead() or not leader:IsAlive() then
                quest:SetStateBool("LeaderDead", true)
                break
            end
        end
        if not quest:NewScriptFrame() then return end
    end

    local activeQuest = quest:GetActiveQuestName()
    quest:SetQuestAsCompleted(activeQuest, false, false, false)

    local hero = quest:GetHero()
    local nearestBandit = quest:GetNearestWithScriptName(hero, "TauntingBandit")
    if nearestBandit and not nearestBandit:IsNull() and nearestBandit:IsAlive() then
        local convoId = quest:AddNewConversation(nearestBandit, false, false)
        quest:AddPersonToConversation(convoId, hero)
        quest:AddLineToConversation(convoId, "TEXT_QST_011_BANDIT_ON_KILL_LEADER_10", nearestBandit, hero, false)
    end

    quest:SetStateBool("BanditsFlee", true)
    quest:SetStateBool("IsFactionSet", false)

    for _, bandit in ipairs(CollectAllBandits(quest)) do
        if bandit and not bandit:IsNull() and bandit:IsAlive() then
            quest:EntitySetInFaction(bandit, "FACTION_NEUTRAL")
            quest:ClearThingBestEnemyTarget(bandit)
        end
    end

    while true do
        local b = quest:GetNearestWithScriptName(hero, "TauntingBandit")
        if not b or b:IsNull() or not b:IsAlive() then break end
        if not quest:NewScriptFrame() then return end
    end

    while true do
        local b = quest:GetNearestWithScriptName(hero, "TollBandit")
        if not b or b:IsNull() or not b:IsAlive() then break end
        if not quest:NewScriptFrame() then return end
    end

    while true do
        local b = quest:GetNearestWithScriptName(hero, "BlockingBandit")
        if not b or b:IsNull() or not b:IsAlive() then break end
        if not quest:NewScriptFrame() then return end
    end

    local signFar = quest:GetThingWithScriptName("BT_Sign_Far")
    if signFar and not signFar:IsNull() then
        quest:SetReadableObjectTextTag(signFar, "TEXT_QST_011_SIGN_FAR_GONE")
    end
    local signClose = quest:GetThingWithScriptName("BT_Sign_Close")
    if signClose and not signClose:IsNull() then
        quest:SetReadableObjectTextTag(signClose, "TEXT_QST_011_SIGN_CLOSE_GONE")
    end
    local signCloser = quest:GetThingWithScriptName("BT_Sign_Closer")
    if signCloser and not signCloser:IsNull() then
        quest:SetReadableObjectTextTag(signCloser, "TEXT_QST_011_SIGN_CLOSER_GONE")
    end

    quest:DeactivateQuestLater(quest:GetActiveQuestName(), 0)
end

function ResetToll(quest)
    while quest:NewScriptFrame() do
        if not quest:IsRegionLoaded("GreatwoodBanditToll") then
            while not quest:IsRegionLoaded("GreatwoodBanditToll") do
                if (quest:GetStateBool("TollPaid") or quest:GetStateBool("BanditsAngered"))
                   and (quest:IsRegionLoaded("Greatwood") or quest:IsRegionLoaded("GreatwoodLake")) then
                    quest:SetStateBool("BanditsAngered", false)
                    quest:SetStateBool("TollPaid", false)
                end
                if not quest:NewScriptFrame() then return end
            end
        else
            while quest:IsRegionLoaded("GreatwoodBanditToll") do
                if not quest:NewScriptFrame() then return end
            end
        end
    end
end

local function IsBanditHitByHero(bandit)
    if bandit:MsgIsHitByHero() then
        return true
    end
    if bandit:MsgIsHitByAnyAggressiveSpecialAbilityFrom("SCRIPT_NAME_HERO")
       and not bandit:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO") then
        return true
    end
    return false
end

function CheckForBanditTollPaid(quest)
    while quest:NewScriptFrame() do
        while not quest:GetStateBool("StartCheckTollPaid") do
            if not quest:NewScriptFrame() then return end
        end
        quest:SetStateBool("StartCheckTollPaid", false)

        local allBandits = CollectAllBandits(quest)
        local hero = quest:GetHero()
        local gateBandit = quest:GetNearestWithScriptName(hero, "TollBandit")
        local sneakMarker = quest:GetNearestWithScriptName(hero, "M_HeroSneakingPast")
        local goldChest = quest:GetThingWithScriptName("BT_GoldChest")
        local weaponChest = quest:GetThingWithScriptName("BT_WeaponChest")
        local augChest = quest:GetThingWithScriptName("BT_AugChest")

        if not quest:NewScriptFrame() then return end

        while hero:IsAlive() and gateBandit and not gateBandit:IsNull() and gateBandit:IsAlive() do
            if not quest:GetStateBool("BanditsAngered") then
                local chestUsed = (goldChest and not goldChest:IsNull() and goldChest:MsgIsUsedByHero())
                               or (weaponChest and not weaponChest:IsNull() and weaponChest:MsgIsUsedByHero())
                               or (augChest and not augChest:IsNull() and augChest:MsgIsUsedByHero())

                if chestUsed then
                    local nearestBandit = quest:GetNearestWithScriptName(hero, "TauntingBandit")
                    if nearestBandit and not nearestBandit:IsNull()
                       and quest:IsDistanceBetweenThingsUnder(nearestBandit, hero, 10.0) then
                        quest:Pause(2.0)
                        quest:SetStateBool("BanditsAngered", true)
                        local convoId = quest:AddNewConversation(nearestBandit, false, false)
                        quest:AddPersonToConversation(convoId, hero)
                        quest:AddLineToConversation(convoId, "TEXT_QST_011_BANDIT_STEALING_10", nearestBandit, hero, false)
                    end
                end

                if IsBanditHitByHero(gateBandit) then
                    quest:SetStateBool("BanditsAngered", true)
                    local convoId = quest:AddNewConversation(gateBandit, false, false)
                    quest:AddPersonToConversation(convoId, hero)
                    quest:AddLineToConversation(convoId, "TEXT_QST_011_TOLLBANDIT_ANGERED_10", gateBandit, hero, false)
                end

                for _, bandit in ipairs(allBandits) do
                    if bandit and not bandit:IsNull() and bandit:IsAlive() and IsBanditHitByHero(bandit) then
                        quest:SetStateBool("BanditsAngered", true)
                        local convoId = quest:AddNewConversation(bandit, false, false)
                        quest:AddPersonToConversation(convoId, hero)
                        quest:AddLineToConversation(convoId, "TEXT_QST_011_BANDIT_ANGERED_10", bandit, hero, false)
                    end
                end

                if not quest:GetStateBool("TollPaid") and sneakMarker and not sneakMarker:IsNull()
                   and quest:IsDistanceBetweenThingsUnder(sneakMarker, hero, BANDIT_TOLL_SNEAK_DISTANCE) then
                    quest:SetStateBool("BanditsAngered", true)
                    local convoId = quest:AddNewConversation(gateBandit, false, false)
                    quest:AddPersonToConversation(convoId, hero)
                    quest:AddLineToConversation(convoId, "TEXT_QST_011_TOLLBANDIT_SNEAKPAST_10", gateBandit, hero, false)
                end
            else
                if not quest:GetStateBool("IsFactionSet") then
                    local flee = quest:GetStateBool("BanditsFlee")
                    local faction = flee and "FACTION_NEUTRAL" or "FACTION_BANDITS"
                    for _, bandit in ipairs(allBandits) do
                        if bandit and not bandit:IsNull() and bandit:IsAlive() then
                            quest:EntitySetInFaction(bandit, faction)
                        end
                    end
                    quest:SetStateBool("IsFactionSet", true)
                end
            end

            if not quest:NewScriptFrame() then return end
        end
    end
end

function Main(quest)
    while not quest:IsRegionLoaded("GreatwoodBanditToll") do
        if not quest:NewScriptFrame() then return end
    end

    quest:AddEntityBinding("M_TollBandit",     "BanditToll/Entities/M_TollBandit")
    quest:AddEntityBinding("TollBandit",       "BanditToll/Entities/TollBandit")
    quest:AddEntityBinding("M_TauntingBandit", "BanditToll/Entities/M_TauntingBandit")
    quest:AddEntityBinding("TauntingBandit",   "BanditToll/Entities/TauntingBandit")
    quest:AddEntityBinding("BlockingBandit",   "BanditToll/Entities/BlockingBandit")
    quest:AddEntityBinding("ReluctantTrader",  "BanditToll/Entities/ReluctantTrader")
    quest:AddEntityBinding("SafeTrader",       "BanditToll/Entities/SafeTrader")
    quest:AddEntityBinding("M_BanditLeader",   "BanditToll/Entities/M_BanditLeader")
    quest:AddEntityBinding("BanditLeader",     "BanditToll/Entities/BanditLeader")
    quest:AddEntityBinding("GuildSealWarning", "BanditToll/Entities/GuildSealWarning")
    quest:FinalizeEntityBindings()

    local reluctantSpawn = quest:GetThingWithScriptName("M_ReluctantTraderSpawnPoint")
    if not quest:GetStateBool("TraderDead") and reluctantSpawn and not reluctantSpawn:IsNull() then
        quest:CreateCreature("CREATURE_TRADER_01", reluctantSpawn:GetPos(), "ReluctantTrader")
    end

    local safeSpawn = quest:GetThingWithScriptName("M_SafeTraderSpawnPoint")
    if not quest:GetStateBool("SafeTraderAppeared") and safeSpawn and not safeSpawn:IsNull() then
        quest:CreateCreature("CREATURE_TRADER_01", safeSpawn:GetPos(), "SafeTrader")
    end

    quest:CreateThread("CheckForLeaderDead")
    quest:CreateThread("ResetToll")
    quest:CreateThread("CheckForBanditTollPaid")

    while quest:NewScriptFrame() do
    end
end
