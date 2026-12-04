-- Tyler entity script (ported from NScript::CV_FisticuffsClubScript::CTyler)

local GROUP_SELECT_NONE   = 0
local ENTITY_MOVE_WALK    = 0
local ENTITY_MOVE_RUN     = 1

local REGION_BOWERSTONE = 1
local REGION_OAKVALE    = 2
local REGION_BANDITCAMP = 3
local REGION_KNOTHOLE   = 4

local FC_MINIMUM_FIGHTER_HEALTH = 10
local FC_MONEY_ADDED_PER_FIGHT  = 50
local FC_MINIMUM_FEE            = 50
local FC_LOST_RENOWN_LOSS       = -50
local FC_WIN_RENOWN_GAIN        = 50
local FC_WIN_EXPERIENCE_GAIN    = 100

local FC_BOWERSTONE_REWARD = "OBJECT_PUNCH_CLUB_MEMBERSHIP_L1"
local FC_OAKVALE_REWARD    = "OBJECT_PUNCH_CLUB_MEMBERSHIP_L2"
local FC_BANDIT_REWARD     = "OBJECT_PUNCH_CLUB_MEMBERSHIP_L3"
local FC_KNOTHOLE_REWARD   = "OBJECT_PUNCHCLUB_TROPHY_KNOTHOLE"

local OPINION_DEED_TYPE_CRIME_ASSAULT = 7
local HERO_ABILITY_HEAL_LIFE_SPELL    = 0xE

local AnsweredYes         = false
local ShownItem           = false
local IntroducedPunchClub = false
local Money               = 0
local PunchClubLeftReason = "NONE"
local OutstandingCrimes   = false

function Init(quest, me)
    AnsweredYes = false
    ShownItem = false
    quest:SetIsPushableByHero(me, false)
    quest:EntitySetInFaction(me, "FACTION_NEUTRAL")
    IntroducedPunchClub = false
    Money = 0
    PunchClubLeftReason = "NONE"
    OutstandingCrimes = false
end

function OnPersist(quest, me, context)
    IntroducedPunchClub = quest:PersistTransferBool(context, "IntroducedPunchClub", IntroducedPunchClub)
end

local function CleanupAfterFight(quest, me)
    local S = FisticuffsClubState
    quest:RemoveQuestInfoElement(S.HitID)
    S.HeroInFisticuffsClub = false
    me:SetFriendsWithEverythingFlag(true)
    quest:ClearThingBestEnemyTarget(me)
end

function OnPredicateFail(quest, me)
    if me and not me:IsNull() and me:IsAlive() then
        quest:GiveThingBestEnemyTarget(me, quest:GetHero())
    end
    if FisticuffsClubState.HeroInFisticuffsClub then
        CleanupAfterFight(quest, me)
    else
        quest:RemoveQuestInfoElement(FisticuffsClubState.HitID)
    end
end

local function IsHitByHeroNonHeal(me)
    return me:MsgIsHitBy("SCRIPT_NAME_HERO")
        or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
            and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
end

local function SpeakIfAlive(quest, me, key)
    if quest:GetHealth(me) > 0.0 then
        me:Speak(quest:GetHero(), key, GROUP_SELECT_NONE, false, true, false)
    end
end

local function GetFightList()
    local r = FisticuffsClubState.RelevantRegion
    if r == REGION_OAKVALE then
        return {
            "CREATURE_OV_FISTICUFFS_FIGHTER_01", "CREATURE_OV_FISTICUFFS_FIGHTER_02",
            "CREATURE_OV_FISTICUFFS_FIGHTER_03", "CREATURE_OV_FISTICUFFS_FIGHTER_04",
            "CREATURE_OV_FISTICUFFS_FIGHTER_05",
        }
    elseif r == REGION_BANDITCAMP then
        return {
            "CREATURE_BC_FISTICUFFS_FIGHTER_01", "CREATURE_BC_FISTICUFFS_FIGHTER_02",
            "CREATURE_BC_FISTICUFFS_FIGHTER_03", "CREATURE_BC_FISTICUFFS_FIGHTER_04",
            "CREATURE_BC_FISTICUFFS_FIGHTER_05",
        }
    elseif r == REGION_KNOTHOLE then
        return {
            "CREATURE_KHG_FISTICUFFS_FIGHTER_01", "CREATURE_KHG_FISTICUFFS_FIGHTER_02",
            "CREATURE_KHG_FISTICUFFS_FIGHTER_03", "CREATURE_KHG_FISTICUFFS_FIGHTER_04",
            "CREATURE_KHG_FISTICUFFS_FIGHTER_05",
        }
    else
        return {
            "CREATURE_BS_FISTICUFFS_FIGHTER_01", "CREATURE_BS_FISTICUFFS_FIGHTER_02",
            "CREATURE_BS_FISTICUFFS_FIGHTER_03", "CREATURE_BS_FISTICUFFS_FIGHTER_04",
            "CREATURE_BS_FISTICUFFS_FIGHTER_05",
        }
    end
end

local function FightWarmupRounds(quest, me)
    local S = FisticuffsClubState
    local fightList = GetFightList()
    local fighterNumber = 0

    S.SetAllowedHits(0)
    S.AddQuestInfo(quest)

    while not S.TimeOut and fighterNumber < S.FightCount do
        if not me:IsAlive() or S.EverybodyAttack or not quest:NewScriptFrame() then return false end

        while not S.RingCleared do
            if not me:IsAlive() or S.EverybodyAttack or not quest:NewScriptFrame() then return false end
        end

        S.RingCleared  = false
        S.RoundStarted = false
        S.BooNumber    = 0.0
        S.CheerNumber  = 8.0

        local listIdx = math.min(fighterNumber + 1, #fightList)
        local spawnMkr = quest:GetThingWithScriptName("NewFighterPos")
        local spawnPos = (spawnMkr and not spawnMkr:IsNull()) and spawnMkr:GetPos() or me:GetPos()
        local fighter = quest:CreateCreature(fightList[listIdx], spawnPos, "RingFighter")
        if fighter and not fighter:IsNull() then
            quest:EntitySetOpinionDeedTypeEnabled(fighter, OPINION_DEED_TYPE_CRIME_ASSAULT, false)
            quest:PlayCutscene(S.GetCutsceneName("ROUNDNEW"), { FIGHTER = fighter }, {}, {}, true)

            S.RoundStarted = true
            quest:Pause(0.6)
            quest:PlayCriteriaSoundOnThing(me, "BOXING_ROUND_BELL")
            quest:Pause(0.4)

            while not S.TimeOut
                  and quest:GetHealth(fighter) > FC_MINIMUM_FIGHTER_HEALTH
                  and fighter:IsAlive() do
                if not me:IsAlive() or S.EverybodyAttack or not quest:NewScriptFrame() then return false end
                local hero = quest:GetHero()
                if hero and not hero:IsNull() and hero:MsgIsHitBy("RingFighter")
                   and not quest:IsPlayerCreatureBlocking() then
                    S.HitCount = S.HitCount + 1
                    quest:UpdateQuestInfoBar(S.HitID, S.AllowedHits - S.HitCount, -1.0, -1.0)
                end
                if S.HitCount >= S.AllowedHits then
                    S.TimeOut = true
                end
            end

            if not fighter:IsNull() then
                quest:EntitySetOpinionDeedTypeEnabled(fighter, OPINION_DEED_TYPE_CRIME_ASSAULT, true)
                if not fighter:IsAlive() then
                    S.RingCleared = true
                end
            else
                S.RingCleared = true
            end
        end

        fighterNumber = fighterNumber + 1
        Money = Money + FC_MONEY_ADDED_PER_FIGHT
        if S.HitCount == 0 and not S.TimeOut then
            quest:AddScreenTitleMessage(S.GetQuestText("PERFECT_ROUND"), 2.0, false)
            Money = Money + FC_MONEY_ADDED_PER_FIGHT
        end

        S.HitCount = 0
        S.SetAllowedHits(fighterNumber)
        quest:UpdateQuestInfoBar(S.HitID, S.AllowedHits - S.HitCount, S.AllowedHits, -1.0)
    end

    S.HitCount = 0
    quest:RemoveQuestInfoElement(S.HitID)
    return true
end

local function RunTylerBossFight(quest, me)
    local S = FisticuffsClubState
    S.SetAllowedHits(S.FightCount)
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
    quest:UpdateQuestInfoBar(S.HitID, S.AllowedHits - S.HitCount, S.AllowedHits, -1.0)

    me:SetFriendsWithEverythingFlag(false)
    quest:EntitySetOpinionDeedTypeEnabled(me, OPINION_DEED_TYPE_CRIME_ASSAULT, false)

    while S.TylerInFight and quest:GetHealth(me) >= FC_MINIMUM_FIGHTER_HEALTH do
        if not me:IsAlive() or S.EverybodyAttack or not quest:NewScriptFrame() then
            OnPredicateFail(quest, me)
            return false
        end

        local hero = quest:GetHero()
        if hero and not hero:IsNull() and hero:MsgIsHitBy("Tyler")
           and not quest:IsPlayerCreatureBlocking() then
            S.HitCount = S.HitCount + 1
            quest:UpdateQuestInfoBar(S.HitID, S.AllowedHits - S.HitCount, -1.0, -1.0)
        end
        if S.HitCount >= S.AllowedHits then
            S.TimeOut = true
        end

        if S.TimeOut then
            me:SetFriendsWithEverythingFlag(true)
            quest:ClearThingBestEnemyTarget(me)
            S.TylerInFight = false
            me:ReleaseControl()
            if S.LostWhileOutside then
                quest:PlayCutscene(S.GetCutsceneName("RUNFORESTRUN"), { TYLER = me }, {}, {}, true)
                quest:CameraDefault()
                S.HeroInFisticuffsClub = false
                PunchClubLeftReason = "TYLER_LOST_WHILE_OUTSIDE"
            else
                hero = quest:GetHero()
                quest:PlayCutscene(S.GetCutsceneName("ROUNDLOST"), { HERO = hero, TYLER = me }, {}, {}, true)
                PunchClubLeftReason = "TYLER_LOST_AGAINST_TYLER"
            end

            CleanupAfterFight(quest, me)
            S.PlayerLost = true
            quest:GiveHeroRenownPoints(FC_LOST_RENOWN_LOSS)
            quest:EntitySetPersonalityOverrideByString(me, "OPINION_PERSONALITY_PUNCHCLUB_MEMBER_LOST")
        end
    end

    quest:EntitySetOpinionDeedTypeEnabled(me, OPINION_DEED_TYPE_CRIME_ASSAULT, true)

    if quest:GetHealth(me) < FC_MINIMUM_FIGHTER_HEALTH and S.TylerInFight then
        me:SetFriendsWithEverythingFlag(true)
        quest:ClearThingBestEnemyTarget(me)
        if S.HitCount == 0 and not S.TimeOut then
            quest:AddScreenTitleMessage(S.GetQuestText("PERFECT_ROUND"), 2.0, false)
        end

        me:ReleaseControl()
        local hero = quest:GetHero()
        local cutsceneName = S.GetCutsceneName("FINALWIN")
        local crate = nil
        if cutsceneName == "CS_PUNCHCLUB_KG_FINALWIN" then
            local crateMkr = quest:GetThingWithScriptName("P_CRATEMARKER")
            if crateMkr and not crateMkr:IsNull() then
                crate = quest:CreateObject("OBJECT_CRATE_PILE", crateMkr:GetPos(), "")
            end
        end

        quest:PlayCutscene(cutsceneName, { HERO = hero, TYLER = me }, {}, {}, true)

        if crate and not crate:IsNull() and crate:IsAlive() then
            quest:RemoveThing(crate, false, true)
        end

        if not S.CompletedThisPunchClub then
            local rewardItem = FC_KNOTHOLE_REWARD
            if S.RelevantRegion == REGION_BOWERSTONE then
                S.CompletedBowerstonePunchClub = true
                rewardItem = FC_BOWERSTONE_REWARD
            elseif S.RelevantRegion == REGION_OAKVALE then
                S.CompletedOakvalePunchClub = true
                rewardItem = FC_OAKVALE_REWARD
            elseif S.RelevantRegion == REGION_BANDITCAMP then
                S.CompletedBanditPunchClub = true
                rewardItem = FC_BANDIT_REWARD
            elseif S.RelevantRegion == REGION_KNOTHOLE then
                S.CompletedKnotholePunchClub = true
                rewardItem = FC_KNOTHOLE_REWARD
            end
            quest:GiveHeroObject(rewardItem, -1, false)
        end

        if cutsceneName == "CS_PUNCHCLUB_KG_FINALWIN" then
            quest:Pause(1.0)
            quest:FadeScreenIn()
        end

        CleanupAfterFight(quest, me)
        S.TylerInFight = false
        S.HeroBeatTyler = true
        quest:GiveHeroGold(Money)
        quest:GiveHeroExperience(FC_WIN_EXPERIENCE_GAIN * S.RelevantRegion)
        quest:GiveHeroRenownPoints(FC_WIN_RENOWN_GAIN * S.RelevantRegion)
        quest:EntitySetPersonalityOverrideByString(me, "OPINION_PERSONALITY_PUNCHCLUB_MEMBER_WON")
        me:ReleaseControl()
        PunchClubLeftReason = "TYLER_WON_AGAINST_TYLER"
    end

    return true
end

function Main(quest, me)
    local S = FisticuffsClubState

    while true do
        if AnsweredYes then
            S.HeroOfferedFisticuffsClubEntry = true
        end
        if not me:IsAlive() or S.EverybodyAttack then
            OnPredicateFail(quest, me)
            return
        end

        quest:EntitySetAsKillable(me, false, false)
        quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)

        if S.HeroInFisticuffsClub then
            quest:ClearThingHasInformation(me)
        else
            quest:SetThingHasInformation(me, false, true, false)
        end

        if S.TylerInFight then
            if not RunTylerBossFight(quest, me) then return end
        else
            local ringCentrePos = quest:GetThingWithScriptName("FisticuffsClubRing")
            local expectedItem  = FC_KNOTHOLE_REWARD
            if S.RelevantRegion == REGION_OAKVALE then
                expectedItem = FC_BOWERSTONE_REWARD
            elseif S.RelevantRegion == REGION_BANDITCAMP then
                expectedItem = FC_OAKVALE_REWARD
            elseif S.RelevantRegion == REGION_KNOTHOLE then
                expectedItem = FC_BANDIT_REWARD
            end

            local watchPos     = quest:GetThingWithScriptName("TylerWatchPos")
            local wantsToFight = false
            local addedRoute   = false

            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or S.EverybodyAttack or not quest:NewScriptFrame() then
                    OnPredicateFail(quest, me)
                    return
                end
            end

            local restartTop = false
            while me:IsAlive() and not S.EverybodyAttack do
                if PunchClubLeftReason ~= "NONE" then
                    local myHome = quest:GetRandomThingWithScriptName("FisticuffsUseThis")
                    me:ReleaseControl()
                    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                        if not me:IsAlive() or S.EverybodyAttack or not quest:NewScriptFrame() then
                            OnPredicateFail(quest, me)
                            return
                        end
                    end
                    me:ClearCommands()
                    if myHome and not myHome:IsNull() then
                        me:MoveToThing_NonBlocking(myHome, 2.0, ENTITY_MOVE_WALK, true, false, true, false)
                        while quest:IsDistanceBetweenThingsOver(me, myHome, 3.0) do
                            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                                me:ClearCommands()
                                local hero = quest:GetHero()
                                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                                local cid = quest:AddNewConversation(me, false, false)
                                quest:AddPersonToConversation(cid, hero)
                                quest:AddLineToConversation(cid, S.GetQuestText(PunchClubLeftReason), me, hero, false)
                                while not quest:IsConversationActive(cid) do
                                    if not me:IsAlive() or S.EverybodyAttack or not quest:NewScriptFrame() then
                                        me:ReleaseControl()
                                        OnPredicateFail(quest, me)
                                        return
                                    end
                                end
                                me:MoveToThing_NonBlocking(myHome, 2.0, ENTITY_MOVE_WALK, true, false, true, false)
                            end
                            if not me:IsAlive() or S.EverybodyAttack or not quest:NewScriptFrame() then
                                me:ReleaseControl()
                                OnPredicateFail(quest, me)
                                return
                            end
                        end
                    end
                    me:ReleaseControl()
                    quest:FadeOutAndKillEntity(me, true, 1.0, true)
                    return
                end

                local talkedToHero = me:MsgIsTalkedToBy("SCRIPT_NAME_HERO")

                if watchPos and not watchPos:IsNull()
                   and quest:IsDistanceBetweenThingsOver(me, watchPos, 2.0)
                   and not talkedToHero
                   and not addedRoute then
                    me:MoveToPosition_NonBlocking(watchPos:GetPos(), 1.0, ENTITY_MOVE_WALK, true, false)
                    addedRoute = true
                end
                if not me:IsPerformingScriptTask() and ringCentrePos and not ringCentrePos:IsNull() then
                    quest:EntitySetFacingAngleTowardsThing(me, ringCentrePos, false)
                end

                if not S.FisticuffsActive and not S.HeroInFisticuffsClub then
                    local myHome = quest:GetRandomThingWithScriptName("FisticuffsUseThis")
                    me:ReleaseControl()
                    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                        if not me:IsAlive() or S.EverybodyAttack or not quest:NewScriptFrame() then
                            OnPredicateFail(quest, me)
                            return
                        end
                    end
                    if myHome and not myHome:IsNull() then
                        me:MoveToThing_NonBlocking(myHome, 2.0, ENTITY_MOVE_RUN, true, false, true, false)
                        while quest:IsDistanceBetweenThingsOver(me, myHome, 3.0) do
                            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                                local hero = quest:GetHero()
                                local cid = quest:AddNewConversation(me, false, false)
                                quest:AddPersonToConversation(cid, hero)
                                quest:AddLineToConversation(cid, S.GetQuestText("TYLER_TOO_LATE_FOR_PUNCH_CLUB"), me, hero, false)
                            end
                            if not me:IsAlive() or S.EverybodyAttack or not quest:NewScriptFrame() then
                                me:ReleaseControl()
                                OnPredicateFail(quest, me)
                                return
                            end
                        end
                    end
                    me:ReleaseControl()
                    quest:FadeOutAndKillEntity(me, true, 1.0, true)
                    return
                end

                if IsHitByHeroNonHeal(me) then
                    local hero = quest:GetHero()
                    local cid = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(cid, hero)
                    quest:AddLineToConversation(cid, S.GetQuestText("TYLER_ON_HIT_10"), me, hero, false)
                    S.BeenAttacked()
                end

                ShownItem = me:MsgIsPresentedWithItem(expectedItem)

                if S.Village and not S.Village:IsNull() then
                    local crime = quest:IsReportedOrUnreportedCrimeKnown(S.Village)
                    if not OutstandingCrimes and crime then
                        quest:ClearThingHasInformation(me)
                        OutstandingCrimes = true
                    elseif OutstandingCrimes and not crime then
                        quest:SetThingHasInformation(me, false, true, false)
                        OutstandingCrimes = false
                    end
                end

                if not OutstandingCrimes and (talkedToHero or ShownItem) then
                    me:ClearCommands()
                    addedRoute = false
                    quest:StartMovieSequence()
                    quest:PauseAllNonScriptedEntities(true)

                    local skipToEnd = false
                    if S.CompletedThisPunchClub then
                        SpeakIfAlive(quest, me, S.GetQuestText("TYLER_REENTER"))
                    else
                        local hero = quest:GetHero()
                        if not ShownItem and not quest:IsObjectInThingsPossession(expectedItem, hero)
                           and S.RelevantRegion ~= REGION_BOWERSTONE then
                            SpeakIfAlive(quest, me, S.GetQuestText("TYLER_NOT_GOT_ENTRY_REQUIREMENTS"))
                            AnsweredYes = false
                            skipToEnd = true
                        else
                            if S.RelevantRegion == REGION_BOWERSTONE and not IntroducedPunchClub then
                                SpeakIfAlive(quest, me, S.GetQuestText("TYLER_PUNCHCLUB_INTRO"))
                                IntroducedPunchClub = true
                            end
                            if S.HeroOfferedFisticuffsClubEntry then
                                SpeakIfAlive(quest, me, S.GetQuestText("TYLER_FIGHT_START_10"))
                                S.TimeOut = false
                            else
                                SpeakIfAlive(quest, me, S.GetQuestText("TYLER_INTRO_10"))
                                SpeakIfAlive(quest, me, S.GetQuestText("TYLER_GOT_ENTRY_REQUIREMENTS"))
                                SpeakIfAlive(quest, me, S.GetQuestText("TYLER_INTRO_20"))
                            end
                        end
                    end

                    if not skipToEnd then
                        AnsweredYes = true
                        if not S.HeroOfferedFisticuffsClubEntry then
                            S.HeroOfferedFisticuffsClubEntry = true
                            me:ClearCommands()
                            SpeakIfAlive(quest, me, S.GetQuestText(S.CompletedThisPunchClub and "TYLER_INTRO_B_40" or "TYLER_INTRO_B"))
                        end

                        if AnsweredYes and S.HeroOfferedFisticuffsClubEntry then
                            local ans = quest:GiveHeroYesNoQuestion(
                                S.GetQuestText("TYLER_QUESTION_MONEY"),
                                "TEXT_OBJECT_HERO_ANSWER_YES",
                                "TEXT_OBJECT_HERO_ANSWER_NO",
                                ""
                            )
                            if ans == 1 then
                                wantsToFight = true
                            end
                        end

                        if S.HeroOfferedFisticuffsClubEntry and wantsToFight then
                            if quest:GetHeroGold() < FC_MINIMUM_FEE then
                                if quest:GetHealth(me) > 0.0 then
                                    me:Speak(me, S.GetQuestText("TYLER_NOT_ENOUGH_MONEY"), GROUP_SELECT_NONE, false, true, false)
                                end
                                wantsToFight = false
                            else
                                quest:GiveHeroGold(-FC_MINIMUM_FEE)
                                Money = FC_MINIMUM_FEE
                                S.HeroPaidEntryFee = true

                                local summons = quest:GetAllThingsWithScriptName("HeroSummonnedCreature")
                                for _, c in ipairs(summons) do
                                    if c and not c:IsNull() and c:IsAlive() then
                                        quest:RemoveThing(c, false, true)
                                    end
                                end

                                if not quest:NewScriptFrame() or not quest:NewScriptFrame() then
                                    quest:PauseAllNonScriptedEntities(false)
                                    quest:EndMovieSequence()
                                    me:ReleaseControl()
                                    return
                                end

                                local hero = quest:GetHero()
                                me:ClearCommands()
                                SpeakIfAlive(quest, me, S.GetQuestText("HERO_START_10"))
                                quest:SheatheHeroWeapons()
                                quest:ConfiscateAllHeroWeapons()
                                quest:SetHeroAsWearing("OBJECT_HERO_NO_SHIRT")
                                quest:SetHeroAsWearing("OBJECT_HERO_NO_GLOVES")
                                quest:SetHeroAsWearing("OBJECT_HERO_NO_HAT")

                                quest:PauseAllNonScriptedEntities(false)
                                quest:EndMovieSequence()
                                me:ReleaseControl()

                                quest:PlayCutscene(S.GetCutsceneName("START"), { HERO = hero, TYLER = me }, {}, {}, true)
                                S.HeroInFisticuffsClub = true
                                quest:ClearThingHasInformation(me)

                                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                                    if not me:IsAlive() or S.EverybodyAttack or not quest:NewScriptFrame() then
                                        OnPredicateFail(quest, me)
                                        return
                                    end
                                end
                            end
                        end
                    end

                    if quest:IsInMovieSequence() then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                    end
                end

                if not S.HeroOfferedFisticuffsClubEntry then
                    local rec = me:MsgReceivedMoney()
                    if rec then
                        quest:GiveHeroGold(rec)
                        local hero = quest:GetHero()
                        local cid = quest:AddNewConversation(me, false, false)
                        quest:AddPersonToConversation(cid, hero)
                        quest:AddLineToConversation(cid, S.GetQuestText("TYLER_MONEY_UNWANTED"), me, hero, false)
                    end
                end

                if S.HeroOfferedFisticuffsClubEntry and wantsToFight then
                    wantsToFight = false
                    if not FightWarmupRounds(quest, me) then
                        me:ReleaseControl()
                        OnPredicateFail(quest, me)
                        return
                    end

                    if not S.TimeOut then
                        while not S.RingCleared do
                            if not me:IsAlive() or S.EverybodyAttack or not quest:NewScriptFrame() then
                                me:ReleaseControl()
                                OnPredicateFail(quest, me)
                                return
                            end
                        end

                        me:ReleaseControl()
                        quest:PlayCutscene(S.GetCutsceneName("TYLERSTART"), { TYLER = me }, {}, {}, true)
                        quest:PlayCriteriaSoundOnThing(me, "BOXING_ROUND_BELL")
                        quest:GiveThingBestEnemyTarget(me, quest:GetHero())
                        quest:ModifyThingHealth(me, 100.0, false)
                        S.TylerInFight = true
                        restartTop = true
                        break
                    else
                        S.TylerInFight = false
                        me:ReleaseControl()
                        if S.LostWhileOutside then
                            local fighters = quest:GetAllThingsWithScriptName("RingFighter")
                            for _, f in ipairs(fighters) do
                                if f and not f:IsNull() and f:IsAlive() then
                                    quest:RemoveThing(f, false, false)
                                end
                            end
                            quest:PlayCutscene(S.GetCutsceneName("RUNFORESTRUN"), { TYLER = me }, {}, {}, true)
                            quest:CameraDefault()
                            PunchClubLeftReason = "TYLER_LOST_WHILE_OUTSIDE"
                        else
                            local hero = quest:GetHero()
                            quest:PlayCutscene(S.GetCutsceneName("ROUNDLOST"), { HERO = hero, TYLER = me }, {}, {}, true)
                            PunchClubLeftReason = "TYLER_LOST_BEFORE_TYLER"
                        end

                        S.PlayerLost = true
                        S.HeroInFisticuffsClub = false
                        quest:EntitySetPersonalityOverrideByString(me, "OPINION_PERSONALITY_PUNCHCLUB_MEMBER_LOST")
                        me:ReleaseControl()
                        while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                            if not me:IsAlive() or S.EverybodyAttack or not quest:NewScriptFrame() then
                                OnPredicateFail(quest, me)
                                return
                            end
                        end
                    end
                end

                if not quest:NewScriptFrame() then
                    me:ReleaseControl()
                    return
                end
            end

            if not restartTop then
                me:ReleaseControl()
                OnPredicateFail(quest, me)
                return
            end
        end
    end
end
