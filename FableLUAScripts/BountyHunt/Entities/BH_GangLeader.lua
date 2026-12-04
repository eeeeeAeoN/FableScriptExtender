-- BH_GangLeader entity script (ported from NScript::CQ_BountyHuntScript::CBH_GangLeader)

local GROUP_SELECT_NONE            = 0
local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14
local ENTITY_MOVE_RUN              = 1

local hitCount      = 0
local stage1Done    = false
local stage2Done    = false
local stage3Done    = false
local stage4Done    = false
local healthInitial = 0.0
local healthCurrent = 0.0

function Init(quest, me)
    hitCount      = 0
    stage1Done    = false
    stage2Done    = false
    stage3Done    = false
    stage4Done    = false
    healthInitial = 0.0
    healthCurrent = 0.0

    if not BountyHuntState.ActiveLeader or BountyHuntState.ActiveLeader:IsNull() or not BountyHuntState.ActiveLeader:IsAlive() then
        BountyHuntState.ActiveLeader = me
    end
    quest:CreateThread("WatchForLeaderKilled")
    quest:CreateThread("WatchForDecapitation")
end

function OnPersist(quest, me, context)
    hitCount      = quest:PersistTransferInt(context, "hitCount", hitCount)
    stage1Done    = quest:PersistTransferBool(context, "stage1Done", stage1Done)
    stage2Done    = quest:PersistTransferBool(context, "stage2Done", stage2Done)
    stage3Done    = quest:PersistTransferBool(context, "stage3Done", stage3Done)
    stage4Done    = quest:PersistTransferBool(context, "stage4Done", stage4Done)
    healthInitial = quest:PersistTransferFloat(context, "HealthInitial", healthInitial)
    healthCurrent = quest:PersistTransferFloat(context, "HealthCurrent", healthCurrent)
end

local function HitByHeroNonHeal(me)
    return me:MsgIsHitBy("SCRIPT_NAME_HERO")
        or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
            and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
end

local function Acquire(quest, thing)
    if not thing or thing:IsNull() then return false end
    while not thing:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not thing:IsAlive() or not quest:NewScriptFrame() then return false end
    end
    return true
end

function Main(quest, me)
    local S = BountyHuntState
    local C = BountyHuntConstants

    if not S.BountyHuntIntroComplete then
        quest:RemoveThing(me, false, false)
        return
    end
    if not quest:NewScriptFrame() then return end

    while not S.BanditCutsceneDone do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end

    if quest:IsRegionLoaded("GreatwoodEntrance") then
        if S.FishComplete then
            quest:RemoveThing(me, false, true)
            return
        end
        if not Acquire(quest, me) then return end
        local exitMkr = quest:GetThingWithScriptName("M_BH_FadeOut")
        if exitMkr and not exitMkr:IsNull() then
            me:MoveToPosition(exitMkr:GetPos(), 4.0, ENTITY_MOVE_RUN)
            while not quest:IsDistanceBetweenThingsUnder(me, exitMkr, 5.0) do
                if not me:IsAlive() or not quest:NewScriptFrame() then me:ReleaseControl(); return end
            end
        end

        S.AddTeleportInfo({
            defName        = me:GetDefName(),
            appearanceSeed = quest:EntityGetAppearanceSeed(me),
            health         = quest:GetHealth(me),
            scriptName     = "BH_GangLeader",
            teleportTo     = "GreatwoodLake",
            teleportMkr    = "M_BH_LeaderPos",
        })
        me:ReleaseControl()
        me:FadeOutAndKillEntity(true, 1.0, true)

        while not (quest:IsRegionLoaded("GreatwoodLake") and S.FishComplete) do
            if not quest:NewScriptFrame() then return end
        end
    elseif quest:IsRegionLoaded("GreatwoodLake") then
        if S.ActiveLeader and S.ActiveLeader ~= me and not S.ActiveLeader:IsNull() and S.ActiveLeader:IsAlive() then
            quest:RemoveThing(me, false, true)
            return
        end
        S.ActiveLeader = me
        if not Acquire(quest, me) then return end

        if not S.LeaderCutsceneComplete and not S.LeaderCutsceneStarted then
            S.LeaderCutsceneStarted = true
            quest:FadeScreenOutUntilNextCallToFadeScreenIn(0.5, 0.0)
            local hero     = quest:GetHero()
            local victim   = quest:GetThingWithScriptName("BH_Hostage2")
            local hasHero  = Acquire(quest, hero)
            local hasVic   = Acquire(quest, victim)

            local actors = { Leader = me }
            if hero   and not hero:IsNull()   then actors.Hero   = hero   end
            if victim and not victim:IsNull() then actors.Victim = victim end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            quest:PlayCutscene("CS_BOUNTYHUNT_GREATLAKEVICTIM", actors, {}, {}, true)
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

            if hasHero and hero   and not hero:IsNull()   then hero:ReleaseControl()   end
            if hasVic  and victim and not victim:IsNull() then victim:ReleaseControl() end
            S.LeaderCutsceneComplete = true
        end

        if not S.SpawnLeaderGrunts then
            S.SpawnBanditGangGrunts(quest, "M_BH_GruntSpawnLake")
            quest:CreateThread("WatchForLeaderGruntsKilled")
            S.SpawnLeaderGrunts = true
        end

        quest:SetThingHasInformation(me, false, true, false)
        healthInitial = quest:GetHealth(me)
        healthCurrent = healthInitial

        local hostage2     = quest:GetThingWithScriptName("BH_Hostage2")
        local approachMkr1 = quest:GetThingWithScriptName("M_BH_LeaderApproach1")
        local approachMkr2 = quest:GetThingWithScriptName("M_BH_LeaderApproach2")

        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            quest:EntitySetFacingAngleTowardsThing(me, hero, false)
        end

        local hasControl = true
        while me:IsAlive() do
            hero = quest:GetHero()

            -- 1. Hero attacks Leader
            if HitByHeroNonHeal(me) and not S.LeaderAttackingHero and not S.Hostage2Killed and not S.LeaderAttackingHostage then
                if quest:GetHealth(me) > 0.0001 and not S.LeaderChargeComplete then
                    if hero and not hero:IsNull() then
                        quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                    end
                    if not quest:NewScriptFrame() then if hasControl then me:ReleaseControl() end; return end
                    if not hasControl then hasControl = Acquire(quest, me) end
                    quest:StartMovieSequence()
                    quest:PauseAllNonScriptedEntities(true)
                    if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
                        me:Speak(hero, "TEXT_QST_017_LEADER6", GROUP_SELECT_NONE, false, true, false)
                        while me:IsPerformingScriptTask() do
                            if not me:IsAlive() or not quest:NewScriptFrame() then break end
                        end
                    end
                    if hasControl then me:ReleaseControl(); hasControl = false end
                    if hero and not hero:IsNull() then
                        quest:GiveThingBestEnemyTarget(me, hero)
                    end
                    S.LeaderChargeComplete = true
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                end
                S.SpawnBanditGangGrunts(quest, "M_BH_GruntSpawnLeaderCharge")
                quest:CreateThread("WatchForLeaderChargeGruntsKilled")
                S.LeaderAttackingHero = true
            end

            -- 2. Approach warnings
            if not S.LeaderAttackingHero and not S.LeaderIntro1Complete
               and approachMkr1 and not approachMkr1:IsNull()
               and hero and not hero:IsNull()
               and quest:IsDistanceBetweenThingsUnder(approachMkr1, hero, 3.0) then
                if quest:GetHealth(me) > 0.0001 then
                    if not S.Hostage2Killed then
                        quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                        if not quest:NewScriptFrame() then if hasControl then me:ReleaseControl() end; return end
                        if not hasControl then hasControl = Acquire(quest, me) end
                        quest:StartMovieSequence()
                        quest:PauseAllNonScriptedEntities(true)
                        if quest:GetHealth(me) > 0.0 then
                            me:Speak(hero, "TEXT_QST_017_LEADER_DEMAND_2", GROUP_SELECT_NONE, false, true, false)
                            while me:IsPerformingScriptTask() do
                                if not me:IsAlive() or not quest:NewScriptFrame() then break end
                            end
                        end
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                    end
                    S.LeaderIntro1Complete = true
                end
            elseif not S.LeaderAttackingHero and not S.LeaderIntro2Complete
                   and approachMkr2 and not approachMkr2:IsNull()
                   and hero and not hero:IsNull()
                   and quest:IsDistanceBetweenThingsUnder(approachMkr2, hero, 3.0) then
                if quest:GetHealth(me) > 0.0001 then
                    if not S.Hostage2Killed then
                        quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                        if not quest:NewScriptFrame() then if hasControl then me:ReleaseControl() end; return end
                        if not hasControl then hasControl = Acquire(quest, me) end
                        quest:StartMovieSequence()
                        quest:PauseAllNonScriptedEntities(true)
                        if quest:GetHealth(me) > 0.0 then
                            me:Speak(hero, "TEXT_QST_017_LEADER_WARNING_3", GROUP_SELECT_NONE, false, true, false)
                            while me:IsPerformingScriptTask() do
                                if not me:IsAlive() or not quest:NewScriptFrame() then break end
                            end
                        end
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                    end
                    S.LeaderIntro2Complete = true
                end
            end

            -- 3. Leader attacks Hostage2 after second warning
            if S.LeaderIntro2Complete and not S.Hostage2Killed and not S.LeaderAttackingHostage and not S.LeaderAttackingHero then
                if hostage2 and not hostage2:IsNull() then
                    quest:EntitySetFacingAngleTowardsThing(me, hostage2, false)
                    quest:ModifyThingHealth(hostage2, 1.0 - quest:GetHealth(hostage2), false)
                    if hero and not hero:IsNull() and not quest:IsObjectInThingsPossession(C.RewardObject, hero) then
                        quest:AddItemToContainer(hostage2, C.RewardObject)
                    end
                    quest:EntityGiveGold(hostage2, C.GoldReward)
                    quest:GiveThingBestEnemyTarget(me, hostage2)
                end
                if hero and not hero:IsNull() then
                    local cid = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(cid, hero)
                    quest:AddLineToConversation(cid, "TEXT_QST_017_LEADER7", me, hero, false)
                end
                S.SpawnBanditGangGrunts(quest, "M_BH_GruntSpawnLeaderCharge")
                quest:CreateThread("WatchForLeaderChargeGruntsKilled")
                quest:SetScriptingStateGroup(me, 0)
                S.LeaderAttackingHostage = true
                if hasControl then me:ReleaseControl(); hasControl = false end
            end

            -- 4. Hostage2 killed -> Leader escapes
            if S.Hostage2Killed or (hostage2 and not hostage2:IsNull() and not hostage2:IsAlive()) then
                if not hasControl then hasControl = Acquire(quest, me) end
                local exitMkr = quest:GetThingWithScriptName("M_BH_Greatwood3Exit")
                if hasControl and exitMkr and not exitMkr:IsNull() and exitMkr:IsAlive() then
                    me:MoveToPosition(exitMkr:GetPos(), 1.0, ENTITY_MOVE_RUN)
                    while not quest:IsDistanceBetweenThingsUnder(me, exitMkr, 2.0) do
                        if not me:IsAlive() or not quest:NewScriptFrame() then me:ReleaseControl(); return end
                    end
                    S.LeaderEscaped = true
                    me:ReleaseControl()
                    me:FadeOutAndKillEntity(true, 2.0, true)
                elseif hasControl then
                    me:ReleaseControl()
                end
                while true do
                    if not quest:NewScriptFrame() then return end
                end
            end

            if not quest:NewScriptFrame() then
                if hasControl then me:ReleaseControl() end
                return
            end
        end

        if hasControl then me:ReleaseControl() end
    end
end
