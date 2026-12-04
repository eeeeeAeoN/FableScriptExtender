-- MurderTwistAssassin entity script (ported from NScript::CV_MurderTwistFinalScript::CMurderTwistAssassin)

local GROUP_SELECT_NONE            = 0
local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

local NextLine          = 1
local HasBeenThreatened = false
local HasGivenIntroToHero = false
local PredicateFailed   = false

function Init(quest, me)
    NextLine            = 1
    HasBeenThreatened   = false
    HasGivenIntroToHero = false
    PredicateFailed     = false

    if MurderTwistFinalState.SheriffState == MurderTwistSheriffState.SS_LOOKING_FOR_HERO then
        quest:RemoveThing(me, false, true)
        return
    end

    quest:SetIsThingForcePushable(me, false)
    quest:SetIsPushableByHero(me, false)
    quest:EntitySetAsUseMovementInActions(me, false)
    quest:EntitySetAsKillable(me, false, true)
    quest:EntitySetAsDamageable(me, false)
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntityForceToLookAtThing(me, hero)
    end
    quest:SetThingHasInformation(me, false, true, false)
    me:SetFriendsWithEverythingFlag(true)
    quest:SetThingPersistent(me, true)
end

function OnPersist(quest, me, context)
    HasBeenThreatened   = quest:PersistTransferBool(context, "HasBeenThreatened",   HasBeenThreatened)
    HasGivenIntroToHero = quest:PersistTransferBool(context, "HasGivenIntroToHero", HasGivenIntroToHero)
end

function OnPredicateFail(quest, me, alreadyConfirmedKilled)
    if PredicateFailed then return end
    local killed = alreadyConfirmedKilled
        or (me and not me:IsNull() and (me:MsgIsKilledBy("") or me:IsDead()))
    if killed then
        PredicateFailed = true
        local C = MurderTwistConstants
        MurderTwistFinalState.AssassinState = MurderTwistAssassinState.AS_KILLED
        quest:GiveHeroMorality(C.HeroKillsAssassinMorality)
        quest:GiveHeroRenownPoints(C.HeroKillsAssassinRenown)
        quest:GiveHeroObject(C.HeroKillsAssassinProofOfKill, -1, false)
        quest:SetQuestCardObjective(
            MurderTwistFinalState.GetQuestName(quest),
            "TEXT_QUEST_MURDER_TWIST_OBJECTIVE_RETURN",
            "OakBay",
            ""
        )
    end
end

local function CheckAlive(quest, me)
    if not me or me:IsNull() then return false end
    if me:MsgIsKilledBy("") or me:IsDead() or (not me:IsAlive() and quest:IsLevelLoaded("BanditCampBoss")) then
        OnPredicateFail(quest, me, true)
        return false
    end
    return me:IsAlive()
end

local function IsHitByHeroNonHeal(me)
    return me:MsgIsHitBy("SCRIPT_NAME_HERO")
        or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
            and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
end

local function SpeakWait(quest, me, key)
    local hero = quest:GetHero()
    if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
        me:Speak(hero, key, GROUP_SELECT_NONE, false, true, false)
        while me:IsPerformingScriptTask() do
            if not CheckAlive(quest, me) or not quest:NewScriptFrame() then return false end
        end
    end
    return true
end

local function WidescreenSpeak(quest, me, key)
    quest:StartMovieSequence("")
    quest:PauseAllNonScriptedEntities(true)
    local ok = SpeakWait(quest, me, key)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    return ok
end

local function NextCyclicTag(prefix)
    if NextLine > 2 then NextLine = 1 end
    local tag = prefix .. tostring(NextLine)
    NextLine = NextLine + 1
    return tag
end

local function IsFeelingThreatened(quest, me)
    if not quest:IsPlayerWieldingWeapon() then return false end
    local target = quest:GetHeroTargetedThing()
    local hero   = quest:GetHero()
    if not target or target:IsNull() or not target:IsEqualTo(me) then return false end
    return hero ~= nil and not hero:IsNull()
        and quest:GetDistanceBetweenThings(hero, me) <= MurderTwistConstants.AssassinThreatDist
end

local function DoDealWithHero(quest, me)
    local S  = MurderTwistFinalState
    local AS = MurderTwistAssassinState
    local C  = MurderTwistConstants

    quest:StartMovieSequence("")
    quest:PauseAllNonScriptedEntities(true)

    local ok = SpeakWait(quest, me, "TEXT_QST_B07_ASSASSIN_ATTACKED")
    if ok then
        local ans1 = quest:GiveHeroYesNoQuestion(
            "TEXT_QST_B07_ASSASSIN_BRIBE_QUESTION",
            "TEXT_OBJECT_HERO_ANSWER_YES",
            "TEXT_OBJECT_HERO_ANSWER_NO",
            ""
        )
        if ans1 == 1 then
            ok = SpeakWait(quest, me, "TEXT_QST_B07_ASSASSIN_BRIBE_ACCEPTED")
            if ok then
                quest:GiveHeroGold(2000)
                ok = SpeakWait(quest, me, "TEXT_QST_B07_ASSASSIN_BRIBE_ACCEPTED_THANKS")
                S.AssassinState = AS.AS_PLEASED
                quest:GiveHeroMorality(C.HeroTakesAssassinGoldMorality)
                quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_MURDER_TWIST_OBJECTIVE_KILL_SHERIFF", "OakBay", "")
            end
        else
            ok = SpeakWait(quest, me, "TEXT_QST_B07_ASSASSIN_BRIBE2")
            if ok then
                local ans2 = quest:GiveHeroYesNoQuestion(
                    "TEXT_QST_B07_ASSASSIN_BRIBE2_QUESTION",
                    "TEXT_OBJECT_HERO_ANSWER_YES",
                    "TEXT_OBJECT_HERO_ANSWER_NO",
                    ""
                )
                if ans2 == 1 then
                    ok = SpeakWait(quest, me, "TEXT_QST_B07_ASSASSIN_BRIBE2_ACCEPTED")
                    if ok then
                        quest:GiveHeroGold(2500)
                        ok = SpeakWait(quest, me, "TEXT_QST_B07_ASSASSIN_BRIBE2_ACCEPTED_THANKS")
                        S.AssassinState = AS.AS_PLEASED
                        quest:GiveHeroMorality(C.HeroTakesAssassinGoldMorality)
                        quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_MURDER_TWIST_OBJECTIVE_KILL_SHERIFF", "OakBay", "")
                    end
                else
                    ok = SpeakWait(quest, me, "TEXT_QST_B07_ASSASSIN_BRIBE2_DECLINED")
                    S.AssassinState = AS.AS_ANGERED
                end
            end
        end
    end

    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    return ok
end

function Main(quest, me)
    local S  = MurderTwistFinalState
    local AS = MurderTwistAssassinState

    if not quest:NewScriptFrame() then return end
    if not CheckAlive(quest, me) then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not CheckAlive(quest, me) or not quest:NewScriptFrame() then return end
    end

    S.DoesAssassinTrustHero(quest)

    -- Phase 1: waiting / found
    while S.AssassinState <= AS.AS_FOUND do
        if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
            me:ReleaseControl()
            return
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            quest:StartMovieSequence("")
            quest:PauseAllNonScriptedEntities(true)
            local ok = true
            if not HasGivenIntroToHero then
                ok = SpeakWait(quest, me, "TEXT_QST_B07_ASSASSIN_INTRO")
                if ok then ok = SpeakWait(quest, me, "TEXT_QST_B07_ASSASSIN_INTRO_FINISHED") end
                S.AssassinState     = AS.AS_FOUND
                HasGivenIntroToHero = true
            else
                ok = SpeakWait(quest, me, NextCyclicTag("TEXT_QST_B07_ASSASSIN_START"))
            end
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if not ok then me:ReleaseControl(); return end
        end

        local threatened = IsFeelingThreatened(quest, me)
        if not HasBeenThreatened and threatened then
            quest:StartMovieSequence("")
            quest:PauseAllNonScriptedEntities(true)
            local ok = SpeakWait(quest, me, "TEXT_QST_B07_ASSASSIN_THREATENED")
            quest:SheatheHeroWeapons()
            while ok and quest:IsPlayerWieldingWeapon() do
                if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
                    ok = false
                    break
                end
            end
            HasBeenThreatened = true
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if not ok then me:ReleaseControl(); return end
        end

        if IsHitByHeroNonHeal(me) or (HasBeenThreatened and IsFeelingThreatened(quest, me)) then
            S.WaitForEnflameReactionIfNecessary(quest, me)
            if not DoDealWithHero(quest, me) then
                me:ReleaseControl()
                return
            end
        end
    end

    -- Phase 2: pleased (reminding hero to kill sheriff)
    while S.AssassinState == AS.AS_PLEASED do
        if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
            me:ReleaseControl()
            return
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if not WidescreenSpeak(quest, me, NextCyclicTag("TEXT_QST_B07_ASSASSIN_TASK_INCOMPLETE")) then
                me:ReleaseControl()
                return
            end
        end

        if IsHitByHeroNonHeal(me) then
            S.WaitForEnflameReactionIfNecessary(quest, me)
            if not WidescreenSpeak(quest, me, "TEXT_QST_B07_ASSASSIN_DOUBLE_CROSSED") then
                me:ReleaseControl()
                return
            end
            S.AssassinState = AS.AS_ANGERED
        end
    end

    -- Phase 3: angered (attack hero)
    if S.AssassinState == AS.AS_ANGERED then
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            quest:GiveThingBestEnemyTarget(me, hero)
        end
        quest:EntitySetAsKillable(me, true, true)
        quest:EntitySetAsDamageable(me, true)
        quest:SetIsPushableByHero(me, true)
        quest:EntitySetAsUseMovementInActions(me, true)
        me:SetFriendsWithEverythingFlag(false)
        me:ReleaseControl()

        while CheckAlive(quest, me) do
            if not quest:NewScriptFrame() then break end
        end
        CheckAlive(quest, me)
        return
    end

    while CheckAlive(quest, me) do
        if not quest:NewScriptFrame() then break end
    end
    me:ReleaseControl()
end
