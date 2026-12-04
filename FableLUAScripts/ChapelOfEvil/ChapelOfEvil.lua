-- V_ChapelOfEvil quest script ported from C++ (NScript::CV_ChapelOfEvilScript)

local function GetFloatState(quest, key)
    return tonumber(quest:GetStateString(key)) or 0.0
end

local function SetFloatState(quest, key, val)
    quest:SetStateString(key, tostring(val))
end

local function PersistFloatState(quest, context, key, defaultVal)
    local val = tonumber(quest:GetStateString(key)) or defaultVal
    local updated = quest:PersistTransferFloat(context, key, val)
    if updated ~= nil then
        quest:SetStateString(key, tostring(updated))
    end
end

function Init(quest)
    SetFloatState(quest, "MoralityInitial", 0.0)
    SetFloatState(quest, "MoralityCurrent", 0.0)
    SetFloatState(quest, "MoralityCumulative", 0.0)

    quest:SetStateInt("DonationTotal", 0)
    quest:SetStateInt("DonationThisVisit", 0)
    quest:SetStateInt("DonationCounter", 0)

    quest:SetStateBool("DonationInvalid", false)
    quest:SetStateBool("DisplayQuestInfo", false)
    quest:SetStateBool("WeaponWarningComplete", false)
    quest:SetStateBool("WeaponUnsheathed", false)
    quest:SetStateBool("ChapelIntroComplete", false)
    quest:SetStateBool("InsideChapel", false)
    quest:SetStateBool("AttackedByHero", false)
    quest:SetStateBool("AcolyteAttackMessageComplete", false)

    quest:SetStateBool("QuestFinished", false)
    quest:SetStateBool("QuestActivated", false)
    quest:SetStateBool("QuestComplete", false)
    quest:SetStateBool("ReceivedReward", false)
    quest:SetStateBool("GivenCoolThing1", false)
    quest:SetStateBool("GivenCoolThing2", false)
    quest:SetStateBool("AwardWeapon", false)

    quest:SetStateInt("TortureCount", 1)
    quest:SetStateBool("VictimTortured", false)
    quest:SetStateInt("VictimHealth", 0)
    quest:SetStateBool("VictimNightTime", false)
    quest:SetStateBool("VictimSunday", false)
    quest:SetStateBool("VictimIsGuard", false)
    quest:SetStateBool("VictimIsBandit", false)
    quest:SetStateBool("VictimIsTrader", false)
    quest:SetStateInt("TortureType", 0)
    quest:SetStateString("TortureSound", "")
end

function OnPersist(quest, context)
    quest:PersistTransferInt(context, "DonationTotal", 0)
    quest:PersistTransferInt(context, "DonationThisVisit", 0)
    quest:PersistTransferInt(context, "DonationCounter", 0)

    quest:PersistTransferBool(context, "DonationInvalid", false)
    quest:PersistTransferBool(context, "DisplayQuestInfo", false)
    quest:PersistTransferBool(context, "WeaponWarningComplete", false)
    quest:PersistTransferBool(context, "WeaponUnsheathed", false)
    quest:PersistTransferBool(context, "ChapelIntroComplete", false)
    quest:PersistTransferBool(context, "InsideChapel", false)
    quest:PersistTransferBool(context, "AttackedByHero", false)
    quest:PersistTransferBool(context, "AcolyteAttackMessageComplete", false)

    PersistFloatState(quest, context, "MoralityInitial", 0.0)
    PersistFloatState(quest, context, "MoralityCurrent", 0.0)
    PersistFloatState(quest, context, "MoralityCumulative", 0.0)

    quest:PersistTransferBool(context, "QuestFinished", false)
    quest:PersistTransferBool(context, "QuestActivated", false)
    quest:PersistTransferBool(context, "QuestComplete", false)
    quest:PersistTransferBool(context, "ReceivedReward", false)
    quest:PersistTransferBool(context, "GivenCoolThing1", false)
    quest:PersistTransferBool(context, "GivenCoolThing2", false)
    quest:PersistTransferBool(context, "AwardWeapon", false)

    quest:PersistTransferInt(context, "TortureCount", 1)
    quest:PersistTransferBool(context, "VictimTortured", false)
    quest:PersistTransferInt(context, "VictimHealth", 0)
    quest:PersistTransferBool(context, "VictimNightTime", false)
    quest:PersistTransferBool(context, "VictimSunday", false)
    quest:PersistTransferBool(context, "VictimIsGuard", false)
    quest:PersistTransferBool(context, "VictimIsBandit", false)
    quest:PersistTransferBool(context, "VictimIsTrader", false)
end

function TeleportAcolytes(quest, moi)
    local acolytes = quest:GetAllThingsWithScriptName("COE_AcolyteEvil")
    local marker1 = quest:GetThingWithScriptName("M_COE_AcolyteTeleport1")
    local marker2 = quest:GetThingWithScriptName("M_COE_AcolyteTeleport2")

    if moi and not moi:IsNull() and moi:IsAlive() then
        for _, acolyte in ipairs(acolytes) do
            if acolyte:IsEqualTo(moi) then
                if marker1 and not marker1:IsNull() then
                    quest:EntityTeleportToThing(moi, marker1, false)
                end
            else
                if marker2 and not marker2:IsNull() then
                    quest:EntityTeleportToThing(acolyte, marker2, false)
                end
            end
        end
    else
        if acolytes[1] and not acolytes[1]:IsNull() and acolytes[1]:IsAlive() then
            if marker1 and not marker1:IsNull() then
                quest:EntityTeleportToThing(acolytes[1], marker1, false)
            end
        end
        if acolytes[2] and not acolytes[2]:IsNull() and acolytes[2]:IsAlive() then
            if marker2 and not marker2:IsNull() then
                quest:EntityTeleportToThing(acolytes[2], marker2, false)
            end
        end
    end
end

function WatchForRegionEntry(quest)
    while quest:NewScriptFrame() do
        local regionName = quest:MsgOnRegionLoaded()
        if regionName == "DarkwoodChapel" then
            TeleportAcolytes(quest, nil)
        end
    end
end

function WatchForTermination(quest)
    while not quest:GetStateBool("QuestFinished") do
        if not quest:NewScriptFrame() then return end
    end
    quest:DeactivateQuestLater("V_ChapelOfEvil_Activate", 0)
    quest:DeactivateQuestLater(quest:GetActiveQuestName(), 0)
end

function WatchForWeaponUnsheathed(quest)
    local altar = quest:GetThingWithScriptName("M_SoundAltar")
    while quest:NewScriptFrame() do
        local inside = quest:GetStateBool("InsideChapel")
        local wielding = quest:IsPlayerWieldingWeapon()
        local unsheathed = quest:GetStateBool("WeaponUnsheathed")

        if inside and wielding and not unsheathed then
            quest:SetStateBool("WeaponUnsheathed", true)
            if not quest:GetStateBool("WeaponWarningComplete") and quest:GetStateBool("ChapelIntroComplete") then
                if altar and not altar:IsNull() and altar:IsAlive() then
                    local convoId = quest:AddNewConversation(altar, false, false)
                    local hero = quest:GetHero()
                    quest:AddPersonToConversation(convoId, hero)
                    quest:AddLineToConversation(convoId, "TEXT_QST_019_WEAPON_01", altar, hero, false)
                end
                quest:SetStateBool("WeaponWarningComplete", true)
            end
        elseif not wielding and unsheathed then
            quest:SetStateBool("WeaponUnsheathed", false)
        end
    end
end

function WatchForInsideChapel(quest)
    while quest:NewScriptFrame() do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and hero:IsAlive() then
            local building = quest:EntityGetStandingInsideBuilding(hero)
            local inside = quest:GetStateBool("InsideChapel")

            if building and not building:IsNull() and building:GetDefName() == "BUILDING_CHAPEL_EVIL" then
                if not inside then
                    quest:SetStateBool("InsideChapel", true)
                end
            elseif (not building or building:IsNull()) and inside then
                quest:SetStateBool("InsideChapel", false)
            end
        end
    end
end

function WatchForAcolyteHit(quest)
    local altar = quest:GetThingWithScriptName("M_SoundAltar")
    quest:SetStateBool("AcolyteAttackMessageComplete", false)

    while quest:NewScriptFrame() do
        local acolytes = quest:GetAllThingsWithScriptName("COE_AcolyteEvil")
        for _, acolyte in ipairs(acolytes) do
            if acolyte and not acolyte:IsNull() and acolyte:IsAlive() then
                if acolyte:MsgIsHitByHero() or acolyte:MsgIsHitByAnyAggressiveSpecialAbilityFrom("SCRIPT_NAME_HERO") then
                    quest:SetStateBool("AttackedByHero", true)
                    if not quest:GetStateBool("AcolyteAttackMessageComplete")
                       and altar and not altar:IsNull() and altar:IsAlive() then
                        local convoId = quest:AddNewConversation(altar, false, false)
                        local hero = quest:GetHero()
                        quest:AddPersonToConversation(convoId, hero)
                        quest:AddLineToConversation(convoId, "TEXT_QST_019_WEAPON_02", altar, hero, false)
                        quest:SetStateBool("AcolyteAttackMessageComplete", true)
                    end
                end
            end
        end
    end
end

function DoMission(quest)
    while not quest:IsRegionLoaded("DarkwoodChapel") do
        if not quest:NewScriptFrame() then return end
    end

    quest:DisplayQuestInfo(false)
    if not quest:NewScriptFrame() then return end

    while not quest:GetStateBool("QuestComplete") do
        if not quest:NewScriptFrame() then return end
    end

    while quest:IsRegionLoaded("DarkwoodChapel") do
        if not quest:NewScriptFrame() then return end
    end

    quest:DisplayQuestInfo(false)
    quest:SetStateBool("QuestFinished", true)
end

function Main(quest)
    quest:AddEntityBinding("COE_AcolyteEvil", "ChapelOfEvil/Entities/COE_AcolyteEvil")
    quest:AddEntityBinding("COE_AltarEvil", "ChapelOfEvil/Entities/COE_AltarEvil")
    quest:AddEntityBinding("COE_Victim", "ChapelOfEvil/Entities/COE_Victim")
    quest:FinalizeEntityBindings()

    while true do
        local regionName = quest:MsgOnRegionLoaded()
        if (type(regionName) == "string" and regionName ~= "" and string.find(regionName, "Darkwood", 1, true))
           or quest:IsRegionLoaded("Darkwood1")
           or quest:IsRegionLoaded("Darkwood2")
           or quest:IsRegionLoaded("Darkwood3")
           or quest:IsRegionLoaded("Darkwood4")
           or quest:IsRegionLoaded("Darkwood5")
           or quest:IsRegionLoaded("Darkwood6")
           or quest:IsRegionLoaded("Darkwood7")
           or quest:IsRegionLoaded("DarkwoodChapel") then
            break
        end
        if not quest:NewScriptFrame() then return end
    end

    quest:CreateThread("WatchForRegionEntry")
    quest:CreateThread("WatchForTermination")
    quest:CreateThread("WatchForWeaponUnsheathed")
    quest:CreateThread("DoMission")

    if not quest:GetStateBool("QuestActivated") then
        quest:ActivateQuest("V_ChapelOfEvil_Activate")
        quest:HeroReceiveMessageFromGuildMaster("TEXT_QST_019_GM_INTRO", "", true, true)
        local activeQuest = quest:GetActiveQuestName()
        quest:GiveHeroQuestCardDirectly("OBJECT_QUEST_CARD_CHAPEL_OF_EVIL", activeQuest, true)
        quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_CHAPEL_OF_EVIL_OBJECTIVE_01", "", "")
        quest:SetStateBool("QuestActivated", true)
    end

    quest:CreateThread("WatchForInsideChapel")
    quest:CreateThread("WatchForAcolyteHit")

    local firstPass = true
    while true do
        local regionName = quest:MsgOnRegionLoaded()
        if (type(regionName) == "string" and regionName == "DarkwoodChapel")
           or (firstPass and quest:IsRegionLoaded("DarkwoodChapel")) then
            firstPass = false
            while not quest:GetStateBool("InsideChapel") do
                if not quest:NewScriptFrame() then return end
            end

            local altar = quest:GetThingWithScriptName("M_SoundAltar")
            if not quest:GetStateBool("ChapelIntroComplete") then
                if altar and not altar:IsNull() and altar:IsAlive() then
                    local convoId = quest:AddNewConversation(altar, false, false)
                    local hero = quest:GetHero()
                    quest:AddPersonToConversation(convoId, hero)
                    quest:AddLineToConversation(convoId, "TEXT_QST_019_COE_INTRO_10", altar, hero, false)
                    quest:AddLineToConversation(convoId, "TEXT_QST_019_COE_INTRO_20", altar, hero, false)
                    quest:AddLineToConversation(convoId, "TEXT_QST_019_COE_INTRO_30", altar, hero, false)
                end
                quest:SetStateBool("ChapelIntroComplete", true)
                quest:SetQuestCardObjective(quest:GetActiveQuestName(), "TEXT_QUEST_CHAPEL_OF_EVIL_OBJECTIVE_02", "", "")
                SetFloatState(quest, "MoralityInitial", quest:GetHeroMorality())
            else
                if altar and not altar:IsNull() and altar:IsAlive() then
                    local convoId = quest:AddNewConversation(altar, false, false)
                    local hero = quest:GetHero()
                    quest:AddPersonToConversation(convoId, hero)
                    if quest:GetStateBool("AttackedByHero") then
                        quest:AddLineToConversation(convoId, "TEXT_QST_019_COE_NOT_WELCOME", altar, hero, false)
                    else
                        quest:AddLineToConversation(convoId, "TEXT_QST_019_COE_WELCOME_BACK", altar, hero, false)
                    end
                end
                quest:SetStateBool("WeaponWarningComplete", false)
            end
        else
            firstPass = false
        end

        if not quest:NewScriptFrame() then return end
    end
end
