-- MayorsInvitation quest script (ported from NScript::CV_MayorsInvitationScript)

MayorsInvitationState = MayorsInvitationState or {
    MissionSucceeded             = false,
    MissionFailed                = false,
    HeroAbortedQuest             = false,
    SecretsLearned               = 0,
    MonitorThunderHeroDuelRunning = false,
    WhichQuest                   = 0,
    HeroLearnedSecret            = false,
    HeroHasDefeatedThunder       = false,
    HeroHasLostToThunder         = false,
    HeroReturnedFromParanoidQuest = false,
    QuestCardGiven               = false,
    ParanoidMonitorStarted       = false,
}

function MayorsInvitationState.GetQuestName(quest)
    local name = quest:GetActiveQuestName()
    if not name or name == "" then
        return "V_MayorsInvitation"
    end
    return name
end

function Init(quest)
    local S = MayorsInvitationState
    S.MissionSucceeded              = false
    S.MissionFailed                 = false
    S.HeroAbortedQuest              = false
    S.SecretsLearned                = 0
    S.MonitorThunderHeroDuelRunning = false
    S.WhichQuest                    = 0
    S.HeroLearnedSecret             = false
    S.HeroHasDefeatedThunder        = false
    S.HeroHasLostToThunder          = false
    S.HeroReturnedFromParanoidQuest = false
    S.QuestCardGiven                = false
    S.ParanoidMonitorStarted        = false
end

function OnPersist(quest, context)
    local S = MayorsInvitationState
    S.WhichQuest                    = quest:PersistTransferInt(context,  "WhichQuest",                    S.WhichQuest)
    S.SecretsLearned                = quest:PersistTransferInt(context,  "SecretsLearned",                S.SecretsLearned)
    S.HeroLearnedSecret             = quest:PersistTransferBool(context, "HeroLearnedSecret",             S.HeroLearnedSecret)
    S.HeroHasDefeatedThunder        = quest:PersistTransferBool(context, "HeroHasDefeatedThunder",        S.HeroHasDefeatedThunder)
    S.HeroHasLostToThunder          = quest:PersistTransferBool(context, "HeroHasLostToThunder",          S.HeroHasLostToThunder)
    S.HeroReturnedFromParanoidQuest = quest:PersistTransferBool(context, "HeroReturnedFromParanoidQuest", S.HeroReturnedFromParanoidQuest)
end

function MonitorParanoidQuest(quest)
    local S = MayorsInvitationState
    if S.ParanoidMonitorStarted then return end
    S.ParanoidMonitorStarted = true

    quest:ActivateQuest("V_ParanoidWhispers")
    while not quest:MsgOnQuestCompleted("V_ParanoidWhispers") do
        if not quest:NewScriptFrame() then return end
    end
end

function MonitorThunderHeroDuel(quest)
    local S = MayorsInvitationState
    if S.MonitorThunderHeroDuelRunning then return end
    S.MonitorThunderHeroDuelRunning = true

    local activeQuest = S.GetQuestName(quest)
    if not quest:GetMasterGameState("KilledThunder") then
        quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_MAYORS_INVITATION_OBJECTIVE_07", "BowerstoneJail", "")
    end

    if not quest:IsQuestActive("V_HeroDuel") and not quest:IsQuestCompleted("V_HeroDuel") then
        quest:ActivateQuest("V_HeroDuel")
    end

    while not quest:GetMasterGameState("DefeatedThunder")
      and not quest:GetMasterGameState("LostToThunder") do
        if not quest:NewScriptFrame() then return end

        if quest:GetMasterGameState("KilledThunder") then
            S.HeroHasDefeatedThunder = true
            if quest:IsQuestActive("V_HeroDuel") then
                quest:DeactivateQuest("V_HeroDuel", 0)
            end
            return
        end
    end

    if quest:GetMasterGameState("DefeatedThunder") then
        S.HeroHasDefeatedThunder = true
    else
        S.HeroHasLostToThunder = true
    end
end

function WatchExposeMayorProgress(quest)
    local S = MayorsInvitationState
    while not quest:GetMasterGameState("StruckDealWithLadyGrey") do
        if not quest:NewScriptFrame() then return end
    end

    if not S.QuestCardGiven then
        local activeQuest = S.GetQuestName(quest)
        quest:GiveHeroQuestCardDirectly("OBJECT_QUEST_CARD_MAYORS_INVITATION", activeQuest, false)
        if quest:GetMasterGameState("KilledThunder") then
            quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_MAYORS_INVITATION_OBJECTIVE_09", "", "")
        else
            quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_MAYORS_INVITATION_OBJECTIVE_07", "", "")
            quest:CreateThread("MonitorThunderHeroDuel")
        end
        S.QuestCardGiven = true
    end
end

function WatchForTermination(quest)
    local S = MayorsInvitationState
    while not S.HeroAbortedQuest and not S.MissionFailed and not S.MissionSucceeded do
        if not quest:NewScriptFrame() then return end
    end

    local activeQuest = S.GetQuestName(quest)
    local theLady     = quest:GetThingWithScriptName("LadyGrey")

    if S.HeroAbortedQuest or S.MissionFailed then
        quest:DeactivateQuestLater("V_ExposeMayor", 0)
        if theLady and not theLady:IsNull() then
            quest:ClearThingHasInformation(theLady)
            quest:MiniMapRemoveMarker(theLady)
        end
    else
        quest:SetQuestAsCompleted(activeQuest, false, false, false)
        if theLady and not theLady:IsNull() then
            quest:ClearThingHasInformation(theLady)
            quest:MiniMapRemoveMarker(theLady)
            quest:EntitySetAsMarryable(theLady, true)
            quest:EntityForceMarriageToHero(theLady, false)
        end
        quest:SetMasterGameState("HeroMarriedLadyGrey", true)
        if not quest:NewScriptFrame() then return end
        quest:ActivateQuest("LadyGreyWifeManager")
    end

    local nicerLady = quest:GetThingWithScriptName("WiseVillager")
    if nicerLady and not nicerLady:IsNull() then
        quest:ClearThingHasInformation(nicerLady)
    end
    quest:DeactivateQuestLater(activeQuest, 0)
end

function DoMission(quest)
    local S = MayorsInvitationState
    quest:ActivateQuest("V_ExposeMayor")

    while not quest:IsLevelLoaded("BowerstonePosh") do
        if not quest:NewScriptFrame() then return end
    end

    local ladyGrey = quest:GetThingWithScriptName("LadyGrey")
    if not ladyGrey or ladyGrey:IsNull() or not ladyGrey:IsAlive() then
        local spawnPt = quest:GetThingWithScriptName("MK_MI_LADY1")
        if spawnPt and not spawnPt:IsNull() then
            quest:CreateCreature("CREATURE_LADY_GREY", spawnPt:GetPos(), "LadyGrey")
        end
    end

    local frontDoor = quest:GetThingWithScriptName("GreyHouseFrontDoor")
    if frontDoor and not frontDoor:IsNull() then
        quest:SetThingAsUsable(frontDoor, false)
    end

    if not quest:NewScriptFrame() then return end

    if not S.MissionFailed then
        while not S.MissionSucceeded do
            if not quest:NewScriptFrame() then return end
        end
        frontDoor = quest:GetThingWithScriptName("GreyHouseFrontDoor")
        if frontDoor and not frontDoor:IsNull() then
            quest:SetThingAsUsable(frontDoor, true)
        end
    end
end

function Main(quest)
    local S = MayorsInvitationState

    if S.WhichQuest == 5 and not S.HeroHasDefeatedThunder and not S.HeroHasLostToThunder then
        quest:CreateThread("MonitorThunderHeroDuel")
    end

    quest:AddEntityBinding("LadyGrey",      "MayorsInvitation/Entities/LadyGrey")
    quest:AddEntityBinding("WiseVillager",  "MayorsInvitation/Entities/WiseVillager")
    quest:AddEntityBinding("MI_InfoKeeper", "MayorsInvitation/Entities/MI_InfoKeeper")
    quest:FinalizeEntityBindings()

    quest:CreateThread("WatchForTermination")
    quest:CreateThread("WatchExposeMayorProgress")
    quest:CreateThread("DoMission")
end
