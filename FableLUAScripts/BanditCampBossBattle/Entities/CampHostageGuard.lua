-- CampHostageGuard entity script (ported from NScript::CQ_BanditCampBossBattleScript::CCampHostageGuard)

local GROUP_SELECT_NONE            = 0
local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14
local ENTITY_MOVE_WALK             = 0

local DropPass = true

function Init(quest, me)
    DropPass = true
    quest:AddItemToContainer(me, "OBJECT_BANDIT_CAMP_HOSTAGE_KEY")
    quest:EntitySetInFaction(me, "FACTION_TWINBLADE_CAMP_BANDITS")
    quest:EntitySetAsOpinionSourceByString(me, "OPINION_SOURCE_BANDIT_HOSTAGE_GUARD")
    quest:EntitySetDeathContainerAsEnabled(me, false)
    quest:SetThingHasInformation(me, false, true, false)
end

function OnPredicateFail(quest, me)
    if DropPass then
        quest:GiveHeroObject("OBJECT_BANDIT_CAMP_HOSTAGE_KEY", -1, false)
        DropPass = false
    end
end

local function SpeakWait(quest, me, key)
    local hero = quest:GetHero()
    if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
        me:Speak(hero, key, GROUP_SELECT_NONE, false, true, false)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame() then return false end
        end
    end
    return true
end

local function Acquire(quest, me)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame() then return false end
    end
    return true
end

local function HitByHeroNonHeal(me)
    return me:MsgIsHitBy("SCRIPT_NAME_HERO")
        or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
            and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
end

local PRE_GOAD_KEYS = {
    [0] = "TEXT_QST_009_HOSTAGE_GUARD_FIRST",
    [1] = "TEXT_QST_009_HOSTAGE_GUARD_SECOND",
    [2] = "TEXT_QST_009_HOSTAGE_GUARD_THIRD",
    [3] = "TEXT_QST_009_HOSTAGE_GUARD_FOURTH",
    [4] = "TEXT_QST_009_HOSTAGE_GUARD_FIFTH",
    [5] = "TEXT_QST_009_HOSTAGE_GUARD_SIXTH",
    [6] = "TEXT_QST_009_HOSTAGE_GUARD_SEVENTH",
}

local LATE_GOAD_KEYS = {
    [0] = "TEXT_QST_009_HOSTAGE_GUARD_LATE_CONVO_FIRST",
    [1] = "TEXT_QST_009_HOSTAGE_GUARD_LATE_CONVO_SECOND",
    [2] = "TEXT_QST_009_HOSTAGE_GUARD_LATE_CONVO_THIRD",
    [3] = "TEXT_QST_009_HOSTAGE_GUARD_LATE_CONVO_FOURTH",
    [4] = "TEXT_QST_009_HOSTAGE_GUARD_LATE_CONVO_FIFTH",
    [5] = "TEXT_QST_009_HOSTAGE_GUARD_LATE_CONVO_SIXTH",
}

function Main(quest, me)
    local S = BanditCampBossBattleState
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then OnPredicateFail(quest, me); return end
    if not Acquire(quest, me) then
        if not me:IsAlive() then OnPredicateFail(quest, me) end
        return
    end

    local goadingTimer = quest:RegisterTimer()
    local turnTimer    = quest:RegisterTimer()
    quest:SetTimer(goadingTimer, 0)
    quest:SetTimer(turnTimer, 0)

    local goadLevel = 0
    local hostage   = quest:GetNearestWithScriptName(me, "CampHostage")
    if hostage and not hostage:IsNull() then
        quest:EntitySetFacingAngleTowardsThing(me, hostage, false)
    end
    local markerAt  = 1
    local spokeOnce = false
    DropPass        = true

    local function Cleanup()
        quest:DeregisterTimer(goadingTimer)
        quest:DeregisterTimer(turnTimer)
    end

    local function AttackHeroAndSpin()
        quest:ClearThingHasInformation(me)
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            quest:GiveThingBestEnemyTarget(me, hero)
        end
        me:ReleaseControl()
        while me:IsAlive() do
            if not quest:NewScriptFrame() then
                if not me:IsAlive() or me:IsDead() then OnPredicateFail(quest, me) end
                Cleanup()
                return
            end
        end
        OnPredicateFail(quest, me)
        Cleanup()
    end

    -- Pre-rescue patrol & hostage goading
    while not S.HostagesRescued do
        local victim = quest:MsgOnHeroPickedPocket()
        if victim and not victim:IsNull() and victim:IsEqualTo(me) then
            DropPass = false
        end

        local hero = quest:GetHero()
        if hero and not hero:IsNull() and hostage and not hostage:IsNull()
           and quest:IsDistanceBetweenThingsUnder(me, hero, 7.0)
           and quest:IsDistanceBetweenThingsUnder(me, hostage, 12.0)
           and quest:GetTimer(goadingTimer) <= 0 then
            local tag = PRE_GOAD_KEYS[goadLevel] or PRE_GOAD_KEYS[5]
            if goadLevel < 6 then
                goadLevel = goadLevel + 1
            else
                goadLevel = 5
            end
            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            quest:AddLineToConversation(cid, tag, me, hero, false)
            quest:SetTimer(goadingTimer, 10)
        end

        local markerName = (markerAt == 1) and "GuardFirstMarker" or "GuardSecondMarker"
        local marker = quest:GetThingWithScriptName(markerName)
        if marker and not marker:IsNull() and quest:IsDistanceBetweenThingsOver(me, marker, 2.0) then
            me:MoveToPosition(marker:GetPos(), 1.0, ENTITY_MOVE_WALK)
        end
        if quest:GetTimer(turnTimer) <= 0 then
            markerAt = (markerAt == 1) and 2 or 1
            quest:SetTimer(turnTimer, 10)
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            me:ClearCommands()
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            local tag = spokeOnce and "TEXT_QST_009_HOSTAGE_GUARD_SECOND_CHAT"
                                   or "TEXT_QST_009_HOSTAGE_GUARD_FIRST_CHAT"
            spokeOnce = true
            local ok = SpeakWait(quest, me, tag)
            if hostage and not hostage:IsNull() then
                quest:EntitySetFacingAngleTowardsThing(me, hostage, false)
            end
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if not ok then Cleanup(); return end
        end

        if HitByHeroNonHeal(me) or S.HostageKilled then
            AttackHeroAndSpin()
            return
        end

        if S.HostagesRescued then break end
        if not me:IsAlive() then OnPredicateFail(quest, me); Cleanup(); return end
        if not quest:NewScriptFrame() then
            if not me:IsAlive() or me:IsDead() then OnPredicateFail(quest, me) end
            Cleanup()
            return
        end
    end

    -- Post-rescue behaviour (keeps existing goadLevel, guards first marker)
    quest:ClearThingHasInformation(me)
    local lateSpoke = false

    while me:IsAlive() do
        local victim = quest:MsgOnHeroPickedPocket()
        if victim and not victim:IsNull() and victim:IsEqualTo(me) then
            DropPass = false
        end

        local m1   = quest:GetThingWithScriptName("GuardFirstMarker")
        local hero = quest:GetHero()

        if m1 and not m1:IsNull() and quest:IsDistanceBetweenThingsOver(me, m1, 2.0) then
            me:MoveToPosition(m1:GetPos(), 1.0, ENTITY_MOVE_WALK)
        end

        if hero and not hero:IsNull() and m1 and not m1:IsNull()
           and quest:IsDistanceBetweenThingsUnder(me, hero, 7.0)
           and quest:IsDistanceBetweenThingsUnder(me, m1, 12.0)
           and quest:GetTimer(goadingTimer) <= 0 then
            local idx = (goadLevel <= 5) and goadLevel or 5
            local tag = LATE_GOAD_KEYS[idx]
            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            quest:AddLineToConversation(cid, tag, me, hero, false)

            if idx >= 5 then
                AttackHeroAndSpin()
                return
            end
            goadLevel = goadLevel + 1
            quest:SetTimer(goadingTimer, 10)
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            me:ClearCommands()
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            local tag = lateSpoke and "TEXT_QST_009_HOSTAGE_GUARD_LATE_SPEAK_SECOND"
                                   or "TEXT_QST_009_HOSTAGE_GUARD_LATE_SPEAK_FIRST"
            lateSpoke = true
            local ok = SpeakWait(quest, me, tag)
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if not ok then Cleanup(); return end
        end

        if HitByHeroNonHeal(me) then
            me:ClearCommands()
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            local ok = SpeakWait(quest, me, "TEXT_QST_009_HOSTAGE_GUARD_LATE_HIT")
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if not ok then Cleanup(); return end
            AttackHeroAndSpin()
            return
        end

        if not quest:NewScriptFrame() then
            if not me:IsAlive() or me:IsDead() then OnPredicateFail(quest, me) end
            Cleanup()
            return
        end
    end

    OnPredicateFail(quest, me)
    Cleanup()
end
