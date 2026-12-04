-- ExposeMayor quest script (ported from NScript::CV_ExposeMayorScript)

local GROUP_SELECT_NONE          = 0
local SCRIPT_AI_PRIORITY_HIGHEST = 5

ExposeMayorPath = {
    PATH_NONE      = 0,
    PATH_EXPOSED   = 1,
    PATH_BARGAINED = 2,
    PATH_MAX       = 3,
}

ExposeMayorStage = {
    STAGE_NONE          = 0,
    STAGE_TWO           = 1,
    STAGE_THREE         = 2,
    STAGE_FOUR          = 3,
    STAGE_FIVE          = 4,
    STAGE_PATH_COMPLETE = 5,
    STAGE_MAX           = 6,
}

ExposeMayorConstants = {
    Evidence                = "OBJECT_GREY_SISTER_DYING_LETTER",
    MaxFlashDistFromStables = 7.5,
}

ExposeMayorState = ExposeMayorState or {
    Path                           = ExposeMayorPath.PATH_NONE,
    StageNumber                    = ExposeMayorStage.STAGE_NONE,
    HeroFlashedLightsCorrectly     = false,
    PrisonerTalkedAboutLamp        = false,
    ResetLamp                      = false,
    SaidYesToBecomeMayor           = false,
    QuestCardGiven                 = false,
    MayorExposeGhostCutscenePlayed = false,

    ActorSuspicious = nil,
    ActorSheriff    = nil,
    ActorRhodri     = nil,
}

function ExposeMayorState.GetQuestName(quest)
    local name = quest:GetActiveQuestName()
    if not name or name == "" then
        return "V_ExposeMayor"
    end
    return name
end

function ExposeMayorState.PlayCutscene(quest, cutsceneDef, startMovie, arg1)
    local S    = ExposeMayorState
    local hero = quest:GetHero()

    local hasHero = false
    if hero and not hero:IsNull() then
        while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not quest:NewScriptFrame() then return end
        end
        hasHero = true
    end

    local csargs = {}
    if arg1 and arg1 ~= "" and string.upper(arg1) ~= "NULL" then
        csargs["$ARG1"] = arg1
    end

    local pris   = quest:GetThingWithScriptName("EM_SuspiciousVillager")
    local sher   = quest:GetThingWithScriptName("EM_Sheriff")
    local rhodri = quest:GetThingWithScriptName("EM_Rhodri")

    local actors = {}
    if hero   and not hero:IsNull()                      then actors.HERO   = hero   end
    if pris   and not pris:IsNull()   and pris:IsAlive()   then actors.PRIS   = pris   end
    if sher   and not sher:IsNull()   and sher:IsAlive()   then actors.SHER   = sher   end
    if rhodri and not rhodri:IsNull() and rhodri:IsAlive() then actors.RHODRI = rhodri end

    if startMovie then
        quest:StartMovieSequence()
        quest:PauseAllNonScriptedEntities(true)
    end

    quest:FixMovieSequenceCamera(true)
    quest:PlayCutscene(cutsceneDef, actors, {}, csargs, true)
    quest:FixMovieSequenceCamera(false)

    if startMovie then
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
    end

    if hasHero and hero and not hero:IsNull() then
        hero:ReleaseControl()
    end
end

function Init(quest)
    local S = ExposeMayorState
    S.Path                           = ExposeMayorPath.PATH_NONE
    S.StageNumber                    = ExposeMayorStage.STAGE_NONE
    S.HeroFlashedLightsCorrectly     = false
    S.PrisonerTalkedAboutLamp        = false
    S.ResetLamp                      = false
    S.SaidYesToBecomeMayor           = false
    S.QuestCardGiven                 = false
    S.MayorExposeGhostCutscenePlayed = false
    S.ActorSuspicious                = nil
    S.ActorSheriff                   = nil
    S.ActorRhodri                    = nil
end

function OnPersist(quest, context)
    local S = ExposeMayorState
    S.PrisonerTalkedAboutLamp        = quest:PersistTransferBool(context, "PrisonerTalkedAboutLamp",        S.PrisonerTalkedAboutLamp)
    S.HeroFlashedLightsCorrectly     = quest:PersistTransferBool(context, "HeroFlashedLightsCorrectly",     S.HeroFlashedLightsCorrectly)
    S.QuestCardGiven                 = quest:PersistTransferBool(context, "QuestCardGiven",                 S.QuestCardGiven)
    S.MayorExposeGhostCutscenePlayed = quest:PersistTransferBool(context, "MayorExposeGhostCutscenePlayed", S.MayorExposeGhostCutscenePlayed)
    S.StageNumber                    = quest:PersistTransferInt(context,  "StageNumber",                    S.StageNumber)
    S.Path                           = quest:PersistTransferInt(context,  "Path",                           S.Path)
end

local function GossipSetup(quest)
    local rumours = {
        { category = "ExposedMayor",               text = "TEXT_AI_GOSSIP_MAYOR_EXPOSED" },
        { category = "ExposedMayorNotBecomeMayor", text = "TEXT_AI_GOSSIP_MAYOR_EXPOSED_NOT_BECOME" },
        { category = "BribedMayor",                text = "TEXT_AI_GOSSIP_MAYOR_BRIBED" },
    }
    for _, r in ipairs(rumours) do
        quest:AddRumourCategory(r.category)
        quest:AddNewRumourToCategory(r.category, r.text)
        quest:AddGossipVillage(r.category, "VILLAGE_BOWERSTONE_POSH")
        quest:AddGossipFactionToCategory(r.category, "FACTION_VILLAGERS")
    end
end

function PreventConflictWithTCE(quest)
    while true do
        if quest:IsQuestActive("Q_TraderConflictEvil") then
            quest:DeactivateQuest("V_ExposeMayorRhodri", 0)
            while quest:IsQuestActive("Q_TraderConflictEvil") do
                if not quest:NewScriptFrame() then return end
            end
            quest:ActivateQuest("V_ExposeMayorRhodri")
        end
        if not quest:NewScriptFrame() then return end
    end
end

function CheckLampSlot(quest)
    local S       = ExposeMayorState
    local maxDist = ExposeMayorConstants.MaxFlashDistFromStables
    local marker  = quest:GetThingWithScriptName("EM_FlashLightPoint")
    local inRange = false

    while not S.HeroFlashedLightsCorrectly and quest:IsLevelLoaded("HauntedHouse") do
        if not quest:NewScriptFrame() then break end
        local hero = quest:GetHero()
        marker = quest:GetThingWithScriptName("EM_FlashLightPoint")
        if hero and not hero:IsNull() and marker and not marker:IsNull() then
            if inRange and quest:IsDistanceBetweenThingsOver(hero, marker, maxDist) then
                quest:SetPreferredQuickAccessItem("OBJECT_HAND_LAMP", 2, -1)
                inRange = false
            elseif not inRange and quest:IsDistanceBetweenThingsUnder(hero, marker, maxDist) then
                quest:SetPreferredQuickAccessItem("OBJECT_HAND_LAMP", 2, 1000000)
                inRange = true
            end
        end
    end

    quest:SetPreferredQuickAccessItem("OBJECT_HAND_LAMP", 2, -1)
end

function HeroFlashesLamp(quest)
    local S         = ExposeMayorState
    local maxDist   = ExposeMayorConstants.MaxFlashDistFromStables
    local timesLeft = 5
    local timer     = quest:RegisterTimer()

    while timesLeft > 0 do
        quest:SetTimer(timer, 3)
        local wasLit  = quest:IsHeroHandLampLit()
        local toggled = false

        while quest:GetTimer(timer) > 0 do
            local isLit = quest:IsHeroHandLampLit()
            if (wasLit and not isLit) or (not wasLit and isLit) then
                timesLeft = timesLeft - 1
                toggled   = true
                break
            end
            if not quest:NewScriptFrame() then
                quest:DeregisterTimer(timer)
                return
            end
        end

        if not toggled then
            S.ResetLamp = true
            quest:DeregisterTimer(timer)
            return
        end
    end

    quest:DeregisterTimer(timer)

    local hero   = quest:GetHero()
    local target = quest:GetThingWithScriptName("EM_FlashLightPoint")
    if hero and not hero:IsNull() and target and not target:IsNull()
       and quest:IsDistanceBetweenThingsUnder(hero, target, maxDist) then
        S.HeroFlashedLightsCorrectly = true
    else
        S.ResetLamp = true
    end
end

local function PhaseOne(quest)
    local S = ExposeMayorState
    while S.StageNumber == ExposeMayorStage.STAGE_NONE do
        if not quest:NewScriptFrame() then return false end
    end
    return true
end

local function PhaseTwo(quest)
    local S = ExposeMayorState
    local prisoner = quest:GetThingWithScriptName("EM_SuspiciousVillager")
    if prisoner and not prisoner:IsNull() then
        quest:SetThingPersistent(prisoner, true)
    end

    if not S.QuestCardGiven then
        local activeQuest = S.GetQuestName(quest)
        quest:GiveHeroQuestCardDirectly("OBJECT_QUEST_CARD_EXPOSE_MAYOR", activeQuest, false)
        quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_EXPOSE_MAYOR_OBJECTIVE_01", "BarrowFields", "")
        S.QuestCardGiven = true
    end
end

local function PhaseThree(quest)
    local S = ExposeMayorState
    while not S.HeroFlashedLightsCorrectly do
        if not quest:NewScriptFrame() then return false end
    end

    if S.StageNumber == ExposeMayorStage.STAGE_THREE or S.StageNumber == ExposeMayorStage.STAGE_TWO then
        S.PlayCutscene(quest, "CS_MAYOREXPOSE_GHOSTAPPEAR", true, "NULL")
        local cellarDoor = quest:GetThingWithScriptName("HH_CellarDoor")
        if cellarDoor and not cellarDoor:IsNull() then
            quest:SetThingAsUsable(cellarDoor, true)
        end
        quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_EXPOSE_MAYOR_OBJECTIVE_03", "HauntedHouseCellar", "")
        S.StageNumber = ExposeMayorStage.STAGE_FOUR
    end
    return true
end

local function PhaseFour(quest)
    local S = ExposeMayorState
    if S.StageNumber ~= ExposeMayorStage.STAGE_FOUR then
        S.StageNumber = ExposeMayorStage.STAGE_FIVE
        return true
    end

    while not quest:IsLevelLoaded("HauntedHouseCellar") do
        if not quest:NewScriptFrame() then return false end
    end

    if not S.MayorExposeGhostCutscenePlayed then
        S.PlayCutscene(quest, "CS_MAYOREXPOSE_GHOST", true, "NULL")
        S.MayorExposeGhostCutscenePlayed = true
    end

    local activeQuest = S.GetQuestName(quest)
    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_EXPOSE_MAYOR_OBJECTIVE_04", "HauntedHouseCellar", "")

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsObjectInThingsPossession(ExposeMayorConstants.Evidence, hero) then
            break
        end
        if not quest:NewScriptFrame() then return false end
    end

    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)

    if quest:GetMasterGameState("HeroMarriedLadyGrey") then
        S.PlayCutscene(quest, "CS_MAYOREXPOSE_GREYMARRIED", false, "NULL")
        quest:TakeObjectFromHero(ExposeMayorConstants.Evidence)
        quest:RemoveQuestCardFromHero(activeQuest)
        S.Path = ExposeMayorPath.PATH_BARGAINED
    else
        S.PlayCutscene(quest, "CS_MAYOREXPOSE_GREYCHOICE", false, "NULL")
        local ans = quest:GiveHeroYesNoQuestion(
            "TEXT_QST_B18_LADYGREY_QUESTION",
            "TEXT_OBJECT_HERO_ANSWER_YES",
            "TEXT_OBJECT_HERO_ANSWER_NO",
            ""
        )
        if ans == 1 then
            if quest:GetMasterGameState("KilledThunder") or quest:GetMasterGameState("DefeatedThunder") then
                S.PlayCutscene(quest, "CS_MAYOREXPOSE_GREYAGREE_THUNDERDEAD", false, "NULL")
            else
                S.PlayCutscene(quest, "CS_MAYOREXPOSE_GREYAGREE", false, "NULL")
            end
            quest:TakeObjectFromHero(ExposeMayorConstants.Evidence)
            S.Path = ExposeMayorPath.PATH_BARGAINED
        else
            S.PlayCutscene(quest, "CS_MAYOREXPOSE_GREYREFUSE", false, "NULL")
            S.Path = ExposeMayorPath.PATH_EXPOSED
        end
    end

    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    S.StageNumber = ExposeMayorStage.STAGE_FIVE
    return true
end

local function PhaseFive(quest)
    local S           = ExposeMayorState
    local activeQuest = S.GetQuestName(quest)

    if S.Path == ExposeMayorPath.PATH_EXPOSED then
        quest:DeactivateQuest("V_ParanoidWhispers", 0)
        quest:DeactivateQuestLater("V_MayorsInvitation", 0)
        quest:DeactivateQuestLater("V_HeroDuel", 0)
        quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_EXPOSE_MAYOR_OBJECTIVE_05", "BowerstonePosh", "")

        while not quest:IsLevelLoaded("BowerstonePosh") do
            if not quest:NewScriptFrame() then return false end
        end

        local lady = quest:GetThingWithScriptName("LadyGrey")
        if lady and not lady:IsNull() then
            quest:RemoveThing(lady, false, true)
        end
        quest:SetMasterGameState("HeroExposedLadyGrey", true)

    elseif S.Path == ExposeMayorPath.PATH_BARGAINED then
        quest:DeactivateQuest("V_ParanoidWhispers", 0)
        quest:SetMasterGameState("StruckDealWithLadyGrey", true)
        quest:RemoveQuestCardFromHero(activeQuest)
    else
        quest:AddScreenMessage("Player got to stage three without choosing a path!", GROUP_SELECT_NONE)
    end
    return true
end

local function EndMission(quest)
    local S           = ExposeMayorState
    local activeQuest = S.GetQuestName(quest)
    local frontDoor   = quest:GetThingWithScriptName("GreyHouseFrontDoor")

    if S.Path == ExposeMayorPath.PATH_EXPOSED then
        if S.SaidYesToBecomeMayor then
            S.PlayCutscene(quest, "CS_MAYOREXPOSE_BECOMEMAYOR", true, "NULL")
            quest:SetCategoryActivity("ExposedMayor", true)
            if frontDoor and not frontDoor:IsNull() then
                quest:SetThingAsUsable(frontDoor, true)
            end
        else
            quest:SetCategoryActivity("ExposedMayorNotBecomeMayor", true)
        end
        quest:SetQuestAsCompleted(activeQuest, false, false, false)
    else
        while not quest:GetMasterGameState("HeroMarriedLadyGrey") do
            if not quest:NewScriptFrame() then return end
        end
        quest:SetCategoryActivity("BribedMayor", true)
    end

    local nicerLady = quest:GetThingWithScriptName("WiseVillager")
    if nicerLady and not nicerLady:IsNull() then
        quest:ClearThingHasInformation(nicerLady)
    end
    quest:DeactivateQuestLater(activeQuest, 0)

    if S.Path == ExposeMayorPath.PATH_EXPOSED then
        quest:FadeScreenIn()
    end
end

function DoMission(quest)
    local S = ExposeMayorState

    if S.StageNumber == ExposeMayorStage.STAGE_NONE then
        while not quest:IsLevelLoaded("BowerstonePosh") do
            if not quest:NewScriptFrame() then return end
        end
        if not PhaseOne(quest) then return end
        if not quest:NewScriptFrame() then return end
    end

    PhaseTwo(quest)
    if not quest:NewScriptFrame() then return end

    if not PhaseThree(quest) then return end
    if not quest:NewScriptFrame() then return end

    if not PhaseFour(quest) then return end
    if not quest:NewScriptFrame() then return end

    if not PhaseFive(quest) then return end
    if not quest:NewScriptFrame() then return end

    while S.StageNumber ~= ExposeMayorStage.STAGE_PATH_COMPLETE do
        if not quest:NewScriptFrame() then return end
    end

    EndMission(quest)
end

function Main(quest)
    quest:AddEntityBinding("EM_SuspiciousVillager", "ExposeMayor/Entities/EM_SuspiciousVillager")
    quest:AddEntityBinding("EM_Sheriff",            "ExposeMayor/Entities/EM_Sheriff")
    quest:AddEntityBinding("EM_FlashLightPoint",    "ExposeMayor/Entities/EM_FlashLightPoint")
    quest:AddEntityBinding("EM_Rhodri",             "ExposeMayor/Entities/EM_Rhodri")
    quest:AddEntityBinding("HH_CellarDoor",         "ExposeMayor/Entities/HH_CellarDoor")
    quest:FinalizeEntityBindings()

    quest:ActivateQuest("V_ExposeMayorRhodri")
    quest:CreateThread("DoMission")
    quest:CreateThread("PreventConflictWithTCE")
    GossipSetup(quest)
end
