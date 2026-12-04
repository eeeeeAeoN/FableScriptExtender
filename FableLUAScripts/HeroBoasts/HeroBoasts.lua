-- HeroBoasts.lua
-- Core boast watcher script for HeroBoasts
-- Port of NScript::CHeroBoastsScript

Quest = nil

local QUEST_NAME = "HeroBoasts"
local HERO_ABILITY_PHYSICAL_SHIELD_SPELL = 4

local STAY_TRUE_WITH_FAIL_MSG = {
    [9]  = { flag = "DarkwoodAllTradersAlive",   msg = "TEXT_QST_BOAST_STATE_FAILED_ALLTRADERSALIVE" },
    [20] = { flag = "MadBomberNoBombsExplode",   msg = "TEXT_QST_BOAST_STATE_FAILED_NOBOMBSGOOFF" },
    [23] = { flag = "HobbeCaveBoyUnharmed",      msg = "TEXT_QST_BOAST_STATE_FAILED_BOYNOHARM" },
    [24] = { flag = "BanditCampKillNoBandits",   msg = "TEXT_QST_BOAST_STATE_FAILED_KILLNOBANDIT" },
    [25] = { flag = "BreakSiegeNoAssistance",    msg = "TEXT_QST_BOAST_STATE_FAILED_HIRENOGUARDS" },
}

local STAY_FALSE_WITH_FAIL_MSG = {
    [18] = { flag = "OrchardFarmBanditKilled",   msg = "TEXT_QST_BOAST_STATE_FAILED_PROTECTBANDITS" },
    [19] = { flag = "OrchardFarmGuardKilled",    msg = "TEXT_QST_BOAST_STATE_FAILED_PROTECTGUARDS" },
    [32] = { flag = "HangingTreeBanditKilled",   msg = "TEXT_QST_BOAST_STATE_FAILED_PROTECTBANDITS" },
    [33] = { flag = "HangingTreeGuardKilled",    msg = "TEXT_QST_BOAST_STATE_FAILED_PROTECTBOTHGUARDS" },
}

local EARLY_SUCCESS_WITH_MSG = {
    [11] = { flag = "AmbushTradersAllGuardsDead",  msg = "TEXT_QST_BOAST_STATE_SUCCESS_KILLALLGUARDS" },
    [12] = { flag = "AmbushTradersAllTradersDead", msg = "TEXT_QST_BOAST_STATE_SUCCESS_KILLALLTRADERS" },
    [27] = { flag = "BanditCampKillManyBandits",   msg = "TEXT_QST_BOAST_STATE_SUCCESS_KILLMANYBANDITS" },
}

local EARLY_SUCCESS_NO_MSG = {
    [28] = "HobbeContestKillMoreHobbes",
    [29] = "GraveyardKillAllInnocents",
}

local CHECK_ON_COMPLETE = {
    [16] = { flag = "BountyHuntDecapitation",       expected = true },
    [21] = { flag = "HobbeCavePerpertratorKilled",  expected = true },
    [26] = { flag = "BreakSiegeKilledLeader",       expected = true },
    [30] = { flag = "WhisperKilledByHero",          expected = true },
    [31] = { flag = "WhisperKilledByHero",          expected = false },
    [34] = { flag = "TCGKillNoBandits",             expected = true },
    [35] = { flag = "TCGMadeTimeLimit",             expected = true },
    [36] = { flag = "TCEKeepBanditFollowerAlive",   expected = true },
    [37] = { flag = "TCEMadeTimeLimit",             expected = true },
    [38] = { flag = "RansomVictimVictimNoDamage",   expected = true },
    [39] = { flag = "RansomVictimKidnappersKilled", expected = true },
    [40] = { flag = "RansomVictimSaveVictim",       expected = true },
    [41] = { flag = "RansomVictimHaveVictimKilled", expected = true },
    [42] = { flag = "MinionCampBriarNoDamage",      expected = true },
    [43] = { flag = "FireHeartFreeAllPrisoners",    expected = true },
    [44] = { flag = "FireHeartKillAllPrisoners",    expected = true },
}

local TRISTATE_FAIL_MSG = {
    [10] = { flag = "DarkwoodPickpocketedAllTraders", msg = "TEXT_QST_BOAST_STATE_FAILED_PERP_DEATH" },
    [22] = { flag = "HobbeCaveInnocentSacrificed",    msg = "TEXT_QST_BOAST_STATE_FAILED_SACRIFICE" },
}

local function showGameInfoAndWait(entry, outcome, msgKey)
    Quest:DisplayGameInfo(msgKey)
    if Quest:MsgIsGameInfoClickedPast() then
        if outcome == "complete" then
            Quest:SetBoastAsCompleted(entry.id, entry.questName)
        else
            Quest:SetBoastAsFailed(entry.id, entry.questName)
        end
        return true
    end
    entry.waitingOutcome = outcome
    return false
end

local function createBoastEntry(id, questName)
    return {
        id = id,
        questName = questName,
        waitingQuestStart = true,
        waitingOutcome = nil,
    }
end

local function activateBoastEntry(entry)
    local id = entry.id
    if id == 1 then
        Quest:RemoveHeroClothing()
        Quest:CancelUsingAbility(HERO_ABILITY_PHYSICAL_SHIELD_SPELL)
    elseif id == 3 or id == 8 then
        entry.refHealth = Quest:GetHeroHealth() or 0.0
    elseif id == 6 then
        Quest:SheatheHeroWeapons()
        entry.waitingSheathe = true
    elseif id == 17 then
        Quest:SetMasterGameState("OFBR_NoCratesWereStolen", false)
    elseif id == 35 then
        Quest:SetMasterGameState("TCGTimeLimitBoastTaken", true)
    elseif id == 37 then
        Quest:SetMasterGameState("TCETimeLimitBoastTaken", true)
    end
end

-- Returns true if the boast has finished and should be removed from activeBoasts
local function stepBoast(entry)
    local id = entry.id
    local qName = entry.questName

    if entry.waitingOutcome then
        if Quest:MsgIsGameInfoClickedPast() then
            if entry.waitingOutcome == "complete" then
                Quest:SetBoastAsCompleted(id, qName)
            else
                Quest:SetBoastAsFailed(id, qName)
            end
            return true
        end
        return false
    end

    if entry.waitingQuestStart then
        if Quest:MsgOnQuestFailedBeforeScreenShown(qName)
           or Quest:MsgOnQuestCompletedBeforeScreenShown(qName) then
            Quest:SetBoastAsFailed(id, qName)
            return true
        end
        if Quest:MsgOnLeavingQuestStartScreen(qName) then
            entry.waitingQuestStart = false
            activateBoastEntry(entry)
        end
        return false
    end

    local failedBeforeScreen    = Quest:MsgOnQuestFailedBeforeScreenShown(qName)
    local completedBeforeScreen = Quest:MsgOnQuestCompletedBeforeScreenShown(qName)

    if id == 1 then
        if failedBeforeScreen then
            Quest:SetBoastAsFailed(id, qName)
            return true
        end
        local hero = Quest:GetHero()
        local castShield = hero and not hero:IsNull() and hero:MsgPerformedSpecialAbility(HERO_ABILITY_PHYSICAL_SHIELD_SPELL)
        if not Quest:IsHeroNaked() or castShield then
            return showGameInfoAndWait(entry, "fail", "TEXT_QST_BOAST_STATE_FAILED_NAKED")
        end
        if completedBeforeScreen then
            Quest:SetBoastAsCompleted(id, qName)
            return true
        end
        return false

    elseif id == 2 then
        if failedBeforeScreen then
            Quest:SetBoastAsFailed(id, qName)
            return true
        end
        if Quest:IsPlayerWieldingWeapon() and not Quest:IsPlayerCarryingItemOfType("OBJECT_FRYING_PAN") then
            return showGameInfoAndWait(entry, "fail", "TEXT_QST_BOAST_STATE_FAILED_FRYINGPAN")
        end
        if completedBeforeScreen then
            Quest:SetBoastAsCompleted(id, qName)
            return true
        end
        return false

    elseif id == 3 then
        local curHp = Quest:GetHeroHealth() or 0.0
        if curHp < entry.refHealth then
            return showGameInfoAndWait(entry, "fail", "TEXT_QST_BOAST_STATE_FAILED_NODAMAGE")
        elseif curHp > entry.refHealth then
            entry.refHealth = curHp
        end
        if failedBeforeScreen then
            Quest:SetBoastAsFailed(id, qName)
            return true
        end
        if completedBeforeScreen then
            Quest:SetBoastAsCompleted(id, qName)
            return true
        end
        return false

    elseif id == 6 then
        if entry.waitingSheathe then
            if Quest:IsPlayerWieldingWeapon() then
                return false
            end
            entry.waitingSheathe = false
        end
        if failedBeforeScreen then
            Quest:SetBoastAsFailed(id, qName)
            return true
        end
        local hero = Quest:GetHero()
        local castAggro = hero and not hero:IsNull() and hero:MsgPerformedAnyAggressiveSpecialAbility()
        if Quest:IsPlayerWieldingWeapon() or castAggro then
            return showGameInfoAndWait(entry, "fail", "TEXT_QST_BOAST_STATE_FAILED_NOWEAPONS")
        end
        if completedBeforeScreen then
            Quest:SetBoastAsCompleted(id, qName)
            return true
        end
        return false

    elseif id == 8 then
        local curHp = Quest:GetHeroHealth() or 0.0
        if curHp > entry.refHealth then
            return showGameInfoAndWait(entry, "fail", "TEXT_QST_BOAST_STATE_FAILED_USENOHEALTHPOTIONS")
        end
        entry.refHealth = curHp
        if failedBeforeScreen then
            Quest:SetBoastAsFailed(id, qName)
            return true
        end
        if completedBeforeScreen then
            Quest:SetBoastAsCompleted(id, qName)
            return true
        end
        return false
    end

    local stayTrue = STAY_TRUE_WITH_FAIL_MSG[id]
    if stayTrue then
        if failedBeforeScreen then
            Quest:SetBoastAsFailed(id, qName)
            return true
        end
        if completedBeforeScreen then
            Quest:SetBoastAsCompleted(id, qName)
            return true
        end
        if not Quest:GetMasterGameState(stayTrue.flag) then
            return showGameInfoAndWait(entry, "fail", stayTrue.msg)
        end
        return false
    end

    local stayFalse = STAY_FALSE_WITH_FAIL_MSG[id]
    if stayFalse then
        if failedBeforeScreen then
            Quest:SetBoastAsFailed(id, qName)
            return true
        end
        if completedBeforeScreen and not Quest:GetMasterGameState(stayFalse.flag) then
            Quest:SetBoastAsCompleted(id, qName)
            return true
        end
        if Quest:GetMasterGameState(stayFalse.flag) then
            return showGameInfoAndWait(entry, "fail", stayFalse.msg)
        end
        return false
    end

    local earlyMsg = EARLY_SUCCESS_WITH_MSG[id]
    if earlyMsg then
        if Quest:GetMasterGameState(earlyMsg.flag) then
            return showGameInfoAndWait(entry, "complete", earlyMsg.msg)
        end
        if failedBeforeScreen or completedBeforeScreen then
            Quest:SetBoastAsFailed(id, qName)
            return true
        end
        return false
    end

    local earlyNoMsgFlag = EARLY_SUCCESS_NO_MSG[id]
    if earlyNoMsgFlag then
        if Quest:GetMasterGameState(earlyNoMsgFlag) then
            Quest:SetBoastAsCompleted(id, qName)
            return true
        end
        if failedBeforeScreen or completedBeforeScreen then
            Quest:SetBoastAsFailed(id, qName)
            return true
        end
        return false
    end

    local tristate = TRISTATE_FAIL_MSG[id]
    if tristate then
        if failedBeforeScreen then
            return showGameInfoAndWait(entry, "fail", tristate.msg)
        end
        local val = Quest:GetMasterGameState(tristate.flag) or 0
        if val == 0 then
            return showGameInfoAndWait(entry, "fail", tristate.msg)
        end
        if completedBeforeScreen then
            if val == 2 then
                Quest:SetBoastAsCompleted(id, qName)
            else
                Quest:SetBoastAsFailed(id, qName)
            end
            return true
        end
        return false
    end

    local completeRule = CHECK_ON_COMPLETE[id]
    if completeRule then
        if failedBeforeScreen then
            Quest:SetBoastAsFailed(id, qName)
            return true
        end
        if completedBeforeScreen then
            local flagVal = Quest:GetMasterGameState(completeRule.flag) and true or false
            if flagVal == completeRule.expected then
                Quest:SetBoastAsCompleted(id, qName)
            else
                Quest:SetBoastAsFailed(id, qName)
            end
            return true
        end
        return false
    end

    if id == 13 then
        if completedBeforeScreen and (Quest:GetMasterGameState("AmbushTradersKillCount") or 0) == 0 then
            Quest:SetBoastAsCompleted(id, qName)
            return true
        end
        if (Quest:GetMasterGameState("AmbushTradersKillCount") or 0) > 0 then
            if Quest:GetMasterGameState("AmbushTradersSpyDead") then
                Quest:SetBoastAsFailed(id, qName)
                return true
            end
            return showGameInfoAndWait(entry, "fail", "TEXT_QST_BOAST_STATE_FAILED_KILLNOONE")
        end
        if failedBeforeScreen or completedBeforeScreen then
            Quest:SetBoastAsFailed(id, qName)
            return true
        end
        return false

    elseif id == 14 then
        if completedBeforeScreen and (Quest:GetMasterGameState("AmbushTradersBanditHireCount") or 0) == 0 then
            Quest:SetBoastAsCompleted(id, qName)
            return true
        end
        if (Quest:GetMasterGameState("AmbushTradersBanditHireCount") or 0) > 0 then
            return showGameInfoAndWait(entry, "fail", "TEXT_QST_BOAST_STATE_FAILED_HIRENOBANDITS")
        end
        if failedBeforeScreen or completedBeforeScreen then
            Quest:SetBoastAsFailed(id, qName)
            return true
        end
        return false

    elseif id == 15 then
        if completedBeforeScreen then
            if Quest:GetMasterGameState("BountyHuntWithinTimeLimit") then
                Quest:SetBoastAsCompleted(id, qName)
            else
                Quest:SetBoastAsFailed(id, qName)
            end
            return true
        end
        local exceeded = Quest:GetMasterGameState("BountyHuntTimeLimitExceeded")
        if failedBeforeScreen or exceeded then
            if not exceeded then
                Quest:SetBoastAsFailed(id, qName)
                return true
            end
            return showGameInfoAndWait(entry, "fail", "TEXT_QST_BOAST_STATE_FAILED_TIMELIMIT")
        end
        return false

    elseif id == 17 then
        if Quest:GetMasterGameState("OFBRCratesStolen") then
            return showGameInfoAndWait(entry, "fail", "TEXT_QST_BOAST_STATE_FAILED_NOCRATESSTOLEN")
        end
        if Quest:GetMasterGameState("OFBR_NoCratesWereStolen") then
            Quest:SetMasterGameState("OFBR_NoCratesWereStolen", false)
            return showGameInfoAndWait(entry, "complete", "TEXT_QST_BOAST_STATE_SUCCESS_NOCRATESSTOLEN")
        end
        if failedBeforeScreen then
            Quest:SetBoastAsFailed(id, qName)
            return true
        end
        if completedBeforeScreen then
            Quest:SetBoastAsCompleted(id, qName)
            return true
        end
        return false
    end

    -- Unknown boast ID fallback
    if failedBeforeScreen then
        Quest:SetBoastAsFailed(id, qName)
        return true
    elseif completedBeforeScreen then
        Quest:SetBoastAsCompleted(id, qName)
        return true
    end
    return false
end

function Init(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Init()")
end

function Main(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Main()")

    local activeBoasts = {}

    while Quest:NewScriptFrame() do
        local newBoasts = Quest:MsgOnBoastsMade()
        if newBoasts then
            for _, info in ipairs(newBoasts) do
                if info and info.id and info.name then
                    table.insert(activeBoasts, createBoastEntry(info.id, info.name))
                end
            end
        end

        for i = #activeBoasts, 1, -1 do
            if stepBoast(activeBoasts[i]) then
                table.remove(activeBoasts, i)
            end
        end
    end
end
