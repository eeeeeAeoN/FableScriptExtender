-- VictimsBrother.lua
-- Entity script for VictimsBrother in Q_RansomVictim
-- Ported from NScript::CQ_RansomVictimScript::CVictimsBrother

local SCRIPT_AI_PRIORITY_HIGHEST    = 5
local GROUP_SELECT_RANDOM_NO_REPEAT = 2
local ENTITY_MOVE_RUN               = 1
local RV_HERO_EVIL_MORALITY         = -0.03

function Init(quest, me)
    me:SetIsPushableByHero(false)
end

function OnTerminated(quest, me)
    if me:MsgIsKilledBy("") then
        RansomVictimState.HitEvilBrotherAndProtection = 2
    end
end

local function DealWithHeroHittingMe(quest, me, hero)
    local S = RansomVictimState
    S.HitEvilBrotherAndProtection = S.HitEvilBrotherAndProtection + 1
    if S.HitEvilBrotherAndProtection > 1 then
        local cid = quest:AddNewConversation(me, false, false)
        quest:AddPersonToConversation(cid, hero)
        quest:AddLineToConversation(cid, "TEXT_QST_B06_BROTHER_ON_RUN_AWAY_10", me, hero, false)
        return true
    end

    if quest:GetHealth(me) > 0.0 then
        quest:StartMovieSequence("")
        quest:PauseAllNonScriptedEntities(true)
        me:Speak(hero, "TEXT_QST_B06_BROTHER_ON_HIT", GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                return false
            end
        end
        quest:EntitySetThingAsAllyOfThing(me, hero)
        quest:EntitySetThingAsAllyOfThing(hero, me)
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
    end
    return true
end

local function RunAwayAndFade(quest, me)
    local runMarker = quest:GetThingWithScriptName("BrotherRunOffMarker")
    if runMarker and not runMarker:IsNull() and runMarker:IsAlive() then
        me:MoveToThing(runMarker, 2.0, ENTITY_MOVE_RUN, false, true)
        while not quest:IsDistanceBetweenThingsUnder(me, runMarker, 5.0) do
            if not me:IsPerformingScriptTask() then
                me:MoveToThing(runMarker, 2.0, ENTITY_MOVE_RUN, false, true)
            end
            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end
    end
    me:FadeOutAndKillEntity(true, 1.5, true)
    me:ReleaseControl()
end

function Main(quest, me)
    local S = RansomVictimState
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
    S.seh_Brother = me

    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:SetThingHasInformation(me, false, false, false)

    local turningTimer = quest:RegisterTimer()
    quest:SetTimer(turningTimer, 0)

    local hero

    -- Phase 1: Pre-Rescue
    while not S.RescuedVictim do
        hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if quest:GetTimer(turningTimer) == 0 and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0) then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                quest:SetTimer(turningTimer, 1)
            end

            if me:IsTalkedToByHero() then
                quest:StartMovieSequence("")
                quest:PauseAllNonScriptedEntities(true)
                me:Speak(hero, "TEXT_QST_B06_BROTHER_REMIND", GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false)
                while me:IsPerformingScriptTask() do
                    if not quest:NewScriptFrame(me) then break end
                end
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            end

            if S.HitByHero(me) then
                DealWithHeroHittingMe(quest, me, hero)
            end

            if S.HitEvilBrotherAndProtection > 1 then
                quest:DeregisterTimer(turningTimer)
                RunAwayAndFade(quest, me)
                return
            end
        end

        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(turningTimer)
            me:ReleaseControl()
            return
        end
    end

    -- Phase 2: Post-Rescue
    quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_OPTIONAL")

    while true do
        hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if quest:GetTimer(turningTimer) == 0 and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0) then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                quest:SetTimer(turningTimer, 1)
            end

            if me:IsTalkedToByHero() then
                local victim = quest:GetThingWithScriptName("Victim")
                if victim and not victim:IsNull() and victim:IsAlive() then
                    S.ThanksCutsceneStarting = true
                    if not quest:NewScriptFrame(me) then
                        quest:DeregisterTimer(turningTimer)
                        me:ReleaseControl()
                        return
                    end

                    quest:StartMovieSequence("")
                    quest:PauseAllNonScriptedEntities(true)
                    S.PlayCutscene(quest, "CS_RANSOM_OUTRO_EVIL", "NULL")
                    quest:SetMasterGameState("RansomVictimHaveVictimKilled", true)
                    S.MissionSucceeded = true
                    quest:SetCategoryActivity("ChiefsSonDied", true)
                    quest:GiveHeroMorality(RV_HERO_EVIL_MORALITY)
                    quest:RemoveThing(me, false, true)
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    quest:DeregisterTimer(turningTimer)
                    return
                else
                    quest:StartMovieSequence("")
                    quest:PauseAllNonScriptedEntities(true)
                    me:Speak(hero, "TEXT_QST_B06_BROTHER_REMIND", GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false)
                    while me:IsPerformingScriptTask() do
                        if not quest:NewScriptFrame(me) then break end
                    end
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                end
            end

            if S.HitByHero(me) then
                DealWithHeroHittingMe(quest, me, hero)
            end

            if S.HitEvilBrotherAndProtection > 1 then
                quest:DeregisterTimer(turningTimer)
                RunAwayAndFade(quest, me)
                return
            end
        end

        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(turningTimer)
            me:ReleaseControl()
            return
        end
    end
end
