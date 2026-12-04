-- MurderTwistSheriffGuard entity script (ported from NScript::CV_MurderTwistFinalScript::CMurderTwistSheriffGuard)

local GROUP_SELECT_NONE            = 0
local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

local NextLine = 1
local ID       = 0
local Name     = "_WEAK"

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

    ID       = tonumber(me:GetDataString()) or 0
    Name     = (ID == 0) and "_WEAK" or "_TOUGH"
    NextLine = 1
end

local function IsHitByHeroNonHealNonEnflame(me)
    if MurderTwistFinalState.HasHeroEnflamedEntity(me) then
        return false
    end
    return me:MsgIsHitBy("SCRIPT_NAME_HERO")
        or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
            and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
end

local function WidescreenSpeak(quest, me, key)
    quest:StartMovieSequence("")
    quest:PauseAllNonScriptedEntities(true)
    local hero = quest:GetHero()
    if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
        me:Speak(hero, key, GROUP_SELECT_NONE, false, true, false)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame() then
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                return false
            end
        end
    end
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    return true
end

local function NextCyclicTag(prefix)
    if NextLine > 2 then NextLine = 1 end
    local tag = prefix .. Name .. tostring(NextLine)
    NextLine = NextLine + 1
    return tag
end

local function HandleTalkAndHit(quest, me, talkPrefix, hitPrefix, cyclicHit)
    if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
        if not WidescreenSpeak(quest, me, NextCyclicTag(talkPrefix)) then return false end
    end
    if IsHitByHeroNonHealNonEnflame(me) then
        local tag = cyclicHit and NextCyclicTag(hitPrefix) or (hitPrefix .. Name)
        if not WidescreenSpeak(quest, me, tag) then return false end
        return "HIT"
    end
    return true
end

function Main(quest, me)
    local S  = MurderTwistFinalState
    local SS = MurderTwistSheriffState
    local AS = MurderTwistAssassinState

    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then return end

    quest:SetCreatureBrain(me, "BRAIN_MELEE_GUARD")

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end

    S.Guards[ID] = me

    -- Phase 1
    while S.SheriffState == SS.SS_LOOKING_FOR_HERO do
        if not me:IsAlive() or not quest:NewScriptFrame() then me:ReleaseControl(); return end
        local talkPrefix = S.TaskDeclined and "TEXT_QST_B07_GUARD_TASK_DECLINED" or "TEXT_QST_B07_GUARD_GREETING"
        if not HandleTalkAndHit(quest, me, talkPrefix, "TEXT_QST_B07_GUARD_ATTACKED", true) then
            me:ReleaseControl(); return
        end
    end

    -- Phase 2
    while S.AssassinState == AS.AS_WAITING and S.SheriffState ~= SS.SS_ANGERED do
        if not me:IsAlive() or not quest:NewScriptFrame() then me:ReleaseControl(); return end
        if not HandleTalkAndHit(quest, me, "TEXT_QST_B07_GUARD_TASK_ACCEPTED", "TEXT_QST_B07_GUARD_TASK_ACCEPTED_ATTACKED", true) then
            me:ReleaseControl(); return
        end
    end

    -- Phase 3
    while S.AssassinState ~= AS.AS_KILLED and S.SheriffState ~= SS.SS_ANGERED do
        if not me:IsAlive() or not quest:NewScriptFrame() then me:ReleaseControl(); return end
        if not HandleTalkAndHit(quest, me, "TEXT_QST_B07_GUARD_TASK_INCOMPLETE", "TEXT_QST_B07_GUARD_TASK_INCOMPLETE_ATTACKED", true) then
            me:ReleaseControl(); return
        end
    end

    -- Phase 4
    while S.AssassinState == AS.AS_KILLED and S.SheriffState == SS.SS_WAITING do
        if not me:IsAlive() or not quest:NewScriptFrame() then me:ReleaseControl(); return end
        if not HandleTalkAndHit(quest, me, "TEXT_QST_B07_GUARD_ASSASSIN_DEFEATED", "TEXT_QST_B07_GUARD_ASSASSIN_DEFEATED_ATTACKED", true) then
            me:ReleaseControl(); return
        end
    end

    -- Phase 5
    while S.SheriffState == SS.SS_PLEASED do
        if not me:IsAlive() or not quest:NewScriptFrame() then me:ReleaseControl(); return end
        local res = HandleTalkAndHit(quest, me, "TEXT_QST_B07_GUARD_GRATEFUL_SHERIFF", "TEXT_QST_B07_GUARD_GRATEFUL_SHERIFF_ATTACKED", false)
        if not res then
            me:ReleaseControl(); return
        elseif res == "HIT" then
            S.SheriffState = SS.SS_ANGERED
        end
    end

    -- Phase 6: angered (attack hero)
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
        return
    end

    while me:IsAlive() do
        if not quest:NewScriptFrame() then break end
    end
    me:ReleaseControl()
end
