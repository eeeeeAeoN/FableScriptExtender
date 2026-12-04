-- MurderTwistSheriff entity script (ported from NScript::CV_MurderTwistFinalScript::CMurderTwistSheriff)

local GROUP_SELECT_NONE            = 0
local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

local NextLine                     = 1
local HasGivenReminderToHero       = false
local HasBeingRumbledCutscenePlayed = false
local HasExpressedSuspicionToHero  = false
local HasSaidWellDoneToHero        = false
local PredicateFailed              = false

function Init(quest, me)
    quest:SetIsThingForcePushable(me, false)
    quest:SetIsPushableByHero(me, false)
    quest:EntitySetAsUseMovementInActions(me, false)
    quest:EntitySetAsKillable(me, false, true)
    quest:EntitySetAsDamageable(me, false)
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntityForceToLookAtThing(me, hero)
    end
    quest:SetThingHasInformation(me, false, false, false)

    NextLine                      = 1
    HasGivenReminderToHero        = false
    HasBeingRumbledCutscenePlayed = false
    HasExpressedSuspicionToHero   = false
    HasSaidWellDoneToHero         = false
    PredicateFailed               = false
end

function OnPersist(quest, me, context)
    HasGivenReminderToHero        = quest:PersistTransferBool(context, "HasGivenReminderToHero",        HasGivenReminderToHero)
    HasBeingRumbledCutscenePlayed = quest:PersistTransferBool(context, "HasBeingRumbledCutscenePlayed", HasBeingRumbledCutscenePlayed)
    HasExpressedSuspicionToHero   = quest:PersistTransferBool(context, "HasExpressedSuspicionToHero",   HasExpressedSuspicionToHero)
    HasSaidWellDoneToHero         = quest:PersistTransferBool(context, "HasSaidWellDoneToHero",         HasSaidWellDoneToHero)
end

function OnPredicateFail(quest, me, alreadyConfirmedKilled)
    if PredicateFailed then return end
    local killed = alreadyConfirmedKilled
        or (me and not me:IsNull() and (me:MsgIsKilledBy("") or me:IsDead()))
    if killed then
        PredicateFailed = true
        quest:GiveHeroMorality(MurderTwistConstants.HeroKillsSheriffMorality)
        quest:GiveHeroRenownPoints(MurderTwistConstants.HeroKillsSheriffRenown)
        MurderTwistFinalState.SheriffState = MurderTwistSheriffState.SS_KILLED
    end
end

local function CheckAlive(quest, me)
    if not me or me:IsNull() then return false end
    if me:MsgIsKilledBy("") or me:IsDead() or (not me:IsAlive() and quest:IsLevelLoaded("OakBay")) then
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

local function DoAskingHeroToKillAssassin(quest, me, attractTimer)
    local S    = MurderTwistFinalState
    local SS   = MurderTwistSheriffState
    local hero = quest:GetHero()

    if not S.TaskDeclined and quest:GetTimer(attractTimer) == 0
       and hero and not hero:IsNull()
       and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0)
       and quest:CanThingBe_Seen_ByOtherThing(hero, me) then
        quest:SetTimer(attractTimer, 10)
        local cid = quest:AddNewConversation(me, false, false)
        quest:AddPersonToConversation(cid, hero)
        quest:AddLineToConversation(cid, "TEXT_QST_B07_SHERIFF_ATTRACT", me, hero, false)
    end

    if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
        local trustsHero = not S.DoesAssassinTrustHero(quest)
        quest:StartMovieSequence("")
        quest:PauseAllNonScriptedEntities(true)

        local ok = true
        if not S.TaskDeclined then
            ok = SpeakWait(quest, me, "TEXT_QST_B07_SHERIFF_HERO_INTRO" .. S.GetHeroTitleAsLHTSTag(quest))
            if ok then ok = SpeakWait(quest, me, "TEXT_QST_B07_SHERIFF_HERO_INTRO_AFTERTITLE") end
            if ok then
                ok = SpeakWait(quest, me, trustsHero and "TEXT_QST_B07_SHERIFF_INTRO" or "TEXT_QST_B07_SHERIFF_INTRO_SUSS")
            end
        else
            ok = SpeakWait(quest, me, "TEXT_QST_B07_SHERIFF_HERO_FICKLE")
        end

        if ok then
            local ans = quest:GiveHeroYesNoQuestion(
                "TEXT_QST_B07_SHERIFF_QUESTION",
                "TEXT_OBJECT_HERO_ANSWER_YES",
                "TEXT_OBJECT_HERO_ANSWER_NO",
                ""
            )
            if ans == 1 then
                ok = SpeakWait(quest, me, trustsHero and "TEXT_QST_B07_SHERIFF_HERO_ACCEPTED" or "TEXT_QST_B07_SHERIFF_HERO_ACCEPTED_SUSS")
                S.SheriffState = SS.SS_WAITING
                local activeQuest = S.GetQuestName(quest)
                quest:GiveHeroQuestCardDirectly("OBJECT_QUEST_CARD_MURDER_TWIST", activeQuest, true)
                quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_MURDER_TWIST_OBJECTIVE_KILL_ASSASSIN", "BanditCampBoss", "")
                S.TaskDeclined = false
            else
                ok = SpeakWait(quest, me, trustsHero and "TEXT_QST_B07_SHERIFF_HERO_DECLINED" or "TEXT_QST_B07_SHERIFF_HERO_DECLINED_SUSS")
                S.TaskDeclined = true
            end
        end

        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
        if not ok then return false end
    end

    if IsHitByHeroNonHeal(me) then
        local prefix = S.TaskDeclined and "TEXT_QST_B07_SHERIFF_ATTACKED" or "TEXT_QST_B07_SHERIFF_ATTACKED_BEFORE_INTRO"
        S.WaitForEnflameReactionIfNecessary(quest, me)
        if not WidescreenSpeak(quest, me, NextCyclicTag(prefix)) then return false end
    end

    return true
end

local function DoRemindingHeroToKillAssassin(quest, me)
    local S  = MurderTwistFinalState
    local AS = MurderTwistAssassinState

    if S.AssassinState == AS.AS_FOUND then
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if not WidescreenSpeak(quest, me, "TEXT_QST_B07_SHERIFF_HERO_RETURNED") then return false end
        end
        if IsHitByHeroNonHeal(me) then
            S.WaitForEnflameReactionIfNecessary(quest, me)
            if not WidescreenSpeak(quest, me, NextCyclicTag("TEXT_QST_B07_SHERIFF_ATTACKED_HERO_LOST")) then return false end
        end
    elseif S.AssassinState == AS.AS_WAITING then
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            local tag
            if not HasGivenReminderToHero then
                tag = "TEXT_QST_B07_SHERIFF_HERO_LOST"
                HasGivenReminderToHero = true
            else
                tag = NextCyclicTag("TEXT_QST_B07_SHERIFF_HERO_LOST")
            end
            if not WidescreenSpeak(quest, me, tag) then return false end
        end
        if IsHitByHeroNonHeal(me) then
            S.WaitForEnflameReactionIfNecessary(quest, me)
            if not WidescreenSpeak(quest, me, NextCyclicTag("TEXT_QST_B07_SHERIFF_ATTACKED_HERO_LOST")) then return false end
        end
    end
    return true
end

local function DoBecomingSuspiciousOfHero(quest, me)
    local S  = MurderTwistFinalState
    local SS = MurderTwistSheriffState

    if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
        local tag
        if not HasExpressedSuspicionToHero then
            tag = "TEXT_QST_B07_SHERIFF_ASSASSIN_FOUND_NOT_KILLED"
            HasExpressedSuspicionToHero = true
        else
            tag = NextCyclicTag("TEXT_QST_B07_SHERIFF_ASSASSIN_FOUND_NOT_KILLED")
        end
        if not WidescreenSpeak(quest, me, tag) then return false end
    end

    if IsHitByHeroNonHeal(me) then
        S.WaitForEnflameReactionIfNecessary(quest, me)
        if not WidescreenSpeak(quest, me, "TEXT_QST_B07_SHERIFF_HERO_SUSSED") then return false end
        S.SheriffState = SS.SS_ANGERED
    end
    return true
end

local function DoGivingRewardToHero(quest, me)
    local S  = MurderTwistFinalState
    local SS = MurderTwistSheriffState

    if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
        quest:StartMovieSequence("")
        quest:PauseAllNonScriptedEntities(true)
        local ok = SpeakWait(quest, me, "TEXT_QST_B07_SHERIFF_ASSASSIN_KILLED")
        if ok then
            quest:GiveHeroGold(1000)
            S.SheriffState = SS.SS_PLEASED
        end
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
        if not ok then return false end
    end

    if IsHitByHeroNonHeal(me) then
        S.WaitForEnflameReactionIfNecessary(quest, me)
        if not WidescreenSpeak(quest, me, "TEXT_QST_B07_SHERIFF_ASSASSIN_KILLED_HERO_SUSSED") then return false end
        S.SheriffState = SS.SS_ANGERED
    end
    return true
end

local function DoSayingWellDoneToHero(quest, me)
    local S  = MurderTwistFinalState
    local SS = MurderTwistSheriffState

    if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
        local tag
        if not HasSaidWellDoneToHero then
            tag = "TEXT_QST_B07_SHERIFF_PLEASED"
            HasSaidWellDoneToHero = true
        else
            tag = NextCyclicTag("TEXT_QST_B07_SHERIFF_PLEASED")
        end
        if not WidescreenSpeak(quest, me, tag) then return false end
    end

    if IsHitByHeroNonHeal(me) then
        S.WaitForEnflameReactionIfNecessary(quest, me)
        if not WidescreenSpeak(quest, me, "TEXT_QST_B07_SHERIFF_PLEASED_ATTACKED") then return false end
        S.SheriffState = SS.SS_ANGERED
    end
    return true
end

function Main(quest, me)
    local S  = MurderTwistFinalState
    local SS = MurderTwistSheriffState
    local AS = MurderTwistAssassinState

    if not quest:NewScriptFrame() then return end
    if not CheckAlive(quest, me) then return end

    quest:SetCreatureBrain(me, "BRAIN_MELEE_GUARD")

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not CheckAlive(quest, me) or not quest:NewScriptFrame() then return end
    end

    S.Sheriff = me
    local attractTimer = quest:RegisterTimer()

    -- Phase 1: looking for hero
    while S.SheriffState == SS.SS_LOOKING_FOR_HERO do
        if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
            quest:DeregisterTimer(attractTimer)
            me:ReleaseControl()
            return
        end
        if not DoAskingHeroToKillAssassin(quest, me, attractTimer) then
            quest:DeregisterTimer(attractTimer)
            me:ReleaseControl()
            return
        end
    end

    -- Phase 2: reminding hero while assassin waiting/found
    while S.AssassinState <= AS.AS_FOUND do
        if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
            quest:DeregisterTimer(attractTimer)
            me:ReleaseControl()
            return
        end
        if not DoRemindingHeroToKillAssassin(quest, me) then
            quest:DeregisterTimer(attractTimer)
            me:ReleaseControl()
            return
        end
    end

    -- Phase 3: waiting on result
    while S.SheriffState == SS.SS_WAITING do
        if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
            quest:DeregisterTimer(attractTimer)
            me:ReleaseControl()
            return
        end

        local hero = quest:GetHero()
        if not HasBeingRumbledCutscenePlayed and hero and not hero:IsNull()
           and quest:GetDistanceBetweenThings(me, hero) <= 7.0 then
            S.PlayBeingRumbledCutscene(quest)
            HasBeingRumbledCutscenePlayed = true
        end

        if S.AssassinState == AS.AS_PLEASED or S.AssassinState == AS.AS_ANGERED then
            if not DoBecomingSuspiciousOfHero(quest, me) then
                quest:DeregisterTimer(attractTimer)
                me:ReleaseControl()
                return
            end
        elseif S.AssassinState == AS.AS_KILLED then
            if not DoGivingRewardToHero(quest, me) then
                quest:DeregisterTimer(attractTimer)
                me:ReleaseControl()
                return
            end
        end
    end

    -- Phase 4: pleased
    while S.SheriffState == SS.SS_PLEASED do
        if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
            quest:DeregisterTimer(attractTimer)
            me:ReleaseControl()
            return
        end
        if not DoSayingWellDoneToHero(quest, me) then
            quest:DeregisterTimer(attractTimer)
            me:ReleaseControl()
            return
        end
    end

    -- Phase 5: angered (attack hero)
    if S.SheriffState == SS.SS_ANGERED then
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            quest:GiveThingBestEnemyTarget(me, hero)
        end
        quest:EntitySetAsKillable(me, true, true)
        quest:EntitySetAsDamageable(me, true)
        quest:SetIsPushableByHero(me, true)
        quest:EntitySetAsUseMovementInActions(me, true)
        me:ReleaseControl()

        while CheckAlive(quest, me) do
            if not quest:NewScriptFrame() then break end
        end
        CheckAlive(quest, me)
        quest:DeregisterTimer(attractTimer)
        return
    end

    while CheckAlive(quest, me) do
        if not quest:NewScriptFrame() then break end
    end
    quest:DeregisterTimer(attractTimer)
    me:ReleaseControl()
end
