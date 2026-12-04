-- MurderTwistAssassinGuard entity script (ported from NScript::CV_MurderTwistFinalScript::CMurderTwistAssassinGuard)

local GROUP_SELECT_NONE            = 0
local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

local NextLine      = 1
local HasBeenSpokenTo = false

function Init(quest, me)
    NextLine        = 1
    HasBeenSpokenTo = false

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
    me:SetFriendsWithEverythingFlag(true)
    quest:SetThingPersistent(me, true)
end

function OnPersist(quest, me, context)
    HasBeenSpokenTo = quest:PersistTransferBool(context, "HasBeenSpokenTo", HasBeenSpokenTo)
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

local function NextCyclicTag(prefix, ds)
    if NextLine > 2 then NextLine = 1 end
    local tag = prefix .. ds .. tostring(NextLine)
    NextLine = NextLine + 1
    return tag
end

function Main(quest, me)
    local S  = MurderTwistFinalState
    local AS = MurderTwistAssassinState

    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end

    S.DoesAssassinTrustHero(quest)
    local ds = me:GetDataString()

    -- Phase 1: waiting / found
    while S.AssassinState <= AS.AS_FOUND do
        if not me:IsAlive() or not quest:NewScriptFrame() then me:ReleaseControl(); return end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            local tag
            if not HasBeenSpokenTo then
                tag = "TEXT_QST_B07_HENCHMAN_BUSY" .. ds
                HasBeenSpokenTo = true
            else
                tag = NextCyclicTag("TEXT_QST_B07_HENCHMAN_BUSY", ds)
            end
            if not WidescreenSpeak(quest, me, tag) then me:ReleaseControl(); return end
        end

        if IsHitByHeroNonHealNonEnflame(me) then
            if not WidescreenSpeak(quest, me, NextCyclicTag("TEXT_QST_B07_HENCHMAN_ATTACKED", ds)) then
                me:ReleaseControl()
                return
            end
        end
    end

    -- Phase 2: pleased
    while S.AssassinState == AS.AS_PLEASED do
        if not me:IsAlive() or not quest:NewScriptFrame() then me:ReleaseControl(); return end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if not WidescreenSpeak(quest, me, NextCyclicTag("TEXT_QST_B07_HENCHMAN_THANKS", ds)) then
                me:ReleaseControl()
                return
            end
        end

        if IsHitByHeroNonHealNonEnflame(me) then
            if not WidescreenSpeak(quest, me, "TEXT_QST_B07_HENCHMAN_DOUBLE_CROSSED" .. ds) then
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
        return
    end

    while me:IsAlive() do
        if not quest:NewScriptFrame() then break end
    end
    me:ReleaseControl()
end
