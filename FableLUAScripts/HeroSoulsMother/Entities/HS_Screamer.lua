-- HS_Screamer.lua
-- Entity script for HS_Screamer in Q_HeroSoulsMother
-- Ported from NScript::CQ_HeroSoulsMotherScript::CHS_Screamer

local SCRIPT_AI_PRIORITY_HIGHEST = 5

local SuperScreamer       = false
local SuperScreamerEffect = nil
local deathHandled        = false

function Init(quest, me)
    HeroSoulsMotherState.ScreamersAlive = HeroSoulsMotherState.ScreamersAlive + 1
    SuperScreamer = false
    SuperScreamerEffect = nil
    deathHandled = false
end

function OnPredicateFail(quest, me)
    if deathHandled then return end
    deathHandled = true
    local S = HeroSoulsMotherState
    if S.ScreamersAlive > 0 then
        S.ScreamersAlive = S.ScreamersAlive - 1
    end
    S.BarToFill = S.BarToFill + S.HS_SCREAMER_INC
    if SuperScreamer then
        S.GotSuperScreamer = false
        if S.NewSuperScreamerTimer then
            quest:SetTimer(S.NewSuperScreamerTimer, S.HS_SECONDS_BEFORE_NEW_SUPER_SCREAMER)
        end
        if SuperScreamerEffect and not SuperScreamerEffect:IsNull() and SuperScreamerEffect:IsAlive() then
            quest:RemoveThing(SuperScreamerEffect, false, true)
        end
        quest:EntityEndScreamerSuperAttackThing(me)
    end
end

function Main(quest, me)
    local S = HeroSoulsMotherState
    if not me:IsAlive() then OnPredicateFail(quest, me) return end
    if not quest:NewScriptFrame(me) then OnPredicateFail(quest, me) return end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
    end

    while not quest:GetMasterGameState("CollectedSoulFromMother") do
        if not me:IsAlive() then OnPredicateFail(quest, me) return end
        if not quest:NewScriptFrame(me) then OnPredicateFail(quest, me) return end

        hero = quest:GetHero()
        if not S.GotSuperScreamer
           and S.NewSuperScreamerTimer and quest:GetTimer(S.NewSuperScreamerTimer) == 0
           and hero and not hero:IsNull()
           and quest:IsDistanceBetweenThingsOver(me, hero, 5.0) then
            S.GotSuperScreamer = true
            SuperScreamer = true
            quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_CORE")

            while not quest:GetMasterGameState("CollectedSoulFromMother") do
                hero = quest:GetHero()
                if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0) then
                    break
                end
                if not me:IsAlive() then OnPredicateFail(quest, me) return end
                if not quest:NewScriptFrame(me) then OnPredicateFail(quest, me) return end
            end

            if not quest:GetMasterGameState("CollectedSoulFromMother") then
                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not me:IsAlive() then OnPredicateFail(quest, me) return end
                    if not quest:NewScriptFrame(me) then OnPredicateFail(quest, me) return end
                end

                SuperScreamerEffect = quest:CreateEffectAtPos("UNHOLY_POWER_CAST_SMALL", me:GetPos(), 0.0, false, false)
                quest:SetIsPushableByHero(me, false)
                quest:SetIsThingForcePushable(me, false)

                local hurtTimer = quest:RegisterTimer()
                quest:SetTimer(hurtTimer, S.HS_SECONDS_BEFORE_SUPER_DAMAGE)
                local startedSuperAttack = false

                while not quest:GetMasterGameState("CollectedSoulFromMother") do
                    if quest:GetTimer(hurtTimer) == 0 then
                        quest:ChangeHeroHealthBy(S.HS_SUPER_SCREAMER_DAMAGE_PER_SECOND, true, true)
                        quest:SetTimer(hurtTimer, 1)
                        if S.BarToFill > S.HS_SCREAMER_INC then
                            S.BarToFill = S.BarToFill - 0.05
                        end
                        if not startedSuperAttack then
                            hero = quest:GetHero()
                            if hero and not hero:IsNull() then
                                quest:EntityStartScreamerSuperAttackThing(me, hero)
                            end
                            startedSuperAttack = true
                        end
                    end

                    if not me:IsAlive() or not quest:NewScriptFrame(me) then
                        quest:DeregisterTimer(hurtTimer)
                        me:ReleaseControl()
                        OnPredicateFail(quest, me)
                        return
                    end
                end

                quest:DeregisterTimer(hurtTimer)
                me:ReleaseControl()
            end
        end
    end

    quest:CreateEffectAtPos("SCREAMER_DIE_01", me:GetPos(), 0.0, false, false)
    quest:RemoveThing(me, true, true)
    OnPredicateFail(quest, me)
end
