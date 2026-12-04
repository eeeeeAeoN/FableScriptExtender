-- TraderEscort.lua
-- Main quest script for Q_TraderEscort
-- Port of NScript::CQ_TraderEscortScript

Quest = nil

local QUEST_NAME = "Q_TraderEscort"

-- Constants from main.def / CScriptDef
local TRADER_ESCORT_NAKED_BOAST_COST       = 200
local TRADER_ESCORT_NAKED_BOAST_REWARD     = 400
local TRADER_ESCORT_NO_DAMAGE_BOAST_COST   = 200
local TRADER_ESCORT_NO_DAMAGE_BOAST_REWARD = 1000
local TE_ALL_TRADERS_ALIVE_BOAST_COST      = 100
local TE_ALL_TRADERS_ALIVE_BOAST_REWARD    = 400
local TE_TRADER_COMMENT_DELAY              = 5
local TE_TRADER_TO_BALVERINE_DELAY         = 140
local TE_TRADER_LOW_INFECTION_TIME         = 80
local TE_TRADER_MEDIUM_INFECTION_TIME      = 40
local TE_TRADER_HIGH_INFECTION_TIME        = 20
local TE_TRADER_GOLD_REWARD                = 100

local QUEST_REGIONS = {
    "Darkwood1",
    "Darkwood2",
    "DemonDoor_DarkwoodSporeSwamp",
    "Darkwood3",
    "Darkwood4",
    "DarkwoodChapel",
    "Darkwood5",
    "Darkwood6",
    "BarrowFields",
    "DemonDoor_Barrowfields",
}

local GENERATOR_REGIONS = {
    "Darkwood1",
    "Darkwood2",
    "Darkwood3",
    "Darkwood5",
    "Darkwood6",
}

local function SetCreatureGeneratorsInDarkwood(quest, enabled)
    for _, region in ipairs(GENERATOR_REGIONS) do
        quest:SetCreatureGeneratorsEnabled(region, enabled)
    end
end

local function MakeTraderCommentSingle(quest, commentToMake, speaker)
    if not speaker or speaker:IsNull() or not speaker:IsAlive() then
        speaker = quest:GetNearestWithScriptName(quest:GetHero(), "DarkwoodTrader")
    end
    if not speaker or speaker:IsNull() or not speaker:IsAlive() then
        return false
    end

    local timerID = quest:GetStateInt("CommentTimerID") or -1
    if timerID < 0 or (quest:GetTimer(timerID) or 0) > 0 then
        return false
    end

    local hero = quest:GetHero()
    local convID = quest:AddNewConversation(speaker, false, false)
    quest:AddPersonToConversation(convID, hero)
    local lineKey = "TEXT_QST_067_" .. speaker:GetDataString() .. "_" .. commentToMake
    quest:AddLineToConversation(convID, lineKey, speaker, hero, false)
    quest:SetTimer(timerID, TE_TRADER_COMMENT_DELAY)
    return true
end

function Init(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Init()")

    for _, region in ipairs(QUEST_REGIONS) do
        Quest:AddQuestRegion(QUEST_NAME, region)
    end

    SetCreatureGeneratorsInDarkwood(Quest, false)

    local commentTimerID = Quest:RegisterTimer()
    Quest:SetTimer(commentTimerID, 0)
    Quest:SetStateInt("CommentTimerID", commentTimerID)

    Quest:SetStateInt("TraderPickpocketedCount", 0)
    Quest:SetStateInt("BalverinesToSurpriseHeroNeeded", 0)
    Quest:SetStateInt("TradersStillAliveCounter", 0)
    Quest:SetStateInt("TimesBantered", 0)

    Quest:SetStateBool("InfectedTraderCanGetUp", false)
    Quest:SetStateBool("IntroFinished", false)
    Quest:SetStateBool("SavedInMiddle", false)
    Quest:SetStateBool("SavedNearEnd", false)
    Quest:SetStateBool("EndStarted", false)
    Quest:SetStateBool("QuestStartScreened", false)
    Quest:SetStateBool("FollowInfoGiven", false)
    Quest:SetStateBool("GoneWrongWay", false)
    Quest:SetStateBool("ShownBalverine", false)
    Quest:SetStateBool("ShownEarthTroll", false)
    Quest:SetStateBool("TradersShouldBeScared", false)
    Quest:SetStateBool("MissionSucceeded", false)
    Quest:SetStateBool("MissionFailed", false)

    Quest:SetStateString("TraderToTalk", "")

    Quest:SetStateBool("Picked_INFECTED", false)
    Quest:SetStateBool("Picked_SCARED", false)
    Quest:SetStateBool("Picked_FRIENDLY", false)

    Quest:SetMasterGameState("DarkwoodAllTradersAlive", true)
    Quest:SetMasterGameState("DarkwoodPickpocketedAllTraders", 1)

    Quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NAKED", 1, TRADER_ESCORT_NAKED_BOAST_COST, TRADER_ESCORT_NAKED_BOAST_REWARD, false, "", 0)
    Quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NODAMAGE", 3, TRADER_ESCORT_NO_DAMAGE_BOAST_COST, TRADER_ESCORT_NO_DAMAGE_BOAST_REWARD, false, "", 0)
    Quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_ALLTRADERSALIVE", 9, TE_ALL_TRADERS_ALIVE_BOAST_COST, TE_ALL_TRADERS_ALIVE_BOAST_REWARD, false, "", 0)
end

function OnPersist(questObject, context)
    Quest = questObject

    local keys = {
        "IntroFinished",
        "SavedInMiddle",
        "SavedNearEnd",
        "EndStarted",
        "QuestStartScreened",
        "ShownBalverine",
        "ShownEarthTroll",
    }

    for _, k in ipairs(keys) do
        local val = Quest:GetStateBool(k) or false
        val = Quest:PersistTransferBool(context, k, val)
        Quest:SetStateBool(k, val)
    end
end

function Main(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Main() starting.")

    -- Bind all entity scripts (paths without .lua)
    Quest:AddEntityBinding("DarkwoodTrader",          "TraderEscort/Entities/DarkwoodTrader")
    Quest:AddEntityBinding("FleshEatingBalverine",    "TraderEscort/Entities/FleshEatingBalverine")
    Quest:AddEntityBinding("InfectedBalverine",       "TraderEscort/Entities/InfectedBalverine")
    Quest:AddEntityBinding("TraderComment",           "TraderEscort/Entities/TraderComment")
    Quest:AddEntityBinding("DarkwoodAssassinSpawn",   "TraderEscort/Entities/DarkwoodAssassinSpawn")
    Quest:AddEntityBinding("DarkwoodBalverineTrader", "TraderEscort/Entities/DarkwoodBalverineTrader")
    Quest:AddEntityBinding("RockTrollTrigger",        "TraderEscort/Entities/RockTrollTrigger")
    Quest:AddEntityBinding("DarkwoodRockTroll",       "TraderEscort/Entities/DarkwoodRockTroll")
    Quest:AddEntityBinding("MagicBarrier",            "TraderEscort/Entities/MagicBarrier")
    Quest:AddEntityBinding("TE_BanditLeader",         "TraderEscort/Entities/TE_BanditLeader")
    Quest:AddEntityBinding("BanditCronies",           "TraderEscort/Entities/BanditCronies")
    Quest:AddEntityBinding("DW5_Balv",                "TraderEscort/Entities/DW5_Balv")
    Quest:AddEntityBinding("DW5_Bandit",              "TraderEscort/Entities/DW5_Balv")
    Quest:AddEntityBinding("EndTrader",               "TraderEscort/Entities/EndTrader")
    Quest:FinalizeEntityBindings()

    Quest:SetQuestCardObjective(Quest:GetActiveQuestName(), "TEXT_QUEST_DARKWOOD_TRADER_ESCORT_OBJECTIVE_01", "Darkwood1", "Greatwood")

    Quest:CreateThread("WatchForSurprisingBalverines")
    Quest:CreateThread("WatchForMissionRules")
    Quest:CreateThread("WatchForPickpocketing")

    while not Quest:GetStateBool("QuestStartScreened") do
        if not Quest:NewScriptFrame() then return end

        if Quest:HeroHasExpression("EXPRESSION_PICKPOCKET") then
            Quest:AddBoast(
                "TEXT_QST_BOAST_DESCRIPTION_PICKPOCKETTRADERS",
                10,
                TE_ALL_TRADERS_ALIVE_BOAST_COST,
                TE_ALL_TRADERS_ALIVE_BOAST_REWARD,
                true,
                Quest:GetActiveQuestName(),
                0
            )
            return
        end
    end
end

function WatchForPickpocketing(quest)
    local pickedUIDs = {}

    while true do
        local picked = quest:MsgOnHeroPickedPocket()
        if picked and not picked:IsNull() then
            local name = picked:GetName()
            local ds = picked:GetDataString()
            if name == "DarkwoodTrader" or ds == "INFECTED" or ds == "SCARED" or ds == "FRIENDLY" then
                local uid = picked:GetUniqueID()
                if uid ~= "" and not pickedUIDs[uid] then
                    pickedUIDs[uid] = true
                    if ds ~= "" then
                        quest:SetStateBool("Picked_" .. ds, true)
                    end
                    local count = (quest:GetStateInt("TraderPickpocketedCount") or 0) + 1
                    quest:SetStateInt("TraderPickpocketedCount", count)
                    if count > 2 then
                        quest:SetMasterGameState("DarkwoodPickpocketedAllTraders", 2)
                        return
                    end
                end
            end
        end

        if not quest:NewScriptFrame() then return end
    end
end

function WatchForSurprisingBalverines(quest)
    while true do
        if (quest:GetStateInt("BalverinesToSurpriseHeroNeeded") or 0) > 0 then
            if not quest:Pause(2.0) then return end

            local markers = quest:GetAllThingsWithScriptName("M_BalverineSurprise")
            for _, marker in ipairs(markers) do
                if (quest:GetStateInt("BalverinesToSurpriseHeroNeeded") or 0) <= 0 then
                    break
                end

                if marker and not marker:IsNull() and not quest:IsCameraPosOnScreen(marker:GetPos()) then
                    local balv = quest:CreateCreature("CREATURE_BALVERINE_EASY", marker:GetPos(), "SurpriseBalverine")
                    if balv and not balv:IsNull() then
                        quest:EntitySetCutsceneBehaviour(balv, 1) -- CUTSCENE_BEHAVIOUR_PAUSED
                        local hero = quest:GetHero()
                        if hero then
                            quest:EntitySetFacingAngleTowardsThing(balv, hero)
                        end

                        local timerID = quest:GetStateInt("CommentTimerID") or -1
                        if timerID >= 0 then
                            quest:SetTimer(timerID, 0)
                        end

                        local nearestTrader = quest:GetNearestWithScriptName(balv, "DarkwoodTrader")
                        MakeTraderCommentSingle(quest, "BALVERINE_SURPRISE", nearestTrader)

                        if math.random(0, 4) == 0 then
                            local targetTrader = quest:GetNearestWithScriptName(balv, "DarkwoodTrader")
                            if targetTrader and not targetTrader:IsNull() then
                                quest:GiveThingBestEnemyTarget(balv, targetTrader)
                            else
                                quest:GiveThingBestEnemyTarget(balv, hero)
                            end
                        else
                            quest:GiveThingBestEnemyTarget(balv, hero)
                        end

                        while balv:IsAlive() do
                            if not quest:NewScriptFrame() then return end
                        end

                        local needed = quest:GetStateInt("BalverinesToSurpriseHeroNeeded") or 0
                        quest:SetStateInt("BalverinesToSurpriseHeroNeeded", needed - 1)
                    end
                    break
                end
            end
        end

        if not quest:NewScriptFrame() then return end
    end
end

function WatchForMissionRules(quest)
    if not quest:GetStateBool("IntroFinished") then
        quest:SetStateBool("SavedInMiddle", false)

        while not quest:IsRegionLoaded("Darkwood1") do
            if not quest:NewScriptFrame() then return end
        end

        local introMarker = quest:GetThingWithScriptName("MK_DTE_INTRO_TRADER1")
        local trader1 = quest:GetNearestWithScriptName(introMarker, "DarkwoodTrader")
        local trader2 = trader1 and quest:GetNearestWithScriptName(trader1, "DarkwoodTrader") or nil
        if not trader2 or (trader1 and trader2:IsEqualTo(trader1)) then
            local allTraders = quest:GetAllThingsWithScriptName("DarkwoodTrader")
            for _, t in ipairs(allTraders) do
                if t and not t:IsNull() and (not trader1 or not t:IsEqualTo(trader1)) then
                    trader2 = t
                    break
                end
            end
        end

        local hero = quest:GetHero()
        local actors = {
            HERO    = hero,
            TRADER1 = trader1,
            TRADER2 = trader2,
        }
        if quest:StartCutscene(actors, {}, true) then
            quest:RunCutscene("CS_DARKWOOD_TRADER_INTRO", true, false)
            quest:FixMovieSequenceCamera(false)
            quest:EndCutscene()
        end
    end

    quest:SetQuestCardObjective(quest:GetActiveQuestName(), "TEXT_QUEST_DARKWOOD_TRADER_ESCORT_OBJECTIVE_02", "Darkwood4", "Greatwood")

    if not quest:GetStateBool("QuestStartScreened") then
        quest:SetStateBool("IntroFinished", true)
        quest:KickOffQuestStartScreen(quest:GetActiveQuestName(), true, false)
        quest:SetStateBool("QuestStartScreened", true)
    end

    if not quest:GetStateBool("FollowInfoGiven") then
        if quest:IsXbox() then
            quest:DisplayGameInfo("TEXT_QST_067_INFO_USING_FOLLOW_WAIT")
        else
            quest:DisplayGameInfo("TEXT_QST_067_INFO_USING_FOLLOW_WAIT_PC")
        end
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame() then return end
        end
        quest:SetStateBool("FollowInfoGiven", true)
    end

    while (quest:GetStateInt("TradersStillAliveCounter") or 0) <= 0 do
        if not quest:NewScriptFrame() then return end
    end

    local endTrader = nil
    local endPos = nil

    if quest:GetStateBool("SavedInMiddle") then
        quest:SetQuestCardObjective(quest:GetActiveQuestName(), "TEXT_QUEST_DARKWOOD_TRADER_ESCORT_OBJECTIVE_03", "BarrowFields", "BarrowFields")
    end

    while true do
        if not quest:GetStateBool("GoneWrongWay") and quest:IsRegionLoaded("GreatwoodCaves") then
            quest:DisplayGameInfo("TEXT_QST_067_INFO_GONE_WRONG_WAY")
            while not quest:MsgIsGameInfoClickedPast() do
                if not quest:NewScriptFrame() then return end
            end
            quest:SetStateBool("GoneWrongWay", true)
        end

        if not quest:GetStateBool("ShownBalverine") and quest:IsRegionLoaded("Darkwood2") then
            if quest:StartCutscene({}, {}, false) then
                quest:RunCutscene("CS_DARKWOOD_TRADER_BALVERINE", true, false)
                quest:SetStateBool("ShownBalverine", true)
                quest:EndCutscene()
            else
                quest:SetStateBool("ShownBalverine", true)
            end
        end

        if not quest:GetStateBool("EndStarted") and quest:IsRegionLoaded("BarrowFields") and (not endTrader or not endTrader:IsAlive()) then
            endTrader = quest:GetThingWithScriptName("EndTrader")
            endPos = quest:GetThingWithScriptName("M_EndTheQuestHere")

            if not endTrader or endTrader:IsNull() or not endTrader:IsAlive() then
                while not quest:GetStateBool("EndStarted") and quest:IsRegionLoaded("BarrowFields") do
                    if not quest:NewScriptFrame() then return end
                    local hero = quest:GetHero()
                    if hero and endPos and not endPos:IsNull() and quest:IsDistanceBetweenThingsUnder(hero, endPos, 4.0) then
                        local traders = quest:GetAllThingsWithScriptName("DarkwoodTrader")
                        if #traders == (quest:GetStateInt("TradersStillAliveCounter") or 0) then
                            quest:SetStateBool("EndStarted", true)
                        end
                    end
                end
            end
        end

        if quest:GetStateBool("EndStarted") then
            local traders = quest:GetAllThingsWithScriptName("DarkwoodTrader")
            quest:GiveHeroGold(#traders * TE_TRADER_GOLD_REWARD)
            quest:SetQuestAsCompleted(quest:GetActiveQuestName(), true, false, false)
            SetCreatureGeneratorsInDarkwood(quest, true)

            while quest:IsRegionLoaded("BarrowFields") do
                if not quest:NewScriptFrame() then return end
            end

            quest:DeactivateQuestLater(quest:GetActiveQuestName(), 0)
            while quest:NewScriptFrame() do end
            return
        end

        if (quest:GetStateInt("TradersStillAliveCounter") or 0) <= 0 then
            SetCreatureGeneratorsInDarkwood(quest, true)
            quest:SetQuestAsFailed(quest:GetActiveQuestName(), true, "TEXT_QST_067_QUEST_FAILED_TRADERS_DIED", true)
            quest:SetStateBool("MissionFailed", true)

            local lastTrader = quest:GetThingWithScriptName("DarkwoodTrader")
            if quest:IsRegionLoaded("Darkwood1") and lastTrader and not lastTrader:IsNull() and lastTrader:IsAlive() then
                while lastTrader:IsAlive() do
                    if not quest:NewScriptFrame() then return end
                end
            end

            quest:DeactivateQuestLater(quest:GetActiveQuestName(), 0)
            return
        end

        local loadedRegion = quest:MsgOnRegionLoaded()
        if loadedRegion then
            if not quest:GetStateBool("SavedInMiddle") and loadedRegion == "Darkwood4" then
                quest:SetStateBool("SavedInMiddle", true)
                quest:SetQuestCardObjective(quest:GetActiveQuestName(), "TEXT_QUEST_DARKWOOD_TRADER_ESCORT_OBJECTIVE_03", "BarrowFields", "BarrowFields")
                quest:AutoSaveCheckPoint()
            end
            if not quest:GetStateBool("SavedNearEnd") and loadedRegion == "Darkwood6" then
                quest:SetStateBool("SavedNearEnd", true)
                quest:AutoSaveCheckPoint()
            end
        end

        if not quest:NewScriptFrame() then return end
    end
end
