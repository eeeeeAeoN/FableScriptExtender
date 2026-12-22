-- CROWDBANDITS entity script (ported from NScript::CQ_BanditCampBossBattleScript::CCROWDBANDITS)

local SCRIPT_AI_PRIORITY_HIGHEST   = 4
local HERO_ABILITY_HEAL_LIFE_SPELL = 14
local CUTSCENE_BEHAVIOUR_PAUSED    = 1

local deathHandled = false

function Init(quest, me)
    deathHandled = false
end

function OnPredicateFail(quest, me)
    if deathHandled then return end
    local S = BanditCampBossBattleState
    if me and not me:IsNull() and me:MsgIsKilledBy("SCRIPT_NAME_HERO") then
        deathHandled = true
        S.AngryBanditNeeded = S.AngryBanditNeeded + 1
    end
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

function Main(quest, me)
    local S = BanditCampBossBattleState
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then OnPredicateFail(quest, me); return end

    quest:EntitySetTargetable(me, false)
    quest:EntitySetAsDamageable(me, false)
    quest:SetIsPushableByHero(me, false)
    quest:EntitySetAbleToBeEngagedInCombat(me, false)

    while not S.BanditKingFightStarted do
        if not me:IsAlive() then OnPredicateFail(quest, me); return end
        if not quest:NewScriptFrame() then return end
    end

    quest:EntitySetAsUseMovementInActions(me, false)
    local village = quest:GetNearestWithDefName(me, "VILLAGE_BANDIT_CAMP_BOSS")
    if village and not village:IsNull() then
        quest:EntityAttachToVillage(me, village)
    end
    quest:SetThingPersistent(me, false)

    if not Acquire(quest, me) then
        if not me:IsAlive() then OnPredicateFail(quest, me) end
        return
    end
    me:ClearCommands()

    local king           = quest:GetNearestWithScriptName(me, "BanditKing")
    local kingHealthLast = S.KingHealth
    local actionTimer    = quest:RegisterTimer()
    quest:SetTimer(actionTimer, 0)
    local setPaused      = false

    local function Cleanup()
        quest:DeregisterTimer(actionTimer)
    end

    -- Boss-fight spectator & close-range melee reaction loop
    while not S.BanditKingFightEnded do
        if S.BanditsNeededForCutscene then
            quest:EntitySetAsUseMovementInActions(me, true)
            me:ReleaseControl()
            while S.BanditsNeededForCutscene do
                if not me:IsAlive() then OnPredicateFail(quest, me); Cleanup(); return end
                if not quest:NewScriptFrame() then Cleanup(); return end
            end
            if not Acquire(quest, me) then
                if not me:IsAlive() then OnPredicateFail(quest, me) end
                Cleanup(); return
            end
            quest:EntitySetAsUseMovementInActions(me, false)
        end

        if not setPaused and S.ItsAllOver then
            quest:EntitySetCutsceneBehaviour(me, CUTSCENE_BEHAVIOUR_PAUSED)
            setPaused = true
        end

        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 3.5) then
            quest:EntitySetAttackThingImmediately(me, hero, false, true)
        elseif hero and not hero:IsNull()
               and quest:IsDistanceBetweenThingsOver(me, hero, 6.5)
               and quest:GetTimer(actionTimer) <= 0
               and not me:IsPerformingScriptTask() then
            if S.KingHealth >= kingHealthLast then
                if king and not king:IsNull() and quest:IsDistanceBetweenThingsOver(me, king, 8.0) then
                    if math.random(0, 1) == 0 then
                        local anim = (math.random(0, 1) == 1) and "ST_WAVE_SPECIAL_01" or "SPECIAL_BOAST"
                        me:PlayAnimation_NonBlocking(anim, false, false, false)
                    end
                    if math.random(0, 7) == 0 then
                        local cid = quest:AddNewConversation(me, false, false)
                        quest:AddPersonToConversation(cid, hero)
                        quest:AddLineToConversation(cid, "TEXT_QST_009_BOSSFIGHT_TAUNTING", me, hero, false)
                    end
                    if math.random(0, 3) == 0 then
                        local snd = (math.random(0, 1) == 1) and "SND_CROWDBOASTBOOS_02" or "SND_CROWDBOASTBOOS_01"
                        quest:PlaySoundOnThing(me, snd)
                    end
                else
                    if math.random(0, 1) == 0 then
                        local anim = (math.random(0, 1) == 1) and "ST_UNPERTURBED_GESTURE" or "COCKY"
                        me:PlayAnimation_NonBlocking(anim, false, false, false)
                    end
                    local snd = (math.random(0, 1) == 1) and "SND_CROWDLARGEBOASTREACT_02" or "SND_CROWDLARGEBOASTREACT_01"
                    quest:PlaySoundOnThing(me, snd)
                end
            else
                kingHealthLast = S.KingHealth
                if math.random(0, 1) == 0 then
                    if math.random(0, 1) == 1 then
                        if math.random(0, 1) == 1 then
                            me:PlayAnimation_NonBlocking("SCRIPT_SHOUT", false, false, false)
                        else
                            me:PlayAnimation_NonBlocking("ST_THREATEN", false, false, false)
                        end
                        if math.random(0, 3) == 0 then
                            local snd = (math.random(0, 1) == 1) and "SND_CROWDBOASTBOOS_02" or "SND_CROWDBOASTBOOS_01"
                            quest:PlaySoundOnThing(me, snd)
                        end
                    else
                        me:PlayAnimation_NonBlocking("SPECIAL_BOAST", false, false, false)
                    end
                end
            end
            quest:SetTimer(actionTimer, 2)
        end

        if S.BanditKingFightEnded then break end
        if not me:IsAlive() then OnPredicateFail(quest, me); Cleanup(); return end
        if not quest:NewScriptFrame() then Cleanup(); return end
    end

    if tonumber(me:GetDataString()) == 1 then
        quest:RemoveThing(me, false, true)
        Cleanup()
        return
    end

    quest:EntitySetTargetable(me, true)
    quest:EntitySetAsDamageable(me, true)
    quest:EntitySetAsUseMovementInActions(me, true)

    -- Post-fight loop
    while me:IsAlive() do
        if S.BanditsNeededForCutscene then
            quest:EntitySetAsUseMovementInActions(me, true)
            me:ReleaseControl()
            while S.BanditsNeededForCutscene do
                if not me:IsAlive() then OnPredicateFail(quest, me); Cleanup(); return end
                if not quest:NewScriptFrame() then Cleanup(); return end
            end
            if not Acquire(quest, me) then
                if not me:IsAlive() then OnPredicateFail(quest, me) end
                Cleanup(); return
            end
            quest:EntitySetAsUseMovementInActions(me, false)
        end

        if not S.TwinBladeKilled and quest:GetTimer(actionTimer) <= 0 then
            if math.random(0, 1) == 0 then
                if math.random(0, 1) == 1 then
                    if math.random(0, 1) == 1 then
                        me:PlayAnimation("SCRIPT_SHOUT", false, false, false)
                    else
                        me:PlayAnimation("ST_THREATEN", false, false, false)
                    end
                    if math.random(0, 3) == 0 then
                        local snd = (math.random(0, 1) == 1) and "SND_CROWDBOASTBOOS_02" or "SND_CROWDBOASTBOOS_01"
                        quest:PlaySoundOnThing(me, snd)
                    end
                else
                    me:PlayAnimation("SPECIAL_BOAST", false, false, false)
                end
            end
            quest:SetTimer(actionTimer, 2)
        end

        if S.AngryBanditNeeded > 0 or HitByHeroNonHeal(me) then
            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                quest:GiveThingBestEnemyTarget(me, hero)
            end
            quest:EntitySetAsUseMovementInActions(me, true)
            quest:EntitySetAbleToBeEngagedInCombat(me, true)
            me:ReleaseControl()
            if S.AngryBanditNeeded > 0 then
                S.AngryBanditNeeded = S.AngryBanditNeeded - 1
            end
            while me:IsAlive() do
                if not quest:NewScriptFrame() then Cleanup(); return end
            end
            OnPredicateFail(quest, me)
            Cleanup()
            return
        end

        if not quest:NewScriptFrame() then Cleanup(); return end
    end

    OnPredicateFail(quest, me)
    Cleanup()
end
