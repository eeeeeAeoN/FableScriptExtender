-- BanditCamp quest script (ported from NScript::CQ_BanditCampScript)

local EXPERIENCE_GRANT_MEDIUM = 50
local BAC_BOAST_BANDIT_KILL   = 24

local REGIONS = {
    "BanditCampPathEntrance",
    "BanditCampEntrance",
    "BanditCampPath1",
    "BanditCampCentre",
    "BanditCampBoss",
    "DemonDoor_BanditCampPath",
}

local BANDIT_COSTUME = {
    "OBJECT_HERO_HAT_BANDITCAMP",
    "OBJECT_HERO_GLOVES_BANDITCAMP",
    "OBJECT_HERO_BOOTS_BANDITCAMP",
    "OBJECT_HERO_SHIRT_BANDITCAMP",
    "OBJECT_HERO_TROUSERS_BANDITCAMP",
}

BanditCampState = BanditCampState or {
    AttackedOuterGateGuards = false,
    Gate1Open               = false,
    BoastBegun              = false,
    MissionSucceeded        = false,
    MissionFailed           = false,
    ActivatedBanditRaid     = false,
}

function BanditCampState.GetQuestName(quest)
    local name = quest:GetActiveQuestName()
    if not name or name == "" then
        return "Q_BanditCamp"
    end
    return name
end

function Init(quest)
    local S           = BanditCampState
    local activeQuest = S.GetQuestName(quest)

    for _, reg in ipairs(REGIONS) do
        quest:AddQuestRegion(activeQuest, reg)
    end

    S.AttackedOuterGateGuards = false
    S.Gate1Open               = false
    S.BoastBegun              = false
    S.MissionSucceeded        = false
    S.MissionFailed           = false
    S.ActivatedBanditRaid     = false

    quest:SetMasterGameState("BanditCampKillManyBandits", false)
    quest:SetMasterGameState("BanditCampKillNoBandits",   true)

    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NODAMAGE",        3,  500, 3000, false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_KILLNOBANDITS",   24, 400, 1200, true,  "", 1)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_KILLMANYBANDITS", 27, 200, 400,  true,  "", 1)
end

function OnPersist(quest, context)
    local S = BanditCampState
    S.Gate1Open           = quest:PersistTransferBool(context, "Gate1Open",           S.Gate1Open)
    S.BoastBegun          = quest:PersistTransferBool(context, "BoastBegun",          S.BoastBegun)
    S.ActivatedBanditRaid = quest:PersistTransferBool(context, "ActivatedBanditRaid", S.ActivatedBanditRaid)
end

function WatchForTermination(quest)
    local S = BanditCampState
    while not S.MissionFailed and not S.MissionSucceeded do
        if not quest:NewScriptFrame() then return end
    end

    local activeQuest = S.GetQuestName(quest)
    if S.MissionSucceeded then
        quest:SetQuestAsCompleted(activeQuest, true, false, false)
    else
        quest:SetQuestAsFailed(activeQuest, true, "", true)
    end
    quest:DeactivateQuestLater(activeQuest, 0)
end

function WatchForCostume(quest)
    while not quest:IsLevelLoaded("BanditCampPath_1") do
        if not quest:NewScriptFrame() then return end
    end

    local clothingInfoId = quest:AddQuestInfoCounter("HUD_BANDIT_CLOTHES_ICON", 5, 1.0)
    quest:DisplayQuestInfo(true)

    while true do
        local hero  = quest:GetHero()
        local total = 0
        if hero and not hero:IsNull() then
            for _, item in ipairs(BANDIT_COSTUME) do
                if quest:IsObjectInThingsPossession(item, hero) then
                    total = total + 1
                end
            end
        end
        quest:UpdateQuestInfoCounter(clothingInfoId, total, -1)

        if total == 5 then
            quest:RemoveQuestInfoElement(clothingInfoId)
            quest:DisplayQuestInfo(false)
            return
        end

        if not quest:NewScriptFrame() then return end
    end
end

function CheckAnyBanditsKilled(quest)
    local S             = BanditCampState
    local banditsKilled = 0

    if not S.BoastBegun then
        while not quest:IsRegionLoaded("BanditCampPathEntrance")
            and not quest:IsRegionLoaded("BanditCampPath1")
            and not quest:IsRegionLoaded("BanditCampEntrance")
            and not quest:IsRegionLoaded("BanditCampCentre")
            and not quest:IsRegionLoaded("BanditCampBoss") do
            if not quest:NewScriptFrame() then return end
        end
    end
    S.BoastBegun = true

    local banditBoastId = -1
    if quest:GetMasterGameState("BanditCampKillManyBandits") then
        banditBoastId = quest:AddQuestInfoCounter("HUD_QUEST_ICON_BANDIT", BAC_BOAST_BANDIT_KILL, 1.0)
    end

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            local killed = hero:MsgGetThingsKilled()
            if killed then
                for _, flag in ipairs(killed) do
                    if (math.floor(flag / 4) % 2) == 1 then
                        banditsKilled = banditsKilled + 1
                    end
                end
            end
        end

        if quest:GetMasterGameState("BanditCampKillNoBandits") and banditsKilled > 0 then
            quest:SetMasterGameState("BanditCampKillNoBandits", false)
        end

        if not quest:GetMasterGameState("BanditCampKillManyBandits") and banditsKilled >= BAC_BOAST_BANDIT_KILL then
            quest:SetMasterGameState("BanditCampKillManyBandits", true)
            if banditBoastId >= 0 then
                quest:UpdateQuestInfoCounter(banditBoastId, BAC_BOAST_BANDIT_KILL - banditsKilled, -1)
            end
        end

        if not quest:NewScriptFrame() then return end
    end
end

function WatchForEndOfScript(quest)
    if not quest:IsRegionLoaded("BanditCampBoss") then
        quest:ActivateQuest("Q_BanditCampBossBattle")
    end
    if not quest:NewScriptFrame() then return end

    while quest:IsQuestActive("Q_BanditCampBossBattle") do
        if not quest:NewScriptFrame() then return end
    end

    BanditCampState.MissionSucceeded = true
end

function Main(quest)
    local S           = BanditCampState
    local activeQuest = S.GetQuestName(quest)

    quest:AddEntityBinding("Gate1GuardOuter", "BanditCamp/Entities/Gate1GuardOuter")
    quest:AddEntityBinding("Gate1GuardInner", "BanditCamp/Entities/Gate1GuardInner")
    quest:FinalizeEntityBindings()

    if not S.ActivatedBanditRaid then
        quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_BANDIT_CAMP_OBJECTIVE_01", "", "")
        quest:ActivateQuest("Q_OakValeBanditRaid")
        S.ActivatedBanditRaid = true
    end

    quest:CreateThread("WatchForTermination")
    quest:CreateThread("WatchForCostume")
    quest:CreateThread("CheckAnyBanditsKilled")
    quest:CreateThread("WatchForEndOfScript")

    if not S.Gate1Open then
        while not S.Gate1Open do
            if not quest:NewScriptFrame() then return end
        end
        quest:AutoSaveCheckPoint()
    end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        if quest:IsObjectInThingsPossession("OBJECT_RESIDENTIAL_BANDIT_CAMP_PASS", hero) then
            quest:TakeObjectFromHero("OBJECT_RESIDENTIAL_BANDIT_CAMP_PASS")
        end
        if quest:IsObjectInThingsPossession("OBJECT_BANDIT_CAMP_HOSTAGE_KEY", hero) then
            quest:TakeObjectFromHero("OBJECT_BANDIT_CAMP_HOSTAGE_KEY")
        end
    end
end
