-- AT_BanditContact entity script (ported from NScript::CQ_AmbushTradersScript::CAT_BanditContact)

local GROUP_SELECT_RANDOM_NO_REPEAT = 2
local SCRIPT_AI_PRIORITY_HIGHEST    = 5
local ESSG_WANDER_NEAR              = 4

local function OnPredicateFail(quest, me)
    if me:MsgIsKilledBy("") then
        if AmbushTradersState.BanditContactIntroComplete then
            AmbushTradersState.BanditContactKilledBeforeQuestEnd = true
        else
            AmbushTradersState.ContactDead = true
        end
    end
end

local function Acquire(quest, thing)
    if not thing or thing:IsNull() then return false end
    while not thing:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not thing:IsAlive() or not quest:NewScriptFrame() then return false end
    end
    return true
end

function Main(quest, me)
    local S = AmbushTradersState
    local C = AmbushTradersConstants
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then OnPredicateFail(quest, me); return end

    quest:SetWanderCentrePoint(me, me:GetPos())
    quest:SetWanderMinDistance(me, 0.0)
    quest:SetWanderMaxDistance(me, C.ContactWanderDist)
    quest:SetScriptingStateGroup(me, ESSG_WANDER_NEAR)

    S.ContactSeed = quest:EntityGetAppearanceSeed(me)
    quest:SetThingHasInformation(me, true, false, false)

    while me:IsAlive() do
        if me:MsgIsHitBy("SCRIPT_NAME_HERO") or me:MsgIsHitByAnyAggressiveSpecialAbilityFrom("SCRIPT_NAME_HERO") then
            S.ContactAttackedByHero = true
        end

        if S.ContactAttackedByHero then
            if Acquire(quest, me) then
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                local hero = quest:GetHero()
                if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
                    me:Speak(hero, "TEXT_QST_003_CONTACT_ATTACK", GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false)
                    while me:IsPerformingScriptTask() do
                        if not me:IsAlive() or not quest:NewScriptFrame() then break end
                    end
                end
                me:ReleaseControl()
                quest:SetScriptingStateGroup(me, ESSG_WANDER_NEAR)
                S.ContactAttackedByHero = false
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            end
        elseif S.BanditContactIntroComplete and quest:MsgOnRegionUnloaded() == "BowerstonePosh" then
            quest:RemoveThing(me, false, true)
            return
        elseif me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") and not S.BanditContactIntroComplete then
            local hero    = quest:GetHero()
            local hasHero = Acquire(quest, hero)
            local hasMe   = Acquire(quest, me)

            local actors = { WOMAN = me }
            if hero and not hero:IsNull() then actors.HERO = hero end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            quest:FixMovieSequenceCamera(true)
            quest:PlayCutscene("CS_GIBBETHILL_AMBUSH_PREINTRO", actors, {}, {}, true)
            quest:FixMovieSequenceCamera(false)

            S.BanditContactIntroComplete = true

            local hsp = quest:GetThingWithScriptName("BowerstoneJailHSP")
            hero = quest:GetHero()
            if hero and not hero:IsNull() and hsp and not hsp:IsNull() then
                quest:EntityTeleportToThing(hero, hsp, false)
            end
            quest:RemoveThing(me, false, true)
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if hasHero and hero and not hero:IsNull() then hero:ReleaseControl() end
            return
        end

        if not quest:NewScriptFrame() then return end
    end

    OnPredicateFail(quest, me)
end
