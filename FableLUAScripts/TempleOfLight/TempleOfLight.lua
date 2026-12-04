-- V_TempleOfLight quest script (ported from NScript::CV_TempleOfLightScript)

TempleOfLightState = TempleOfLightState or {
    DonationTotal                = 0,
    DonationThisVisit            = 0,
    DonationCounter              = 0,
    DonationInvalid              = false,
    DonationActive               = false,
    DisplayQuestInfo             = false,
    WeaponWarningComplete        = false,
    WeaponUnsheathed             = false,
    TempleIntroComplete          = false,
    InsideTemple                 = false,
    AttackedByHero               = false,
    AcolyteAttackMessageComplete = false,
    AllAcolytesEscaped           = false,
    MoralityInitial              = 0.0,
    MoralityCurrent              = 0.0,
    MoralityCumulative           = 0.0,
    QuestFinished                = false,
    QuestActivated               = false,
    QuestComplete                = false,
    ReceivedReward               = false,
    GivenCoolThing1              = false,
    GivenCoolThing2              = false,
    AwardWeapon                  = false,
    WatchAcolyteHitQueue         = {},
    WatchAcolyteDeathQueue       = {},
}

function Init(quest)
    local S = TempleOfLightState
    S.MoralityInitial              = 0.0
    S.DonationTotal                = 0
    S.MoralityCurrent              = 0.0
    S.DonationThisVisit            = 0
    S.MoralityCumulative           = 0.0
    S.DonationCounter              = 0
    S.DonationInvalid              = false
    S.DonationActive               = false
    S.DisplayQuestInfo             = false
    S.WeaponWarningComplete        = false
    S.WeaponUnsheathed             = false
    S.TempleIntroComplete          = false
    S.InsideTemple                 = false
    S.AttackedByHero               = false
    S.AcolyteAttackMessageComplete = false
    S.AllAcolytesEscaped           = false
    S.QuestFinished                = false
    S.QuestActivated               = false
    S.QuestComplete                = false
    S.ReceivedReward               = false
    S.GivenCoolThing1              = false
    S.GivenCoolThing2              = false
    S.AwardWeapon                  = false
    S.WatchAcolyteHitQueue         = {}
    S.WatchAcolyteDeathQueue       = {}
end

function OnPersist(quest, context)
    local S = TempleOfLightState
    S.DonationTotal                = quest:PersistTransferInt(context, "DonationTotal", S.DonationTotal)
    S.DonationThisVisit            = quest:PersistTransferInt(context, "DonationThisVisit", S.DonationThisVisit)
    S.DonationCounter              = quest:PersistTransferInt(context, "DonationCounter", S.DonationCounter)
    S.DonationInvalid              = quest:PersistTransferBool(context, "DonationInvalid", S.DonationInvalid)
    S.DonationActive               = quest:PersistTransferBool(context, "DonationActive", S.DonationActive)
    S.DisplayQuestInfo             = quest:PersistTransferBool(context, "DisplayQuestInfo", S.DisplayQuestInfo)
    S.WeaponWarningComplete        = quest:PersistTransferBool(context, "WeaponWarningComplete", S.WeaponWarningComplete)
    S.WeaponUnsheathed             = quest:PersistTransferBool(context, "WeaponUnsheathed", S.WeaponUnsheathed)
    S.TempleIntroComplete          = quest:PersistTransferBool(context, "TempleIntroComplete", S.TempleIntroComplete)
    S.InsideTemple                 = quest:PersistTransferBool(context, "InsideTemple", S.InsideTemple)
    S.AttackedByHero               = quest:PersistTransferBool(context, "AttackedByHero", S.AttackedByHero)
    S.AcolyteAttackMessageComplete = quest:PersistTransferBool(context, "AcolyteAttackMessageComplete", S.AcolyteAttackMessageComplete)
    S.AllAcolytesEscaped           = quest:PersistTransferBool(context, "AllAcolytesEscaped", S.AllAcolytesEscaped)
    S.MoralityInitial              = quest:PersistTransferFloat(context, "MoralityInitial", S.MoralityInitial)
    S.MoralityCurrent              = quest:PersistTransferFloat(context, "MoralityCurrent", S.MoralityCurrent)
    S.MoralityCumulative           = quest:PersistTransferFloat(context, "MoralityCumulative", S.MoralityCumulative)
    S.QuestFinished                = quest:PersistTransferBool(context, "QuestFinished", S.QuestFinished)
    S.QuestActivated               = quest:PersistTransferBool(context, "QuestActivated", S.QuestActivated)
    S.QuestComplete                = quest:PersistTransferBool(context, "QuestComplete", S.QuestComplete)
    S.ReceivedReward               = quest:PersistTransferBool(context, "ReceivedReward", S.ReceivedReward)
    S.GivenCoolThing1              = quest:PersistTransferBool(context, "GivenCoolThing1", S.GivenCoolThing1)
    S.GivenCoolThing2              = quest:PersistTransferBool(context, "GivenCoolThing2", S.GivenCoolThing2)
    S.AwardWeapon                  = quest:PersistTransferBool(context, "AwardWeapon", S.AwardWeapon)
end

function WatchForAcolyteExit(quest)
    local S = TempleOfLightState
    while not S.AttackedByHero do
        if not quest:NewScriptFrame() then return end
    end

    local acolytes = quest:GetAllThingsWithScriptName("TOL_AcolyteGood")
    while true do
        local allDead = true
        for _, acolyte in ipairs(acolytes) do
            if acolyte and not acolyte:IsNull() and acolyte:IsAlive() then
                allDead = false
                break
            end
        end
        if allDead then
            S.AllAcolytesEscaped = true
            return
        end
        if not quest:NewScriptFrame() then return end
    end
end

function WatchForTermination(quest)
    while not TempleOfLightState.QuestFinished do
        if not quest:NewScriptFrame() then return end
    end
    quest:DeactivateQuestLater("V_TempleOfLight_Activate", 0)
    quest:DeactivateQuestLater(quest:GetActiveQuestName(), 0)
end

function WatchForWeaponUnsheathed(quest)
    local S = TempleOfLightState
    local altar = quest:GetThingWithScriptName("M_SoundAltar")

    while quest:NewScriptFrame() do
        local wielding = quest:IsPlayerWieldingWeapon()
        if S.InsideTemple and wielding and not S.WeaponUnsheathed then
            S.WeaponUnsheathed = true
            if not S.WeaponWarningComplete and S.TempleIntroComplete then
                if altar and not altar:IsNull() and altar:IsAlive() then
                    local hero = quest:GetHero()
                    local cid = quest:AddNewConversation(altar, false, false)
                    quest:AddPersonToConversation(cid, hero)
                    quest:AddLineToConversation(cid, "TEXT_QST_064_WEAPON_01", altar, hero, false)
                end
                S.WeaponWarningComplete = true
            end
        elseif not wielding and S.WeaponUnsheathed then
            S.WeaponUnsheathed = false
        end
    end
end

function WatchForQuestInfoDisplayConditions(quest)
    while quest:NewScriptFrame() do
        -- Preserved as in native CV_TempleOfLightScript::WatchForQuestInfoDisplayConditions
    end
end

function WatchForLeaving(quest)
    while quest:NewScriptFrame() do
        quest:MsgOnRegionLoaded()
    end
end

local function EndMission(quest)
    while not TempleOfLightState.QuestComplete do
        if not quest:NewScriptFrame() then return end
    end

    while quest:IsRegionLoaded("Witchwood3") do
        if not quest:NewScriptFrame() then return end
    end

    quest:DisplayQuestInfo(false)
    TempleOfLightState.QuestFinished = true
end

function DoMission(quest)
    while not quest:IsRegionLoaded("Witchwood3") do
        if not quest:NewScriptFrame() then return end
    end

    quest:CreateThread("WatchForLeaving")
    quest:DisplayQuestInfo(false)
    if not quest:NewScriptFrame() then return end
    EndMission(quest)
end

function WatchForInsideTemple(quest)
    local S = TempleOfLightState
    while quest:NewScriptFrame() do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and hero:IsAlive() then
            local building = quest:EntityGetStandingInsideBuilding(hero)
            if building and not building:IsNull() and building:GetDefName() == "BUILDING_CHAPEL_GOOD" then
                if not S.InsideTemple then
                    S.InsideTemple = true
                end
            elseif (not building or building:IsNull()) and S.InsideTemple then
                S.InsideTemple = false
            end
        end
    end
end

function WatchForDonationConditions(quest)
    local S = TempleOfLightState
    while quest:NewScriptFrame() do
        if quest:GetBettingAccept() and not S.DonationActive then
            S.DonationActive = true
        end
    end
end

function WatchForAcolyteHit(quest)
    local S = TempleOfLightState
    local acolyte = table.remove(S.WatchAcolyteHitQueue, 1)
    if not acolyte or acolyte:IsNull() then return end
    if not quest:NewScriptFrame() then return end

    local altar = quest:GetThingWithScriptName("M_SoundAltar")
    S.AcolyteAttackMessageComplete = false

    while quest:NewScriptFrame() do
        if acolyte:IsNull() or not acolyte:IsAlive() then return end
        local hit = acolyte:MsgIsHitBy("SCRIPT_NAME_HERO")
                 or acolyte:MsgIsHitByAnyAggressiveSpecialAbilityFrom("SCRIPT_NAME_HERO")
        if hit then
            S.AttackedByHero = true
            if not S.AcolyteAttackMessageComplete and altar and not altar:IsNull() and altar:IsAlive() then
                local hero = quest:GetHero()
                local cid = quest:AddNewConversation(altar, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, "TEXT_QST_064_WEAPON_02", altar, hero, false)
                S.AcolyteAttackMessageComplete = true
            end
        end
    end
end

function WatchForAcolyteDeath(quest)
    local S = TempleOfLightState
    local moi = table.remove(S.WatchAcolyteDeathQueue, 1)
    if not moi or moi:IsNull() then return end
    if not quest:NewScriptFrame() then return end

    while moi:IsAlive() do
        if moi:MsgIsKilledBy("") then
            return
        end
        local hit = moi:MsgIsHitBy("SCRIPT_NAME_HERO")
                 or moi:MsgIsHitByAnyAggressiveSpecialAbilityFrom("SCRIPT_NAME_HERO")
        if hit and quest:GetHealth(moi) < 0.0001 then
            return
        end
        if not quest:NewScriptFrame() then return end
    end
end

function Main(quest)
    quest:AddEntityBinding("TOL_AcolyteGood", "TempleOfLight/Entities/TOL_AcolyteGood")
    quest:AddEntityBinding("TOL_AltarGood",   "TempleOfLight/Entities/TOL_AltarGood")
    quest:FinalizeEntityBindings()

    while true do
        local loaded = quest:MsgOnRegionLoaded()
        if (type(loaded) == "string" and loaded ~= "" and string.find(loaded, "Witchwood", 1, true))
           or quest:IsRegionLoaded("Witchwood1")
           or quest:IsRegionLoaded("Witchwood2")
           or quest:IsRegionLoaded("Witchwood3")
           or quest:IsRegionLoaded("Witchwood4") then
            break
        end
        if not quest:NewScriptFrame() then return end
    end

    quest:CreateThread("WatchForAcolyteExit")
    quest:CreateThread("WatchForTermination")
    quest:CreateThread("WatchForWeaponUnsheathed")
    quest:CreateThread("WatchForQuestInfoDisplayConditions")
    quest:CreateThread("DoMission")

    local S = TempleOfLightState
    if not S.QuestActivated then
        quest:ActivateQuest("V_TempleOfLight_Activate")
        quest:HeroReceiveMessageFromGuildMaster("TEXT_QST_064_GM_INTRO", "", true, true)
        S.QuestActivated = true
    end

    quest:CreateThread("WatchForInsideTemple")
    quest:CreateThread("WatchForDonationConditions")

    local firstPass = true
    while true do
        local loaded = quest:MsgOnRegionLoaded()
        if (type(loaded) == "string" and loaded == "Witchwood3")
           or (firstPass and quest:IsRegionLoaded("Witchwood3")) then
            firstPass = false
            while not S.InsideTemple do
                if not quest:NewScriptFrame() then return end
            end

            local altar = quest:GetThingWithScriptName("M_SoundAltar")
            if altar and not altar:IsNull() and altar:IsAlive() then
                quest:MiniMapAddMarker(altar, "HUD_ORB_QUEST_VIGNETTE")
            end

            if S.TempleIntroComplete then
                if altar and not altar:IsNull() and altar:IsAlive() then
                    local hero = quest:GetHero()
                    local cid = quest:AddNewConversation(altar, false, false)
                    quest:AddPersonToConversation(cid, hero)
                    if S.AttackedByHero then
                        quest:AddLineToConversation(cid, "TEXT_QST_064_TOL_NOT_WELCOME", altar, hero, false)
                    else
                        quest:AddLineToConversation(cid, "TEXT_QST_064_TOL_WELCOME_BACK", altar, hero, false)
                    end
                end
                S.WeaponWarningComplete = false
            else
                if altar and not altar:IsNull() and altar:IsAlive() then
                    local hero = quest:GetHero()
                    local cid = quest:AddNewConversation(altar, false, false)
                    quest:AddPersonToConversation(cid, hero)
                    quest:AddLineToConversation(cid, "TEXT_QST_064_TOL_INTRO_10", altar, hero, false)
                    quest:AddLineToConversation(cid, "TEXT_QST_064_TOL_INTRO_20", altar, hero, false)
                    quest:AddLineToConversation(cid, "TEXT_QST_064_TOL_INTRO_30", altar, hero, false)
                    while quest:IsConversationActive(cid) do
                        if not quest:NewScriptFrame() then return end
                    end
                end
                S.TempleIntroComplete = true
                local activeQuest = quest:GetActiveQuestName()
                quest:GiveHeroQuestCardDirectly("OBJECT_QUEST_CARD_TEMPLE_OF_LIGHT", activeQuest, true)
                quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_TEMPLE_OF_LIGHT_OBJECTIVE_01", "", "")
                S.MoralityInitial = quest:GetHeroMorality()
            end
        else
            firstPass = false
        end

        if not quest:NewScriptFrame() then return end
    end
end
