-- V_FisticuffsClub quest script (ported from NScript::CV_FisticuffsClubScript)

local NOT_GOT_REGION    = 0
local REGION_BOWERSTONE = 1
local REGION_OAKVALE    = 2
local REGION_BANDITCAMP = 3
local REGION_KNOTHOLE   = 4

local FC_FIGHTER_DELAY          = 10
local FC_MINIMUM_FIGHTER_HEALTH = 10
local FC_BOWERSTONE_FIGHT_COUNT = 3
local FC_OAKVALE_FIGHT_COUNT    = 4
local FC_BANDITCAMP_FIGHT_COUNT = 5
local FC_KNOTHOLE_FIGHT_COUNT   = 6
local FC_BOWERSTONE_HITS        = 8
local FC_OAKVALE_HITS           = 7
local FC_BANDITCAMP_HITS        = 6
local FC_KNOTHOLE_HITS          = 5
local FC_HITS_DEPLETION         = 3
local FC_START_TIME_OF_DAY      = 2200
local FC_END_TIME_OF_DAY        = 400
local FC_ATTACK_WARNINGS        = 3

FisticuffsClubState = FisticuffsClubState or {
    RelevantRegion              = NOT_GOT_REGION,
    Village                     = nil,
    CompletedKnotholePunchClub  = false,
    CompletedBowerstonePunchClub = false,
    CompletedBanditPunchClub    = false,
    CompletedOakvalePunchClub   = false,

    FighterOneInRing            = false,
    FighterTwoInRing            = false,
    ChallengeAccepted           = false,
    FightFinished               = true,
    RingCleared                 = true,
    RoundStarted                = false,
    HeroInsideRing              = false,
    HeroOfferedFisticuffsClubEntry = false,
    HeroPaidEntryFee            = false,
    HeroInFisticuffsClub        = false,
    TylerInFight                = false,
    HeroBeatTyler               = false,

    Fighter1Timer               = -1,
    Fighter2Timer               = -1,
    CheerNumber                 = 0.0,
    BooNumber                   = 0.0,
    TimeOut                     = false,
    HitID                       = 0,
    PlayerLost                  = false,
    HitCount                    = 0,
    FightCount                  = FC_BOWERSTONE_FIGHT_COUNT,
    CompletedThisPunchClub      = false,
    AttackWarnings              = 0,
    EverybodyAttack             = false,
    LostWhileOutside            = false,
    FisticuffsActive            = false,
    AllowedHits                 = 0,
    SFighterOne                 = nil,
    SFighterTwo                 = nil,
}

local function EnsureTimers(quest)
    local S = FisticuffsClubState
    if S.Fighter1Timer == -1 then
        S.Fighter1Timer = quest:RegisterTimer()
    end
    if S.Fighter2Timer == -1 then
        S.Fighter2Timer = quest:RegisterTimer()
    end
end

function FisticuffsClubState.SetFightCount()
    local S = FisticuffsClubState
    if S.RelevantRegion == REGION_OAKVALE then
        S.FightCount = FC_OAKVALE_FIGHT_COUNT
    elseif S.RelevantRegion == REGION_BANDITCAMP then
        S.FightCount = FC_BANDITCAMP_FIGHT_COUNT
    elseif S.RelevantRegion == REGION_KNOTHOLE then
        S.FightCount = FC_KNOTHOLE_FIGHT_COUNT
    else
        S.FightCount = FC_BOWERSTONE_FIGHT_COUNT
    end
end

function FisticuffsClubState.SetAllowedHits(round)
    local S = FisticuffsClubState
    local base
    if S.RelevantRegion == REGION_BOWERSTONE then
        base = FC_BOWERSTONE_HITS
    elseif S.RelevantRegion == REGION_OAKVALE then
        base = FC_OAKVALE_HITS
    elseif S.RelevantRegion == REGION_BANDITCAMP then
        base = FC_BANDITCAMP_HITS
    elseif S.RelevantRegion == REGION_KNOTHOLE then
        base = FC_KNOTHOLE_HITS
    else
        S.AllowedHits = round
        return
    end
    local val = base - (round / S.FightCount) * FC_HITS_DEPLETION
    S.AllowedHits = (val >= 0) and math.floor(val) or math.ceil(val)
end

function FisticuffsClubState.GetFighterName()
    local r = FisticuffsClubState.RelevantRegion
    if r == REGION_BOWERSTONE then return "CREATURE_BS_FISTICUFFS_MEMBER" end
    if r == REGION_OAKVALE    then return "CREATURE_OV_FISTICUFFS_MEMBER" end
    if r == REGION_BANDITCAMP then return "CREATURE_BC_FISTICUFFS_MEMBER" end
    if r == REGION_KNOTHOLE   then return "CREATURE_KHG_FISTICUFFS_MEMBER" end
    return "An error"
end

function FisticuffsClubState.GetLeaderName()
    local r = FisticuffsClubState.RelevantRegion
    if r == REGION_BOWERSTONE then return "CREATURE_BS_PUNCH_CLUB_CHAMPION_01" end
    if r == REGION_OAKVALE    then return "CREATURE_OV_PUNCH_CLUB_CHAMPION_01" end
    if r == REGION_BANDITCAMP then return "CREATURE_BC_PUNCH_CLUB_CHAMPION_01" end
    if r == REGION_KNOTHOLE   then return "CREATURE_KG_CHIEF" end
    return "An error"
end

function FisticuffsClubState.GetCutsceneName(uniqueText)
    local r = FisticuffsClubState.RelevantRegion
    if r == REGION_BOWERSTONE then return "CS_PUNCHCLUB_BS_" .. uniqueText end
    if r == REGION_OAKVALE    then return "CS_PUNCHCLUB_OV_" .. uniqueText end
    if r == REGION_BANDITCAMP then return "CS_PUNCHCLUB_BC_" .. uniqueText end
    if r == REGION_KNOTHOLE   then return "CS_PUNCHCLUB_KG_" .. uniqueText end
    return "An error"
end

function FisticuffsClubState.GetQuestText(textEntry)
    local r = FisticuffsClubState.RelevantRegion
    if r == REGION_BOWERSTONE then return "TEXT_QST_008_" .. textEntry end
    if r == REGION_OAKVALE    then return "TEXT_QST_079_" .. textEntry end
    if r == REGION_BANDITCAMP then return "TEXT_QST_009_" .. textEntry end
    return "TEXT_QST_040_" .. textEntry
end

function FisticuffsClubState.IsKnotholeGladeNotAPunchClub(quest)
    return (not quest:IsQuestCompleted("Q_WhiteBalverineKnotholeGlade"))
        or quest:IsQuestActive("Q_BreakSiege")
        or quest:IsQuestActive("Q_RansomVictim")
        or quest:IsQuestActive("Q_HeroSoulsThunder")
end

function FisticuffsClubState.BeenAttacked()
    local S = FisticuffsClubState
    if not S.HeroInFisticuffsClub then
        if S.AttackWarnings >= FC_ATTACK_WARNINGS then
            S.EverybodyAttack = true
        else
            S.AttackWarnings = S.AttackWarnings + 1
        end
    end
end

function FisticuffsClubState.AddQuestInfo(quest)
    local S = FisticuffsClubState
    quest:DisplayQuestInfo(true)
    S.HitID = quest:AddQuestInfoBar(
        S.AllowedHits,
        0.0,
        { r = 0, g = 255, b = 0, a = 255 },
        { r = 255, g = 0, b = 0, a = 255 },
        "HUD_HERO_ICON",
        "",
        1.0
    )
end

function FisticuffsClubState.InitialiseVariables(quest)
    local S = FisticuffsClubState
    EnsureTimers(quest)

    S.FighterOneInRing               = false
    S.FighterTwoInRing               = false
    S.ChallengeAccepted              = false
    S.FightFinished                  = true
    S.RingCleared                    = true
    S.RoundStarted                   = false
    S.HeroInsideRing                 = false
    S.HeroOfferedFisticuffsClubEntry = false
    S.HeroPaidEntryFee               = false
    S.HeroInFisticuffsClub           = false
    S.TylerInFight                   = false
    S.HeroBeatTyler                  = false

    quest:SetTimer(S.Fighter1Timer, FC_FIGHTER_DELAY)
    quest:SetTimer(S.Fighter2Timer, FC_FIGHTER_DELAY)

    S.CheerNumber = 0.0
    S.BooNumber   = 0.0
    S.TimeOut     = false
    S.HitID       = 0
    S.PlayerLost  = false
    S.HitCount    = 0
    S.SetFightCount()

    S.CompletedThisPunchClub = false
    if (S.RelevantRegion == REGION_BOWERSTONE and S.CompletedBowerstonePunchClub)
       or (S.RelevantRegion == REGION_OAKVALE and S.CompletedOakvalePunchClub)
       or (S.RelevantRegion == REGION_BANDITCAMP and S.CompletedBanditPunchClub)
       or (S.RelevantRegion == REGION_KNOTHOLE and S.CompletedKnotholePunchClub) then
        S.CompletedThisPunchClub = true
    end

    S.AttackWarnings   = 0
    S.EverybodyAttack  = false
    S.LostWhileOutside = false
    S.FisticuffsActive = quest:IsQuestActive("V_FisticuffsClubOnlyAtNight")
    S.AllowedHits      = 0
    S.SFighterOne      = nil
    S.SFighterTwo      = nil
end

function Init(quest)
    local S = FisticuffsClubState
    EnsureTimers(quest)
    S.RelevantRegion               = NOT_GOT_REGION
    S.Village                      = nil
    S.CompletedKnotholePunchClub   = false
    S.CompletedBowerstonePunchClub = false
    S.CompletedBanditPunchClub     = false
    S.CompletedOakvalePunchClub    = false
end

function OnPersist(quest, context)
    local S = FisticuffsClubState
    S.CompletedKnotholePunchClub   = quest:PersistTransferBool(context, "CompletedKnotholePunchClub",   S.CompletedKnotholePunchClub)
    S.CompletedBowerstonePunchClub = quest:PersistTransferBool(context, "CompletedBowerstonePunchClub", S.CompletedBowerstonePunchClub)
    S.CompletedBanditPunchClub     = quest:PersistTransferBool(context, "CompletedBanditPunchClub",     S.CompletedBanditPunchClub)
    S.CompletedOakvalePunchClub    = quest:PersistTransferBool(context, "CompletedOakvalePunchClub",    S.CompletedOakvalePunchClub)
end

function KeepVariablesUpToDate(quest)
    local S = FisticuffsClubState
    while quest:NewScriptFrame() do
        if not S.HeroInFisticuffsClub then
            quest:SetMasterGameState("BodyGuardsMustStandAndWait", false)
            quest:SetHeroWillAsUsable(true)
            quest:SetHeroWeaponsAsUsable(true)
            quest:SetTeleportingAsActive(true)
            quest:ReturnAllConfiscatedItemsToHero()
            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                quest:EntitySetAsKillable(hero, true, true)
            end
            quest:SetMoralityChangingAsEnabled(true)
            quest:SetGuardsIgnoreCrimes(false)
            while not S.HeroInFisticuffsClub do
                if not quest:NewScriptFrame() then return end
            end
        else
            quest:SetMasterGameState("BodyGuardsMustStandAndWait", true)
            quest:SetTeleportingAsActive(false)
            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                quest:EntitySetAsKillable(hero, false, true)
            end
            quest:SetMoralityChangingAsEnabled(false)
            quest:SetGuardsIgnoreCrimes(true)
            quest:SetHeroWillAsUsable(false)
            quest:SetHeroWeaponsAsUsable(false)
            while S.HeroInFisticuffsClub do
                if not quest:NewScriptFrame() then return end
            end
            if not quest:NewScriptFrame() then return end
        end
    end
end

function FisticuffsChallenge(quest)
    local S = FisticuffsClubState
    local f1 = S.SFighterOne
    local f2 = S.SFighterTwo
    if not f1 or f1:IsNull() or not f1:IsAlive()
       or not f2 or f2:IsNull() or not f2:IsAlive() then
        return
    end

    quest:GiveThingBestEnemyTarget(f1, f2)
    quest:GiveThingBestEnemyTarget(f2, f1)
    quest:EntityUnsetThingAsAllyOfThing(f1, f2)
    quest:EntityUnsetThingAsAllyOfThing(f2, f1)

    while not S.FightFinished do
        if f1:IsNull() or not f1:IsAlive() or f2:IsNull() or not f2:IsAlive() then
            break
        end
        if quest:GetHealth(f1) < FC_MINIMUM_FIGHTER_HEALTH
           or quest:GetHealth(f2) < FC_MINIMUM_FIGHTER_HEALTH
           or S.HeroPaidEntryFee then
            S.FightFinished = true
            break
        end
        if not quest:NewScriptFrame() then break end
    end

    if f1 and not f1:IsNull() and f1:IsAlive() then
        quest:ClearThingBestEnemyTarget(f1)
    end
    if f2 and not f2:IsNull() and f2:IsAlive() then
        quest:ClearThingBestEnemyTarget(f2)
    end
    if f1 and not f1:IsNull() and f2 and not f2:IsNull() then
        quest:EntitySetThingAsAllyOfThing(f1, f2)
        quest:EntitySetThingAsAllyOfThing(f2, f1)
    end
end

function ActivateFisticuffsAtNight(quest)
    local S = FisticuffsClubState
    if quest:IsQuestActive("V_FisticuffsClubOnlyAtNight") then
        quest:DeactivateQuest("V_FisticuffsClubOnlyAtNight", 0)
    end

    while true do
        while not quest:IsTimeOfDayBetween(FC_START_TIME_OF_DAY, FC_END_TIME_OF_DAY) do
            if not quest:NewScriptFrame() then return end
        end

        local knotholeBlocked = quest:IsRegionLoaded("KnotholeGlade") and S.IsKnotholeGladeNotAPunchClub(quest)
        if not knotholeBlocked then
            S.InitialiseVariables(quest)
            S.FisticuffsActive = true

            local clubRing = quest:GetThingWithScriptName("FisticuffsClubRing")
            if clubRing and not clubRing:IsNull() and clubRing:IsAlive() then
                while S.RelevantRegion == NOT_GOT_REGION do
                    if not quest:NewScriptFrame() then return end
                end
                S.FisticuffsActive = true

                for i = 1, 6 do
                    if not quest:NewScriptFrame() then return end
                    local creationMkr = quest:GetRandomThingWithScriptName("FighterAppearsHere")
                    local hero = quest:GetHero()
                    if not creationMkr or creationMkr:IsNull()
                       or quest:IsCameraPosOnScreen(creationMkr:GetPos())
                       or not quest:IsDistanceBetweenThingsOver(creationMkr, hero, 20.0) then
                        creationMkr = quest:GetRandomThingWithScriptName("FisticuffsUseThis")
                    end
                    if creationMkr and not creationMkr:IsNull() then
                        local nextFighter = quest:CreateCreatureNearby(S.GetFighterName(), creationMkr:GetPos(), 3.0, "FisticuffsMember")
                        if nextFighter and not nextFighter:IsNull() then
                            nextFighter:SetDataString("Fighter" .. i)
                            quest:EntityAttachToScript(nextFighter, "V_FisticuffsClubOnlyAtNight")
                        end
                    end
                end

                local leaderMkr = quest:GetRandomThingWithScriptName("FisticuffsUseThis")
                if leaderMkr and not leaderMkr:IsNull() then
                    local leader = quest:CreateCreatureNearby(S.GetLeaderName(), leaderMkr:GetPos(), 3.0, "Tyler")
                    if leader and not leader:IsNull() then
                        quest:EntityAttachToScript(leader, "V_FisticuffsClubOnlyAtNight")
                    end
                end

                while quest:IsTimeOfDayBetween(FC_START_TIME_OF_DAY, FC_END_TIME_OF_DAY) do
                    if not quest:NewScriptFrame() then return end
                    if not clubRing or clubRing:IsNull() or not clubRing:IsAlive() then
                        quest:DeactivateQuest("V_FisticuffsClubOnlyAtNight", 0)
                        if not quest:NewScriptFrame() then return end
                        quest:ActivateQuestWithoutLoadingResources("V_FisticuffsClubOnlyAtNight")
                        break
                    end
                end
            else
                quest:ActivateQuestWithoutLoadingResources("V_FisticuffsClubOnlyAtNight")
            end
        end

        while quest:IsTimeOfDayBetween(FC_START_TIME_OF_DAY, FC_END_TIME_OF_DAY) do
            if not quest:NewScriptFrame() then return end
            if quest:IsRegionLoaded("KnotholeGlade") and S.IsKnotholeGladeNotAPunchClub(quest) then
                break
            end
        end

        if S.FisticuffsActive and quest:IsRegionLoaded("KnotholeGlade") and S.IsKnotholeGladeNotAPunchClub(quest) then
            S.FisticuffsActive = false
            quest:DeactivateQuest("V_FisticuffsClubOnlyAtNight", 0)
            while quest:IsRegionLoaded("KnotholeGlade") and S.IsKnotholeGladeNotAPunchClub(quest) do
                if not quest:NewScriptFrame() then return end
            end
        else
            S.FisticuffsActive = false
            while true do
                local anyAlive = false
                for _, name in ipairs({ "FisticuffsMember", "Tyler", "RingFighter" }) do
                    local things = quest:GetAllThingsWithScriptName(name)
                    for _, t in ipairs(things) do
                        if t and not t:IsNull() and t:IsAlive() then
                            anyAlive = true
                            break
                        end
                    end
                    if anyAlive then break end
                end
                if not anyAlive then break end
                if not quest:NewScriptFrame() then return end
            end

            quest:DeactivateQuest("V_FisticuffsClubOnlyAtNight", 0)
            while S.HeroInFisticuffsClub do
                if not quest:NewScriptFrame() then return end
            end
        end

        if not quest:NewScriptFrame() then return end
    end
end

function Main(quest)
    FisticuffsClubState.InitialiseVariables(quest)

    quest:AddEntityBinding("FisticuffsClubRing", "FisticuffsClub/Entities/FisticuffsClubRing")
    quest:AddEntityBinding("FisticuffsMember",   "FisticuffsClub/Entities/FisticuffsMember")
    quest:AddEntityBinding("Tyler",              "FisticuffsClub/Entities/Tyler")
    quest:AddEntityBinding("RingFighter",        "FisticuffsClub/Entities/RingFighter")
    quest:FinalizeEntityBindings()

    quest:CreateThread("KeepVariablesUpToDate")
    quest:CreateThread("ActivateFisticuffsAtNight")
end
