-- WiseVillager entity script (ported from NScript::CV_MayorsInvitationScript::CWiseVillager)

local GROUP_SELECT_NONE            = 0
local SCRIPT_AI_PRIORITY_MEDIUM    = 2
local SCRIPT_AI_PRIORITY_HIGH      = 3
local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

local NumTimesHit     = 0
local PredicateFailed = false

function Init(quest, me)
    NumTimesHit     = 0
    PredicateFailed = false
    quest:EntitySetPersonalityOverrideByString(me, "OPINION_PERSONALITY_MI_HELPFUL_VILLAGER")
end

function OnPredicateFail(quest, me)
    if PredicateFailed then return end
    PredicateFailed = true
end

local function CheckAlive(quest, me)
    if me:MsgIsKilledBy("") then
        OnPredicateFail(quest, me)
        return false
    end
    return me:IsAlive()
end

local function Acquire(quest, thing, priority)
    while not thing:AcquireControl(priority) do
        if not CheckAlive(quest, thing) or not quest:NewScriptFrame() then return false end
    end
    return true
end

local function IsHitByHeroNonHeal(me)
    return me:MsgIsHitBy("SCRIPT_NAME_HERO")
        or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
            and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
end

function Main(quest, me)
    local S = MayorsInvitationState

    if not quest:NewScriptFrame() then return end
    if not CheckAlive(quest, me) then return end

    if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGH) then return end
    quest:SetThingHasInformation(me, false, true, false)
    quest:SetThingPersistent(me, true)

    -- Phase 1: Hints before Thunder duel concludes
    while not S.HeroHasDefeatedThunder and not S.HeroHasLostToThunder do
        if IsHitByHeroNonHeal(me) then
            if NumTimesHit < 3 then
                me:ReleaseControl()
                if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then return end
                NumTimesHit = NumTimesHit + 1
            else
                quest:ClearThingHasInformation(me)
                me:ReleaseControl()
                quest:EntityAttachToScript(me, S.GetQuestName(quest))
                while CheckAlive(quest, me) do
                    if not quest:NewScriptFrame() then return end
                end
                return
            end
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            me:ReleaseControl()
            if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then return end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            local hero = quest:GetHero()
            if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
                local tag
                if quest:GetMasterGameState("StruckDealWithLadyGrey") and S.WhichQuest == 5 then
                    tag = "TEXT_QST_044_HELPFUL_VILLAGER_HINT_5_ALT"
                else
                    tag = "TEXT_QST_044_HELPFUL_VILLAGER_HINT_" .. tostring(S.WhichQuest)
                end
                me:Speak(hero, tag, GROUP_SELECT_NONE, false, true, false)
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

            me:ReleaseControl()
            if not Acquire(quest, me, SCRIPT_AI_PRIORITY_MEDIUM) then return end
        end

        if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
            me:ReleaseControl()
            return
        end
    end

    -- Phase 2: Post-duel proposal
    while not me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") do
        if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
            me:ReleaseControl()
            return
        end
    end

    me:ReleaseControl()
    if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then return end

    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)

    local hero = quest:GetHero()
    if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
        me:Speak(hero, "TEXT_QST_044_HELPFUL_VILLAGER_ALTERNATIVE", GROUP_SELECT_NONE, false, true, false)
    end

    local ans = quest:GiveHeroYesNoQuestion(
        "TEXT_QST_044_HELPFUL_VILLAGER_PROPOSAL",
        "TEXT_OBJECT_HERO_ANSWER_YES",
        "TEXT_OBJECT_HERO_ANSWER_NO",
        ""
    )

    if ans == 1 then
        if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
            me:Speak(hero, "TEXT_QST_044_HELPFUL_VILLAGER_ACCEPTED", GROUP_SELECT_NONE, false, true, false)
        end
        quest:EntitySetAsMarryable(me, true)
        quest:EntitySetAsAllowedToFollowHero(me, true)
        S.MissionFailed = true
    end

    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    quest:ClearThingHasInformation(me)
    quest:EntityResetAsPureAINarrator(me)
    me:ReleaseControl()
end
