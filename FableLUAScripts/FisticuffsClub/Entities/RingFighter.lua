-- RingFighter entity script (ported from NScript::CV_FisticuffsClubScript::CRingFighter)

local ENTITY_MOVE_WALK            = 0
local FC_MINIMUM_FIGHTER_HEALTH   = 10
local HERO_ABILITY_HEAL_LIFE_SPELL = 0xE

function OnPredicateFail(quest, me)
    if me and not me:IsNull() and me:IsAlive() then
        quest:GiveThingBestEnemyTarget(me, quest:GetHero())
    end
end

function Main(quest, me)
    local S = FisticuffsClubState
    while not S.RoundStarted do
        if not me:IsAlive() or S.EverybodyAttack then
            OnPredicateFail(quest, me)
            return
        end
        if not quest:NewScriptFrame() then return end
    end

    quest:GiveThingBestEnemyTarget(me, quest:GetHero())

    while me:IsAlive() and not S.EverybodyAttack do
        local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
        if hitByHero then
            S.CheerNumber = S.CheerNumber + 0.25
        end

        local hero = quest:GetHero()
        if hero and not hero:IsNull() and hero:MsgIsHitBy("KHGRingFighter") then
            S.BooNumber = S.BooNumber + 4.0
        end

        if S.TimeOut then
            quest:ClearThingBestEnemyTarget(me)
            return
        end

        if quest:GetHealth(me) <= FC_MINIMUM_FIGHTER_HEALTH then
            break
        end

        if not quest:NewScriptFrame() then return end
    end

    if not me:IsAlive() or S.EverybodyAttack then
        OnPredicateFail(quest, me)
        return
    end

    local loserPos = quest:GetThingWithScriptName("LoserFighterPos")
    S.RoundStarted = false
    quest:ClearThingBestEnemyTarget(me)
    me:SetFriendsWithEverythingFlag(true)

    local hero = quest:GetHero()
    quest:PlayCutscene(S.GetCutsceneName("ROUNDWON"), { FIGHTER = me, HERO = hero }, {}, {}, true)

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or S.EverybodyAttack or not quest:NewScriptFrame() then
            OnPredicateFail(quest, me)
            return
        end
    end

    while me:IsPerformingScriptTask() do
        if not me:IsAlive() or S.EverybodyAttack or not quest:NewScriptFrame() then
            me:ReleaseControl()
            OnPredicateFail(quest, me)
            return
        end
    end

    if loserPos and not loserPos:IsNull() then
        me:MoveToThing_NonBlocking(loserPos, 1.0, ENTITY_MOVE_WALK, true, false, true, false)
    end
    S.RingCleared = true

    while not S.RoundStarted and not S.TylerInFight do
        if not me:IsAlive() or S.EverybodyAttack or not quest:NewScriptFrame() then
            me:ReleaseControl()
            OnPredicateFail(quest, me)
            return
        end
    end

    if loserPos and not loserPos:IsNull() then
        while quest:IsDistanceBetweenThingsOver(me, loserPos, 2.0) do
            if not me:IsPerformingScriptTask() then
                me:MoveToPosition_NonBlocking(loserPos:GetPos(), 0.0, ENTITY_MOVE_WALK, true, false)
            end
            if not me:IsAlive() or S.EverybodyAttack or not quest:NewScriptFrame() then
                me:ReleaseControl()
                OnPredicateFail(quest, me)
                return
            end
        end
    end

    me:ReleaseControl()
    quest:RemoveThing(me, false, true)
end
