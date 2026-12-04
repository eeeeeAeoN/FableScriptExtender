-- VictimsBrotherHelper.lua
-- Entity script for VictimsBrotherHelper in Q_RansomVictim
-- Ported from NScript::CQ_RansomVictimScript::CVictimsBrotherHelper

local SCRIPT_AI_PRIORITY_HIGHEST    = 5
local GROUP_SELECT_RANDOM_NO_REPEAT = 2

local function TurnHostile(quest, me, hero)
    quest:EntitySetInFaction(me, "FACTION_BANDITS")
    if hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
    end
    me:ReleaseControl()
    while quest:NewScriptFrame(me) do end
end

function Main(quest, me)
    local S = RansomVictimState
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local turningTimer = quest:RegisterTimer()
    quest:SetTimer(turningTimer, 0)
    quest:EntitySetInFaction(me, "FACTION_HERO")

    while S.HitEvilBrotherAndProtection <= 1 do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if quest:GetTimer(turningTimer) == 0 then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                quest:SetTimer(turningTimer, 1)
            end

            if me:IsTalkedToByHero() then
                local victim = quest:GetThingWithScriptName("Victim")
                if S.RescuedVictim and victim and not victim:IsNull() and victim:IsAlive() then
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
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                else
                    quest:StartMovieSequence("")
                    quest:PauseAllNonScriptedEntities(true)
                    me:Speak(hero, "TEXT_QST_B06_" .. me:GetDataString() .. "_CHAT", GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false)
                    while me:IsPerformingScriptTask() do
                        if not quest:NewScriptFrame(me) then break end
                    end
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                end
            end

            if not S.SomeoneDealingWithBeingHit and S.HitByHero(me) then
                S.SomeoneDealingWithBeingHit = true
                S.HitEvilBrotherAndProtection = S.HitEvilBrotherAndProtection + 1

                if S.HitEvilBrotherAndProtection == 1 and quest:GetHealth(me) > 0.0 then
                    local brother = S.seh_Brother
                    if brother and not brother:IsNull() and brother:IsAlive() then
                        quest:StartMovieSequence("")
                        quest:PauseAllNonScriptedEntities(true)
                        brother:Speak(hero, "TEXT_QST_B06_BROTHER_ON_HIT_HELPERS", GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false)
                        while brother:IsPerformingScriptTask() do
                            if not quest:NewScriptFrame(me) then break end
                        end
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                    end
                    S.SomeoneDealingWithBeingHit = false
                else
                    local brother = quest:GetThingWithScriptName("VictimsBrother")
                    if brother and not brother:IsNull() and brother:IsAlive() then
                        local cid = quest:AddNewConversation(brother, false, false)
                        quest:AddPersonToConversation(cid, hero)
                        quest:AddLineToConversation(cid, "TEXT_QST_B06_BROTHER_ON_RUN_AWAY_10", brother, hero, false)
                    end
                    S.SomeoneDealingWithBeingHit = false
                    quest:DeregisterTimer(turningTimer)
                    TurnHostile(quest, me, hero)
                    return
                end
            end
        end

        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(turningTimer)
            me:ReleaseControl()
            return
        end
    end

    quest:DeregisterTimer(turningTimer)
    TurnHostile(quest, me, quest:GetHero())
end
