-- OakValeBanditRaidBandit entity script (ported from NScript::CQ_OakValeBanditRaidScript::COakValeBanditRaidBandit)

local CUTSCENE_BEHAVIOUR_PAUSED     = 1
local CUTSCENE_BEHAVIOUR_NOT_PAUSED = 2
local SCRIPT_AI_PRIORITY_HIGHEST    = 5
local HERO_ABILITY_HEAL_LIFE_SPELL  = 14

local PredicateFailed = false

function Init(quest, me)
    PredicateFailed = false
    quest:EntitySetSightRadius(me, OakValeBanditRaidConstants.BanditSightRadius)
    quest:EntitySetSoundRadius(me, OakValeBanditRaidConstants.BanditSoundRadius)
    quest:SetIsThingTurncoatable(me, false)

    local gate = quest:GetThingWithScriptName("OakValeBanditRaidGate")
    if gate and not gate:IsNull() then
        quest:OpenDoor(gate)
    end
end

function OnPredicateFail(quest, me)
    if PredicateFailed then return end
    PredicateFailed = true
    local S = OakValeBanditRaidState
    if me:MsgIsKilledBy("") then
        S.BanditsKilled = true
        if not S.BanditsAwareOfPlayer then
            local hero    = quest:GetHero()
            local nearest = (hero and not hero:IsNull()) and quest:GetNearestWithScriptName(hero, "OakValeBanditRaidBandit") or nil
            if nearest and not nearest:IsNull()
               and quest:GetDistanceBetweenThingAndPos(nearest, me:GetPos()) <= 8.0 then
                S.BanditInRange   = nearest
                S.IsBanditInRange = true
            end
        end
    end
end

local function CheckAlive(quest, me)
    if me:MsgIsKilledBy("") then
        OnPredicateFail(quest, me)
        return false
    end
    return me:IsAlive()
end

local function IsAttackedByAnyoneNonHeal(me)
    local hitHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
        or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
            and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
    return hitHero, (hitHero or me:MsgIsHitBy(""))
end

local function Acquire(quest, thing, priority)
    if not thing or thing:IsNull() then return false end
    while not thing:AcquireControl(priority) do
        if not thing:IsAlive() or not quest:NewScriptFrame() then return false end
    end
    return true
end

function Main(quest, me)
    local S = OakValeBanditRaidState
    if not quest:NewScriptFrame() then return end
    if not CheckAlive(quest, me) then return end

    quest:EntityAttachToScript(me, "Q_OakValeBanditRaid")

    while S.OpenGates do
        if not CheckAlive(quest, me) or not quest:NewScriptFrame() then return end
    end

    quest:EntitySetCutsceneBehaviour(me, CUTSCENE_BEHAVIOUR_PAUSED)

    while CheckAlive(quest, me) do
        -- State 1: Stealth Patrol
        while not S.BanditsAwareOfPlayer do
            local hero    = quest:GetHero()
            local spotted = S.CanThingSeeAnythingInVector(quest, me, S.HerosFollowers)

            if S.BanditsStopChasing == 0 and quest:GetHealth(me) > 0.0 then
                local hitHero, hitAny = IsAttackedByAnyoneNonHeal(me)
                local seesHero        = (hero and not hero:IsNull() and quest:CanThingBe_Seen_ByOtherThing(hero, me))
                local allyDiedNearby  = (S.IsBanditInRange and S.BanditInRange and not S.BanditInRange:IsNull() and S.BanditInRange:IsEqualTo(me))

                if hitAny or seesHero or spotted ~= nil or allyDiedNearby then
                    S.IsBanditInRange      = false
                    S.StopWhistling        = true
                    S.BanditsAwareOfPlayer = true

                    if quest:IsSoundPlaying(S.SoundPlayed) then
                        quest:StopSound(S.SoundPlayed)
                    end

                    quest:EntitySetAsKillable(me, false, true)
                    local hasHero = Acquire(quest, hero, SCRIPT_AI_PRIORITY_HIGHEST)
                    local hasMe   = Acquire(quest, me,   SCRIPT_AI_PRIORITY_HIGHEST)
                    quest:EntitySetCutsceneBehaviour(me, CUTSCENE_BEHAVIOUR_NOT_PAUSED)

                    local actors = { ME = me }
                    if hero and not hero:IsNull() then actors.HERO = hero end

                    quest:StartMovieSequence()
                    quest:PauseAllNonScriptedEntities(true)

                    if spotted ~= nil and not hitHero and not seesHero then
                        local merc    = S.HerosFollowers[spotted]
                        local hasMerc = (merc and not merc:IsNull()) and Acquire(quest, merc, SCRIPT_AI_PRIORITY_HIGHEST) or false
                        if merc and not merc:IsNull() then actors.MERC = merc end
                        quest:PlayCutscene("CS_BANDITRAID_GATECLOSE_MERC", actors, {}, {}, true)
                        if hasMerc and merc and not merc:IsNull() then merc:ReleaseControl() end
                    else
                        quest:PlayCutscene("CS_BANDITRAID_GATECLOSE", actors, {}, {}, true)
                    end

                    S.GateClosed = true
                    quest:EntitySetCutsceneBehaviour(me, CUTSCENE_BEHAVIOUR_PAUSED)
                    quest:EntitySetAsKillable(me, true, true)
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    if hasMe   then me:ReleaseControl()   end
                    if hasHero and hero and not hero:IsNull() then hero:ReleaseControl() end
                    break
                end
            end

            if not CheckAlive(quest, me) or not quest:NewScriptFrame() then return end
        end

        -- State 2: Chasing Hero
        if S.BanditsAwareOfPlayer then
            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                quest:GiveThingBestEnemyTarget(me, hero)
            end

            while true do
                if not CheckAlive(quest, me) or not quest:NewScriptFrame() then return end

                hero = quest:GetHero()
                local spotted      = S.CanThingSeeAnythingInVector(quest, me, S.HerosFollowers)
                local _, hitAny    = IsAttackedByAnyoneNonHeal(me)
                local seesHero     = (hero and not hero:IsNull() and quest:CanThingBe_Seen_ByOtherThing(hero, me))

                if quest:GetHealth(me) > 0.0 and (hitAny or seesHero or spotted ~= nil) then
                    S.BanditsAwareOfPlayerAgain = true
                end

                if S.BanditsStopChasing > 0 then
                    S.BanditsStopChasing = S.BanditsStopChasing - 1
                    quest:ClearThingBestEnemyTarget(me)
                    break
                end
            end
        end

        if not CheckAlive(quest, me) or not quest:NewScriptFrame() then return end
    end
end
