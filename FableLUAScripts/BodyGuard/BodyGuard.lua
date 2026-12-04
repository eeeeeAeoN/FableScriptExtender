-- V_BodyGuard quest script (ported from NScript::CV_BodyGuardScript)

local HENCHMAN_HEALTH_LOW          = 20
local HENCHMAN_HEALTH_CRITICAL     = 10
local HENCHMAN_PAY_TIME_DELAY      = 60
local HENCHMAN_CHEAP_GOLD_COST     = 10
local HENCHMAN_EXPENSIVE_GOLD_COST = 20

local MORALITY_NEUTRAL    = 3
local AI_STATE_FOLLOWING  = 2

local HM_COMMENT_MULTIPLE        = 1
local HM_COMMENT_SINGLE          = 2
local HM_COMMENT_MULTIPLE_RANDOM = 3

BodyGuardState = BodyGuardState or {
    HenchmanList = {},
    HenchmanGlobalStatus = { [0] = 0, [1] = 0, [2] = 0, [3] = 0 },
    HenchmanDeadRespawnTimer = { [0] = -1, [1] = -1, [2] = -1, [3] = -1 },
    TotalWages = 0,
    HeroCannotAffordHelp = false,
    HeroWieldingWeapon = false,
    ConversationIndex = 0,
    CommentaryTimer = -1,
    HenchmanLastBoredChatTimer = -1,
    HenchmanLastIdleChatTimer = -1,
    HenchmanFreakedOutThePlayerTimer = -1,
    HeroStoodStillFrame = 0,
    HealthLowThreshold = HENCHMAN_HEALTH_LOW,
    HealthCriticalThreshold = HENCHMAN_HEALTH_CRITICAL,
}

local function EnsureTimers(quest)
    if BodyGuardState.CommentaryTimer == -1 then
        BodyGuardState.CommentaryTimer = quest:RegisterTimer()
    end
    if BodyGuardState.HenchmanLastBoredChatTimer == -1 then
        BodyGuardState.HenchmanLastBoredChatTimer = quest:RegisterTimer()
    end
    if BodyGuardState.HenchmanLastIdleChatTimer == -1 then
        BodyGuardState.HenchmanLastIdleChatTimer = quest:RegisterTimer()
    end
    if BodyGuardState.HenchmanFreakedOutThePlayerTimer == -1 then
        BodyGuardState.HenchmanFreakedOutThePlayerTimer = quest:RegisterTimer()
    end
    for i = 0, 3 do
        if BodyGuardState.HenchmanDeadRespawnTimer[i] == -1 then
            BodyGuardState.HenchmanDeadRespawnTimer[i] = quest:RegisterTimer()
        end
    end
end

function BodyGuardState.GetHenchmanTypeFromString(dataStr)
    if dataStr == "_EVIL1" then
        return 0
    elseif dataStr == "_EVIL2" then
        return 1
    elseif dataStr == "_GOOD1" then
        return 2
    elseif dataStr == "_GOOD2" then
        return 3
    end
    return 2
end

function BodyGuardState.GetHenchmanWage(henchmanType)
    if henchmanType == 0 or henchmanType == 2 then
        return HENCHMAN_CHEAP_GOLD_COST
    elseif henchmanType == 1 or henchmanType == 3 then
        return HENCHMAN_EXPENSIVE_GOLD_COST
    end
    return 0
end

function BodyGuardState.PruneDeadHenchmen()
    for i = #BodyGuardState.HenchmanList, 1, -1 do
        local h = BodyGuardState.HenchmanList[i]
        if not h or h:IsNull() or not h:IsAlive() then
            table.remove(BodyGuardState.HenchmanList, i)
        end
    end
end

function BodyGuardState.RemoveHenchmanFromList(target)
    if not target or target:IsNull() then return end
    local targetName = target:GetDataString()
    for i = #BodyGuardState.HenchmanList, 1, -1 do
        local h = BodyGuardState.HenchmanList[i]
        if not h or h:IsNull() or h:GetDataString() == targetName then
            table.remove(BodyGuardState.HenchmanList, i)
        end
    end
end

function BodyGuardState.MakeHenchmanComment(quest, commentToMake, commentState, commentType, specificBodyguard)
    BodyGuardState.PruneDeadHenchmen()
    local list = BodyGuardState.HenchmanList
    if #list == 0 then
        return false
    end
    if BodyGuardState.ConversationIndex ~= 0 and quest:IsConversationActive(BodyGuardState.ConversationIndex) then
        return false
    end
    local curCommentaryState = quest:GetMasterGameState("HenchmanCommentaryState")
    if curCommentaryState and curCommentaryState ~= 0 then
        return false
    end

    quest:SetTimer(BodyGuardState.CommentaryTimer, 5)
    quest:SetMasterGameState("HenchmanCommentaryState", commentState)

    local idx = math.random(1, #list)
    local henchman = list[idx]
    local buddyIdx = (idx % #list) + 1
    local henchmanBuddy = list[buddyIdx]

    local twoPerson = false
    if commentType == HM_COMMENT_MULTIPLE_RANDOM then
        twoPerson = (math.random(0, 2) == 0)
    else
        twoPerson = (commentType ~= HM_COMMENT_SINGLE)
    end

    if specificBodyguard and not specificBodyguard:IsNull() and specificBodyguard:IsAlive()
       and specificBodyguard:GetDataString() ~= henchman:GetDataString() then
        henchmanBuddy = henchman
        henchman = specificBodyguard
    end

    local henchmanData = henchman:GetDataString()
    local henchmanMorality = ""
    if henchman:IsAlive() and #henchmanData > 0 then
        henchmanMorality = string.sub(henchmanData, 1, #henchmanData - 1)
    end

    local hero = quest:GetHero()
    if #list > 1 and twoPerson then
        local cid = quest:AddNewConversation(henchman, false, false)
        BodyGuardState.ConversationIndex = cid
        quest:AddPersonToConversation(cid, henchmanBuddy)
        quest:AddPersonToConversation(cid, hero)
        quest:AddLineToConversation(
            cid,
            "TEXT_QST_016_BODYGUARD" .. henchmanData .. "_" .. commentToMake,
            henchman,
            henchmanBuddy,
            false
        )
        local buddyData = henchmanBuddy:GetDataString()
        quest:AddLineToConversation(
            cid,
            "TEXT_QST_016_BODYGUARD" .. buddyData .. "_" .. commentToMake .. "_RESPONSE" .. henchmanMorality,
            henchmanBuddy,
            henchman,
            false
        )
    else
        local cid = quest:AddNewConversation(henchman, false, false)
        BodyGuardState.ConversationIndex = cid
        quest:AddPersonToConversation(cid, hero)
        quest:AddLineToConversation(
            cid,
            "TEXT_QST_016_BODYGUARD" .. henchmanData .. "_" .. commentToMake,
            henchman,
            hero,
            false
        )
    end

    return true
end

function BodyGuardState.MakeHenchmanPerformIdleComment(quest)
    BodyGuardState.PruneDeadHenchmen()
    local list = BodyGuardState.HenchmanList
    for _, h in ipairs(list) do
        if h:GetCurrentStateGroupType() ~= AI_STATE_FOLLOWING then
            return false
        end
    end

    local framesStood = quest:GetWorldFrame() - BodyGuardState.HeroStoodStillFrame
    if framesStood < 0 then
        framesStood = 0
    end
    local fps = quest:GetConstantFPS()
    if framesStood > fps * 15.0 and quest:GetTimer(BodyGuardState.HenchmanLastBoredChatTimer) == 0 then
        quest:SetTimer(BodyGuardState.HenchmanLastBoredChatTimer, 30)
        BodyGuardState.MakeHenchmanComment(quest, "BORED", 1, HM_COMMENT_MULTIPLE_RANDOM, nil)
        return true
    end

    if quest:GetTimer(BodyGuardState.HenchmanLastIdleChatTimer) > 0 then
        return false
    end

    quest:SetTimer(BodyGuardState.HenchmanLastIdleChatTimer, 60)
    if #list > 1 and math.random(0, 3) ~= 0 then
        BodyGuardState.MakeHenchmanComment(quest, "QUESTION", 1, HM_COMMENT_MULTIPLE, nil)
        return true
    end

    if #list == 0 then
        return true
    end

    local startIdx = math.random(0, #list - 1)
    local morality = quest:GetHeroMoralityCategory()
    for offset = 0, #list - 1 do
        local h = list[((startIdx + offset) % #list) + 1]
        local d = h:GetDataString()
        if (morality > MORALITY_NEUTRAL and (d == "_GOOD1" or d == "_GOOD2"))
           or (morality < MORALITY_NEUTRAL and (d == "_EVIL1" or d == "_EVIL2")) then
            BodyGuardState.MakeHenchmanComment(quest, "HERO_IDLE", 1, HM_COMMENT_SINGLE, h)
            return true
        end
    end

    return true
end

function Init(quest)
    EnsureTimers(quest)
    BodyGuardState.HenchmanList = {}
    BodyGuardState.ConversationIndex = 0
    BodyGuardState.TotalWages = 0
    BodyGuardState.HeroCannotAffordHelp = false
    BodyGuardState.HeroWieldingWeapon = false
    quest:SetMasterGameState("HenchmanCommentaryState", 0)
    quest:SetTimer(BodyGuardState.CommentaryTimer, 0)
    BodyGuardState.HenchmanGlobalStatus[0] = 0
    BodyGuardState.HenchmanGlobalStatus[1] = 0
    BodyGuardState.HenchmanGlobalStatus[2] = 0
    BodyGuardState.HenchmanGlobalStatus[3] = 0
end

function OnPersist(quest, context)
    EnsureTimers(quest)
    BodyGuardState.HenchmanGlobalStatus[0] = quest:PersistTransferInt(context, "HenchmanGlobalStatus[HT_EVIL1]", BodyGuardState.HenchmanGlobalStatus[0])
    BodyGuardState.HenchmanGlobalStatus[1] = quest:PersistTransferInt(context, "HenchmanGlobalStatus[HT_EVIL2]", BodyGuardState.HenchmanGlobalStatus[1])
    BodyGuardState.HenchmanGlobalStatus[2] = quest:PersistTransferInt(context, "HenchmanGlobalStatus[HT_GOOD1]", BodyGuardState.HenchmanGlobalStatus[2])
    BodyGuardState.HenchmanGlobalStatus[3] = quest:PersistTransferInt(context, "HenchmanGlobalStatus[HT_GOOD2]", BodyGuardState.HenchmanGlobalStatus[3])

    local t0 = quest:PersistTransferFloat(context, "Evil1RespawnTimer", quest:GetTimer(BodyGuardState.HenchmanDeadRespawnTimer[0]))
    local t1 = quest:PersistTransferFloat(context, "Evil2RespawnTimer", quest:GetTimer(BodyGuardState.HenchmanDeadRespawnTimer[1]))
    local t2 = quest:PersistTransferFloat(context, "Good1RespawnTimer", quest:GetTimer(BodyGuardState.HenchmanDeadRespawnTimer[2]))
    local t3 = quest:PersistTransferFloat(context, "Good2RespawnTimer", quest:GetTimer(BodyGuardState.HenchmanDeadRespawnTimer[3]))

    quest:SetTimer(BodyGuardState.HenchmanDeadRespawnTimer[0], math.floor(t0))
    quest:SetTimer(BodyGuardState.HenchmanDeadRespawnTimer[1], math.floor(t1))
    quest:SetTimer(BodyGuardState.HenchmanDeadRespawnTimer[2], math.floor(t2))
    quest:SetTimer(BodyGuardState.HenchmanDeadRespawnTimer[3], math.floor(t3))
end

function HenchmanDeductWages(quest)
    while quest:NewScriptFrame() do
        BodyGuardState.PruneDeadHenchmen()
        if #BodyGuardState.HenchmanList == 0 then
            quest:SetTimer(BodyGuardState.HenchmanFreakedOutThePlayerTimer, 180)
        end

        if BodyGuardState.TotalWages > 0
           and not quest:GetMasterGameState("BodyGuardsMustStandAndWait")
           and not quest:GetMasterGameState("BodyGuardsInLimbo") then
            if quest:GetHeroGold() >= BodyGuardState.TotalWages then
                if quest:GetMasterGameState("HenchmanOverrideState") ~= 1 then
                    quest:GiveHeroGold(-BodyGuardState.TotalWages)
                    quest:Pause(HENCHMAN_PAY_TIME_DELAY)
                end
            else
                BodyGuardState.HeroCannotAffordHelp = true
                while #BodyGuardState.HenchmanList > 0 do
                    BodyGuardState.PruneDeadHenchmen()
                    if not quest:NewScriptFrame() then return end
                end
                BodyGuardState.HeroCannotAffordHelp = false
            end
        end
    end
end

function HenchmanCommentary(quest)
    local idleCheckTimer = quest:RegisterTimer()
    local weaponCheckTimer = quest:RegisterTimer()
    local heroLastPos = nil
    BodyGuardState.HeroStoodStillFrame = quest:GetWorldFrame()

    while quest:NewScriptFrame() do
        BodyGuardState.PruneDeadHenchmen()
        while #BodyGuardState.HenchmanList == 0 do
            if not quest:NewScriptFrame() then
                quest:DeregisterTimer(weaponCheckTimer)
                quest:DeregisterTimer(idleCheckTimer)
                return
            end
            BodyGuardState.PruneDeadHenchmen()
        end

        local curState = quest:GetMasterGameState("HenchmanCommentaryState")
        if curState and curState ~= 0 and quest:GetTimer(BodyGuardState.CommentaryTimer) == 0 then
            quest:SetMasterGameState("HenchmanCommentaryState", 0)
        end

        if quest:GetTimer(weaponCheckTimer) == 0 then
            quest:SetTimer(weaponCheckTimer, 1)
            BodyGuardState.HeroWieldingWeapon = quest:IsPlayerWieldingWeapon()
        end

        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            local pos = hero:GetPos()
            if heroLastPos then
                if math.abs(heroLastPos.x - pos.x) > 0.0001
                   or math.abs(heroLastPos.y - pos.y) > 0.0001
                   or math.abs(heroLastPos.z - pos.z) > 0.0001 then
                    BodyGuardState.HeroStoodStillFrame = quest:GetWorldFrame()
                end
            end
            heroLastPos = pos
        end

        if quest:GetTimer(idleCheckTimer) == 0 then
            if BodyGuardState.MakeHenchmanPerformIdleComment(quest) then
                quest:SetTimer(idleCheckTimer, 5)
            end
        end
    end

    quest:DeregisterTimer(weaponCheckTimer)
    quest:DeregisterTimer(idleCheckTimer)
end

function FisticuffsWatch(quest)
    while quest:NewScriptFrame() do
        if quest:GetMasterGameState("BodyGuardsMustStandAndWait") then
            BodyGuardState.PruneDeadHenchmen()
            for i, henchman in ipairs(BodyGuardState.HenchmanList) do
                local marker = quest:GetThingWithScriptName("ObservePosBG" .. tostring(i))
                if marker and not marker:IsNull() then
                    quest:EntityTeleportToThing(henchman, marker, false)
                    quest:EntitySetFacingAngle(henchman, marker:GetAngleXY(), true)
                end
            end

            while quest:GetMasterGameState("BodyGuardsMustStandAndWait") do
                if not quest:NewScriptFrame() then return end
            end
        end
    end
end

function CheckForHenchmanFiredOverride(quest)
    while quest:NewScriptFrame() do
        if quest:GetMasterGameState("HenchmanOverrideState") == 2 then
            while #BodyGuardState.HenchmanList > 0 do
                BodyGuardState.PruneDeadHenchmen()
                if not quest:NewScriptFrame() then return end
            end
            quest:SetMasterGameState("HenchmanOverrideState", 0)
        end
    end
end

function Main(quest)
    EnsureTimers(quest)

    quest:AddEntityBinding("BodyGuard",                     "BodyGuard/Entities/BodyGuard")
    quest:AddEntityBinding("HenchmanComment",               "BodyGuard/Entities/HenchmanComment")
    quest:AddEntityBinding("HenchmanRegionEntranceComment", "BodyGuard/Entities/HenchmanRegionEntranceComment")
    quest:AddEntityBinding("HenchmanRegionExitComment",     "BodyGuard/Entities/HenchmanRegionExitComment")
    quest:AddEntityBinding("M_BodyGuardRespawn",            "BodyGuard/Entities/M_BodyGuardRespawn")
    quest:FinalizeEntityBindings()

    quest:CreateThread("HenchmanDeductWages")
    quest:CreateThread("HenchmanCommentary")
    quest:CreateThread("FisticuffsWatch")
    quest:CreateThread("CheckForHenchmanFiredOverride")

    while quest:NewScriptFrame() do
    end
end
