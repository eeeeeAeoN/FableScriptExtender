-- PrisonEscapeRescueMother.lua
-- Main quest script for Q_PrisonEscapeRescueMother
-- Ported from NScript::CQ_PrisonEscapeRescueMotherScript

local SCRIPT_AI_PRIORITY_HIGHEST      = 5
local ENTITY_MOVE_WALK                = 0
local HERO_ABILITY_HEAL_LIFE          = 14
local PRISON_ESCAPE_MOTHER_XP         = 40000

local TITLE_LHTS_TAG = {
    [0]  = "_NONE",
    [1]  = "_REAPER",
    [2]  = "_SHADOWHUNTER",
    [3]  = "_MALEFICUS",
    [4]  = "_DEATH",
    [5]  = "_ASSASSIN",
    [6]  = "_NECRO",
    [7]  = "_AVATAR",
    [8]  = "_PILGRIM",
    [9]  = "_LIBERATOR",
    [10] = "_PALADIN",
    [11] = "_DRUID",
    [12] = "_RANGER",
    [13] = "_RUNE",
    [14] = "_HOOD",
    [15] = "_GLADIATOR",
    [16] = "_SABRE",
    [17] = "_ARROW",
    [18] = "_PIE",
    [19] = "_CHICKEN",
    [20] = "_ARSE",
}

PrisonEscapeRescueMotherState = PrisonEscapeRescueMotherState or {}

function PrisonEscapeRescueMotherState.Reset()
    local S = PrisonEscapeRescueMotherState
    S.CurrentTask                              = 0
    S.HeroAgreesToTask                         = false
    S.HeroHasFoundWeapons                      = false
    S.MotherCellDoorOpen                       = false
    S.MotherFollowing                          = false
    S.MotherDied                               = false
    S.WatchingHero                             = false
    S.PrisonCutsceneFinished                   = false
    S.RaceStarting                             = false
    S.YearsPassedInCell                        = 0
    S.PrisonerConversationIndex                = -1
    S.ConversationIndex                        = -1
    S.HeroEscapedCell                          = false
    S.AlarmSounded                             = false
    S.MotherRescuedFromPrisonAutoSaveCheckPoint = false
end

function PrisonEscapeRescueMotherState.GetQuestName(quest)
    local q = quest:GetActiveQuestName()
    if q and q ~= "" then return q end
    return "Q_PrisonEscapeRescueMother"
end

function PrisonEscapeRescueMotherState.HitByHero(me)
    if not me or me:IsNull() then return false end
    if me:MsgIsHitBy("SCRIPT_NAME_HERO") then return true end
    if me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
       and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE, "SCRIPT_NAME_HERO") then
        return true
    end
    return false
end

function PrisonEscapeRescueMotherState.MakePrisonerComment(quest, prisoner, suffix)
    local S = PrisonEscapeRescueMotherState
    if S.ConversationIndex >= 0 and quest:IsConversationActive(S.ConversationIndex) then
        return false
    end
    if not prisoner or prisoner:IsNull() or not prisoner:IsAlive() then
        return false
    end
    local cid = quest:AddNewConversation(prisoner, false, false)
    quest:AddLineToConversation(cid, "TEXT_QST_055_PRISONER_" .. suffix, prisoner, nil, false)
    S.ConversationIndex = cid
    return true
end

function Init(quest)
    PrisonEscapeRescueMotherState.Reset()
    local activeQuest = PrisonEscapeRescueMotherState.GetQuestName(quest)

    local regions = {
        "GraveyardSecretPassage_1",
        "KrakenChamber",
        "PrisonSecretPassage",
        "PrisonSecretPassageExterior",
        "PrisonTortureChamber",
        "PrisonCourtyard",
        "PrisonCells_1",
        "PrisonCells_2",
        "PrisonCells_3",
        "PrisonBarracks",
        "PrisonOffice",
    }
    for _, r in ipairs(regions) do
        quest:AddQuestRegion(activeQuest, r)
    end

    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NAKED",     1, 0, 0, false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NODAMAGE",  3, 0, 0, false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NOWEAPONS", 6, 0, 0, false, "", 0)

    quest:SetMasterGameState("MotherDodgingKraken", false)
    quest:SetMasterGameState("PrisonTorturedBefore", false)
    quest:SetMasterGameState("PrisonGameDoneBefore", false)

    quest:SetGuardsIgnoreCrimes(true)
    quest:ResetPlayerCreatureCombatMultiplier()
end

function OnPersist(quest, context)
    local S = PrisonEscapeRescueMotherState
    S.CurrentTask = quest:PersistTransferInt(context, "CurrentTask", S.CurrentTask)
    S.HeroHasFoundWeapons = quest:PersistTransferBool(context, "HeroHasFoundWeapons", S.HeroHasFoundWeapons)
    S.MotherRescuedFromPrisonAutoSaveCheckPoint = quest:PersistTransferBool(
        context,
        "MotherRescuedFromPrisonAutoSaveCheckPoint",
        S.MotherRescuedFromPrisonAutoSaveCheckPoint
    )
end

function PERM_PrisonLifeIntro(quest)
    local S = PrisonEscapeRescueMotherState
    if S.MotherRescuedFromPrisonAutoSaveCheckPoint then return end

    while not quest:IsLevelLoaded("PrisonCells_1") do
        if not quest:NewScriptFrame() then return end
    end

    quest:KickOffQuestStartScreen(S.GetQuestName(quest), false, true)
    if S.CurrentTask == 0 then
        quest:ConfiscateAllHeroItems()
        quest:ConfiscateAllHeroWeapons()
        quest:SetHeroWillAsUsable(false)
        quest:RemoveHeroHairstyle()
        S.CurrentTask = 1
        quest:AutoSaveCheckPoint()
    else
        quest:SetHeroWillAsUsable(false)
    end
    quest:FadeScreenIn()

    local guard    = quest:GetThingWithScriptName("PrisonGuard")
    local prisoner = quest:GetThingWithScriptName("PrisonerAccomplice")
    local hero     = quest:GetHero()

    if guard and not guard:IsNull() and guard:IsAlive() then
        if hero and not hero:IsNull() then
            quest:EntitySetFacingAngleTowardsThing(guard, hero, false)
        end
        while not guard:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not guard:IsAlive() or not quest:NewScriptFrame() then break end
        end
    end
    if prisoner and not prisoner:IsNull() and prisoner:IsAlive() then
        while not prisoner:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not prisoner:IsAlive() or not quest:NewScriptFrame() then break end
        end
    end

    if guard and not guard:IsNull() and guard:IsAlive() then
        guard:PlayAnimation("ST_PISSING", false, false, true, false, false, true, false)

        if hero and not hero:IsNull() and prisoner and not prisoner:IsNull() and prisoner:IsAlive() then
            local c1 = quest:AddNewConversation(guard, false, false)
            quest:AddPersonToConversation(c1, hero)
            quest:AddPersonToConversation(c1, prisoner)
            quest:AddLineToConversation(c1, "TEXT_QST_055_PRISON_INTRO_01", guard, hero, false)
            quest:AddLineToConversation(c1, "TEXT_QST_055_PRISON_INTRO_02", guard, prisoner, false)
            quest:AddLineToConversation(c1, "TEXT_QST_055_PRISON_INTRO_03", prisoner, guard, false)
            quest:AddLineToConversation(c1, "TEXT_QST_055_PRISON_INTRO_04", guard, prisoner, false)
            if S.YearsPassedInCell == 0 then
                quest:AddLineToConversation(c1, "TEXT_QST_055_PRISON_INTRO_04_B", guard, prisoner, false)
            end
            while quest:IsConversationActive(c1) do
                if not quest:NewScriptFrame() then
                    guard:ReleaseControl()
                    if prisoner:IsAlive() then prisoner:ReleaseControl() end
                    return
                end
            end
        end

        local exitMarker = quest:GetThingWithScriptName("GuardPatrolExit")
        if exitMarker and not exitMarker:IsNull() and exitMarker:IsAlive() then
            guard:MoveToPosition(exitMarker:GetPos(), 2.0, ENTITY_MOVE_WALK)
        end
    end

    quest:Pause(5.0)

    if prisoner and not prisoner:IsNull() and prisoner:IsAlive() and hero and not hero:IsNull() then
        local c2 = quest:AddNewConversation(prisoner, false, false)
        S.PrisonerConversationIndex = c2
        quest:AddPersonToConversation(c2, hero)
        quest:AddLineToConversation(c2, "TEXT_QST_055_PRISON_INTRO_05", prisoner, hero, false)
        quest:AddLineToConversation(c2, "TEXT_QST_055_PRISON_INTRO_06", prisoner, hero, false)
        quest:AddLineToConversation(c2, "TEXT_QST_055_PRISON_INTRO_07", prisoner, hero, false)
        local titleTag = TITLE_LHTS_TAG[quest:GetHeroTitle()] or ""
        quest:AddLineToConversation(c2, "TEXT_QST_055_PRISON_INTRO_08" .. titleTag, prisoner, hero, false)
        if quest:GetMasterGameState("WhisperKilledByHero") then
            quest:AddLineToConversation(c2, "TEXT_QST_055_PRISON_INTRO_09_A", prisoner, hero, false)
        else
            quest:AddLineToConversation(c2, "TEXT_QST_055_PRISON_INTRO_09_B", prisoner, hero, false)
        end
        quest:AddLineToConversation(c2, "TEXT_QST_055_PRISON_INTRO_10", prisoner, hero, false)
        quest:AddLineToConversation(c2, "TEXT_QST_055_PRISON_INTRO_11", prisoner, hero, false)
        quest:AddLineToConversation(c2, "TEXT_QST_055_PRISON_INTRO_12", prisoner, hero, false)
        quest:AddLineToConversation(c2, "TEXT_QST_055_PRISON_INTRO_13", prisoner, hero, false)
        quest:AddLineToConversation(c2, "TEXT_QST_055_PRISON_INTRO_14", prisoner, hero, false)
        quest:AddLineToConversation(c2, "TEXT_QST_055_PRISON_INTRO_15", prisoner, hero, false)
        while quest:IsConversationActive(c2) do
            if not quest:NewScriptFrame() then
                if guard and not guard:IsNull() and guard:IsAlive() then guard:ReleaseControl() end
                prisoner:ReleaseControl()
                return
            end
        end
    end

    if guard and not guard:IsNull() and guard:IsAlive() then guard:ReleaseControl() end
    if prisoner and not prisoner:IsNull() and prisoner:IsAlive() then prisoner:ReleaseControl() end
    S.PrisonCutsceneFinished = true
end

local function ApplyYearAppearance(quest, year)
    if year == 0 then
        quest:RemoveHeroHairstyle()
    elseif year == 1 then
        quest:ChangeHeroHairstyle("OBJECT_HERO_HAIR_YOUNG_01")
        quest:ChangeHeroHairstyle("OBJECT_HERO_BEARD_CHIN_01")
    elseif year == 2 then
        quest:ChangeHeroHairstyle("OBJECT_HERO_HAIR_BASIN_01")
        quest:ChangeHeroHairstyle("OBJECT_HERO_BEARD_02")
        quest:ChangeHeroHairstyle("OBJECT_HERO_TASHSMITH_01")
    elseif year == 3 then
        quest:ChangeHeroHairstyle("OBJECT_HERO_HAIR")
        quest:ChangeHeroHairstyle("OBJECT_HERO_BEARD_03")
    elseif year == 4 then
        quest:ChangeHeroHairstyle("OBJECT_HERO_HAIR_PONYTAIL_01")
        quest:ChangeHeroHairstyle("OBJECT_HERO_BEARD_TRAMP_01")
    end
end

local function SpeakLinesAndWalkAway(quest, guard, prisoner, hero, guardLine, prisonerLines)
    local exitMarker = quest:GetThingWithScriptName("GuardPatrolExit")
    if guard and not guard:IsNull() and guard:IsAlive() and hero and not hero:IsNull() then
        local c1 = quest:AddNewConversation(guard, false, false)
        quest:AddPersonToConversation(c1, hero)
        quest:AddLineToConversation(c1, guardLine, guard, hero, false)
        while quest:IsConversationActive(c1) do
            if not quest:NewScriptFrame() then return false end
        end
        if exitMarker and not exitMarker:IsNull() and exitMarker:IsAlive() then
            guard:MoveToPosition(exitMarker:GetPos(), 2.0, ENTITY_MOVE_WALK)
        end
    end

    quest:Pause(5.0)

    if prisonerLines and #prisonerLines > 0
       and prisoner and not prisoner:IsNull() and prisoner:IsAlive()
       and hero and not hero:IsNull() then
        local c2 = quest:AddNewConversation(prisoner, false, false)
        quest:AddPersonToConversation(c2, hero)
        for _, line in ipairs(prisonerLines) do
            quest:AddLineToConversation(c2, line, prisoner, hero, false)
        end
        while quest:IsConversationActive(c2) do
            if not quest:NewScriptFrame() then return false end
        end
    end
    return true
end

local function ResetCells(quest)
    local S = PrisonEscapeRescueMotherState
    local activeQuest = S.GetQuestName(quest)
    local keyStolen = quest:GetMasterGameState("PrisonKeyStolenByHero")
    local hero = quest:GetHero()

    if not keyStolen then
        local tortureMarker = quest:GetThingWithScriptName("HeroTortureHSP")
        if hero and not hero:IsNull() and tortureMarker and not tortureMarker:IsNull() and tortureMarker:IsAlive() then
            quest:EntityTeleportToThing(hero, tortureMarker)
            quest:EntitySetFacingAngle(hero, tortureMarker:GetAngleXY(), true)
        end

        while not quest:IsLevelLoaded("PrisonCells_1") do
            if not quest:NewScriptFrame() then return end
        end

        local tGuard = quest:GetThingWithScriptName("HeroTortureGuard")
        local tMate  = quest:GetThingWithScriptName("HeroTortureGuardMate")
        hero = quest:GetHero()

        for _, t in ipairs({ tGuard, tMate, hero }) do
            if t and not t:IsNull() and t:IsAlive() then
                while not t:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not t:IsAlive() or not quest:NewScriptFrame() then break end
                end
            end
        end

        local actors = { HERO = hero, MATE = tMate, GUARD = tGuard }
        local torturedBefore = quest:GetMasterGameState("PrisonTorturedBefore")

        quest:StartMovieSequence("")
        quest:PauseAllNonScriptedEntities(true)
        quest:FixMovieSequenceCamera(true)

        quest:PlayCutscene(
            torturedBefore and "CS_PRISON_TORTURE_1_SHORT" or "CS_PRISON_TORTURE_1",
            actors,
            nil,
            nil,
            true
        )

        quest:PlayAVIMovie("Data\\Video\\7_prison_1_comp.xmv")

        S.YearsPassedInCell = S.YearsPassedInCell + 1
        if S.YearsPassedInCell > 5 then
            S.YearsPassedInCell = 5
        else
            quest:SetHeroAge(quest:GetHeroAge() + 1.0)
        end
        ApplyYearAppearance(quest, S.YearsPassedInCell)

        S.HeroHasFoundWeapons = false
        quest:SetHeroWillAsUsable(false)
        quest:ConfiscateAllHeroItems()
        quest:ConfiscateAllHeroWeapons()
        quest:SetHeroWillAsUsable(false)

        if torturedBefore then
            quest:PlayCutscene("CS_PRISON_TORTURE_2_SHORT", actors, nil, nil, true)
        else
            quest:PlayCutscene("CS_PRISON_TORTURE_2", actors, nil, nil, true)
            quest:SetMasterGameState("PrisonTorturedBefore", true)
        end

        quest:FixMovieSequenceCamera(false)
        quest:CameraResetToViewBehindHero(0.1)
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()

        for _, t in ipairs({ tGuard, tMate, hero }) do
            if t and not t:IsNull() and t:IsAlive() then t:ReleaseControl() end
        end
    else
        local prisonHSP = quest:GetThingWithScriptName("PrisonHSP")
        if hero and not hero:IsNull() and prisonHSP and not prisonHSP:IsNull() and prisonHSP:IsAlive() then
            quest:EntityTeleportToThing(hero, prisonHSP)
            quest:EntitySetFacingAngle(hero, prisonHSP:GetAngleXY(), true)
        end
        while not quest:IsLevelLoaded("PrisonCells_1") do
            if not quest:NewScriptFrame() then return end
        end
    end

    -- Shared cell-return sequence
    local guard    = quest:GetThingWithScriptName("PrisonGuard")
    local prisoner = quest:GetThingWithScriptName("PrisonerAccomplice")
    hero = quest:GetHero()

    if guard and not guard:IsNull() and guard:IsAlive() then
        if hero and not hero:IsNull() then
            quest:EntitySetFacingAngleTowardsThing(guard, hero, false)
        end
        while not guard:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not guard:IsAlive() or not quest:NewScriptFrame() then break end
        end
    end
    if prisoner and not prisoner:IsNull() and prisoner:IsAlive() then
        while not prisoner:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not prisoner:IsAlive() or not quest:NewScriptFrame() then break end
        end
    end

    if quest:GetMasterGameState("PrisonKeyStolenByHero") then
        if hero and not hero:IsNull() then
            while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame() then break end
            end
        end
        quest:StartMovieSequence("")
        quest:PauseAllNonScriptedEntities(true)
        quest:FixMovieSequenceCamera(true)
        quest:PlayCutscene("CS_PRISON_ESCAPE_LOSTKEY", { HERO = hero, GUARD = guard }, nil, nil, true)
        quest:FixMovieSequenceCamera(false)
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
        if hero and not hero:IsNull() then hero:ReleaseControl() end

        quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_PRISON_ESCAPE_OBJECTIVE_04", "PrisonTortureChamber", "")
        if guard and not guard:IsNull() and guard:IsAlive() then
            guard:ReleaseControl()
            quest:RemoveThing(guard, false, true)
        end
        if prisoner and not prisoner:IsNull() and prisoner:IsAlive() then prisoner:ReleaseControl() end
        S.PrisonCutsceneFinished = true
        return
    elseif quest:GetMasterGameState("PrisonRaceWonByHero") then
        SpeakLinesAndWalkAway(quest, guard, prisoner, hero, "TEXT_QST_055_PRISON_GUARD_BACKSOON_01", {
            "TEXT_QST_055_PRISON_PRISONER_SURVIVED_01",
            "TEXT_QST_055_PRISON_PRISONER_HINT_01",
        })
    elseif (quest:GetMasterGameState("PrisonRaceNumber") or 0) <= 1 then
        SpeakLinesAndWalkAway(quest, guard, prisoner, hero, "TEXT_QST_055_PRISON_GUARD_BACKSOON_03", {
            "TEXT_QST_055_PRISON_PRISONER_HINT_02",
        })
    else
        SpeakLinesAndWalkAway(quest, guard, prisoner, hero, "TEXT_QST_055_PRISON_GUARD_BACKSOON_02", nil)
    end

    if guard and not guard:IsNull() and guard:IsAlive() then guard:ReleaseControl() end
    if prisoner and not prisoner:IsNull() and prisoner:IsAlive() then prisoner:ReleaseControl() end
    S.PrisonCutsceneFinished = true
end

function PERM_ProcessRaces(quest)
    local S = PrisonEscapeRescueMotherState
    if S.MotherRescuedFromPrisonAutoSaveCheckPoint then return end

    while true do
        while not S.RaceStarting do
            if not quest:NewScriptFrame() then return end
        end
        S.RaceStarting = false
        quest:ActivateQuest("Q_PrisonRace")
        if not quest:NewScriptFrame() then return end

        while quest:IsQuestActive("Q_PrisonRace") do
            if not quest:NewScriptFrame() then return end
        end

        ResetCells(quest)
        if not quest:NewScriptFrame() then return end
    end
end

function PERM_WatchHeroEscapeStatus(quest)
    local S = PrisonEscapeRescueMotherState
    local tortureChamberReset = false

    while true do
        if (quest:GetMasterGameState("PrisonKeyStolenByHero") and quest:IsRegionLoaded("PrisonCourtyard"))
           or S.MotherRescuedFromPrisonAutoSaveCheckPoint then
            break
        end
        if not quest:NewScriptFrame() then return end
    end

    local activeQuest = S.GetQuestName(quest)

    while not S.MotherDied do
        local hero = quest:GetHero()
        if not S.HeroHasFoundWeapons and hero and not hero:IsNull()
           and quest:IsObjectInThingsPossession("OBJECT_HERO_EQUIPMENT_BAG", hero) then
            S.HeroHasFoundWeapons = true
            quest:TakeObjectFromHero("OBJECT_HERO_EQUIPMENT_BAG")
            quest:ReturnAllConfiscatedItemsToHero()
            quest:SetHeroWillAsUsable(true)
            quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_PRISON_ESCAPE_OBJECTIVE_04", "PrisonTortureChamber", "")

            local jumpMarker = quest:GetThingWithScriptName("M_JumpGuard")
            if jumpMarker and not jumpMarker:IsNull() and jumpMarker:IsAlive() then
                local jumpGuard = quest:CreateCreatureOnEntity("CREATURE_PRISON_GUARD", jumpMarker, "PrisonEscapeGuard")
                if not quest:NewScriptFrame() then return end
                if jumpGuard and not jumpGuard:IsNull() and jumpGuard:IsAlive() then
                    local cid = quest:AddNewConversation(jumpGuard, false, false)
                    quest:AddPersonToConversation(cid, hero)
                    quest:AddLineToConversation(cid, "TEXT_QST_055_GUARD_SPOTS_HERO", jumpGuard, hero, false)
                end
            end

            while not quest:IsLevelLoaded("PrisonCourtyard") do
                if not quest:NewScriptFrame() then return end
            end
            quest:SetHeroWillAsUsable(true)
        end

        if quest:IsLevelLoaded("PrisonTortureChamber") and not tortureChamberReset then
            if S.HeroHasFoundWeapons then
                quest:SetHeroWillAsUsable(true)
            end
            local motherInCell = quest:GetThingWithScriptName("MotherTorture")
            local motherSpawn  = quest:GetThingWithScriptName("Q_MOTHER_MARKER_ONE")
            if (not motherInCell or motherInCell:IsNull() or not motherInCell:IsAlive())
               and motherSpawn and not motherSpawn:IsNull() and motherSpawn:IsAlive() then
                quest:CreateCreature("CREATURE_SCARLET_ROBE", motherSpawn:GetPos(), "MotherTorture")
            end
            tortureChamberReset = true
        end

        if not quest:NewScriptFrame() then return end
    end

    quest:SetQuestAsFailed(activeQuest, true, "TEXT_QST_055_QUEST_FAILED_MOTHER_DIED", false)
    while quest:NewScriptFrame() do end
end

function PERM_SplittingUpCutscene(quest)
    local S = PrisonEscapeRescueMotherState
    while not S.MotherFollowing do
        if not quest:NewScriptFrame() then return end
    end
    while not quest:IsRegionLoaded("Graveyard") do
        if not quest:NewScriptFrame() then return end
    end

    local outroMarker = quest:GetThingWithScriptName("OUTRO_SPLITTING_UP")
    local hero        = quest:GetHero()
    if hero and not hero:IsNull() and outroMarker and not outroMarker:IsNull() and outroMarker:IsAlive() then
        quest:EntityTeleportToPosition(hero, outroMarker:GetPos(), outroMarker:GetAngleXY())
    end

    quest:PlayAVIMovie("Data\\Video\\8_prison_2_comp.xmv")

    hero = quest:GetHero()
    if hero and not hero:IsNull() then
        while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not quest:NewScriptFrame() then return end
        end
    end

    local mother = quest:GetThingWithScriptName("MotherTorture")
    if mother and not mother:IsNull() and mother:IsAlive() then
        quest:RemoveThing(mother, false, true)
    end

    quest:StartMovieSequence("")
    quest:PlayCutscene("CS_MOTHER_SPLITTING_UP", { Hero = hero }, nil, nil, true)
    quest:EndMovieSequence()
    if hero and not hero:IsNull() then hero:ReleaseControl() end

    quest:ResetPlayerCreatureCombatMultiplier()
    quest:GiveHeroExperience(PRISON_ESCAPE_MOTHER_XP)

    local activeQuest = S.GetQuestName(quest)
    quest:SetQuestAsCompleted(activeQuest, true, false, false)
    quest:SetGuardsIgnoreCrimes(false)
    quest:SetTeleportingAsActive(true)
    quest:ResetWhetherToFailQuestOnDeathToDefault()
    quest:ResetDeathRecoveryMarkerNameToDefault()
    quest:DeactivateQuestLater(activeQuest, 0)
    quest:DeactivateQuestLater("Q_PrisonEscapeFromCell", 0)
end

function Main(quest)
    local S = PrisonEscapeRescueMotherState
    quest:SetTeleportingAsActive(false)
    quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_PRISON_ESCAPE_OBJECTIVE_02", "PrisonCourtyard", "")

    quest:AddEntityBinding("PrisonGuard",          "PrisonEscapeRescueMother/Entities/PrisonGuard")
    quest:AddEntityBinding("PrisonerAccomplice",   "PrisonEscapeRescueMother/Entities/PrisonerAccomplice")
    quest:AddEntityBinding("Prisoner",             "PrisonEscapeRescueMother/Entities/Prisoner")
    quest:AddEntityBinding("PrisonEscapeGuard",    "PrisonEscapeRescueMother/Entities/PrisonEscapeGuard")
    quest:AddEntityBinding("MotherTorture",        "PrisonEscapeRescueMother/Entities/MotherTorture")
    quest:AddEntityBinding("GuardMotherEscape",    "PrisonEscapeRescueMother/Entities/GuardMotherEscape")
    quest:AddEntityBinding("InventoryChest",       "PrisonEscapeRescueMother/Entities/InventoryChest")
    quest:AddEntityBinding("TortureDoorPassage",   "PrisonEscapeRescueMother/Entities/TortureDoorPassage")
    quest:AddEntityBinding("TortureDoorCourtyard", "PrisonEscapeRescueMother/Entities/TortureDoorCourtyard")
    quest:AddEntityBinding("CellDoorHero",         "PrisonEscapeRescueMother/Entities/CellDoorHero")
    quest:AddEntityBinding("CellDoor",             "PrisonEscapeRescueMother/Entities/CellDoor")
    quest:AddEntityBinding("StoreRoomDoor",        "PrisonEscapeRescueMother/Entities/PrisonKeyDoor")
    quest:AddEntityBinding("TortureChamberDoor",   "PrisonEscapeRescueMother/Entities/PrisonKeyDoor")
    quest:AddEntityBinding("BarracksDoor",         "PrisonEscapeRescueMother/Entities/PrisonKeyDoor")
    quest:AddEntityBinding("PrisonKeyDoor",        "PrisonEscapeRescueMother/Entities/PrisonKeyDoor")
    quest:FinalizeEntityBindings()

    quest:AddLogbookStoryEntry(220)

    quest:CreateThread("PERM_WatchHeroEscapeStatus")
    quest:CreateThread("PERM_SplittingUpCutscene")
    quest:CreateThread("PERM_PrisonLifeIntro")
    quest:CreateThread("PERM_ProcessRaces")
end
