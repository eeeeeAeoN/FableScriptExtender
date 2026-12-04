-- BH_Hostage2 entity script (ported from NScript::CQ_BountyHuntScript::CBH_Hostage2)

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local OPINION_REACTION_TYPE_FLEE = 34
local ENTITY_MOVE_RUN            = 1
local ESSG_WANDER_NEAR           = 4

function Init(quest, me)
    quest:EntitySetOpinionReactionEnabled(me, OPINION_REACTION_TYPE_FLEE, false)
    quest:EntitySetAsScared(me, true)
    quest:EntitySetAsOpinionSourceByString(me, "OPINION_SOURCE_VILLAGER_HOSTAGE")
    BountyHuntState.ActiveHostage2 = me
    quest:CreateThread("WatchForHostage2Killed")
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
        quest:EntitySetAsKillable(me, false, true)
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
            scriptName     = "BH_Hostage2",
            teleportTo     = "GreatwoodLake",
            teleportMkr    = "M_BH_Hostage2Pos",
        })
        me:ReleaseControl()
        me:FadeOutAndKillEntity(true, 1.0, true)

        while not (quest:IsRegionLoaded("GreatwoodLake") and S.FishComplete) do
            if not quest:NewScriptFrame() then return end
        end
    elseif quest:IsRegionLoaded("GreatwoodLake") then
        quest:EntitySetAsKillable(me, true, true)
        quest:SetIsThingLightningable(me, false)

        local teleportMkr = quest:GetThingWithScriptName("M_BH_Hostage2Pos")
        if teleportMkr and not teleportMkr:IsNull() then
            quest:SetWanderCentrePoint(me, teleportMkr:GetPos())
        end
        quest:SetWanderMinDistance(me, 0.0)
        quest:SetWanderMaxDistance(me, C.Hostage2WanderDist)
        quest:SetScriptingStateGroup(me, ESSG_WANDER_NEAR)
        quest:SetThingHasInformation(me, false, true, false)

        local leader = quest:GetThingWithScriptName("BH_GangLeader")

        while me:IsAlive() do
            if not Acquire(quest, me) then return end
            if leader and not leader:IsNull() and leader:IsAlive() and not S.LeaderKilled then
                quest:EntitySetFacingAngleTowardsThing(me, leader, false)
            end

            if S.AllLeaderChargeGruntsKilled and (S.LeaderKilled or S.LeaderEscaped) then
                quest:EntitySetAsScared(me, false)

                local hero    = quest:GetHero()
                local hasHero = Acquire(quest, hero)
                local actors  = { Victim = me }
                if hero and not hero:IsNull() then actors.Hero = hero end

                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                quest:PlayCutscene("CS_BOUNTYHUNT_GREATLAKEVICTIM_OUTRO", actors, {}, {}, true)
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                if hasHero and hero and not hero:IsNull() then hero:ReleaseControl() end

                S.Hostage2Safe = true
                quest:GiveHeroGold(C.GoldReward)

                hero = quest:GetHero()
                if hero and not hero:IsNull() and not quest:IsObjectInThingsPossession(C.RewardObject, hero) then
                    if quest:IsObjectInThingsPossession(C.RewardObject, me) then
                        quest:RemoveItemFromContainer(me, C.RewardObject)
                    end
                    quest:GiveHeroObject(C.RewardObject, -1, false)
                end

                local exitMkr = quest:GetThingWithScriptName("M_BH_Greatwood3Exit")
                if exitMkr and not exitMkr:IsNull() and exitMkr:IsAlive() then
                    me:MoveToPosition(exitMkr:GetPos(), 1.0, ENTITY_MOVE_RUN)
                    while not quest:IsDistanceBetweenThingsUnder(me, exitMkr, 2.0) do
                        if not me:IsAlive() or not quest:NewScriptFrame() then me:ReleaseControl(); return end
                    end
                    me:ReleaseControl()
                    quest:GiveHeroRenownPoints(C.RenownHostage2)
                    me:FadeOutAndKillEntity(true, 1.0, true)
                else
                    me:ReleaseControl()
                end

                S.LakeComplete = true
                return
            end

            me:ReleaseControl()
            if not quest:NewScriptFrame() then me:ReleaseControl(); return end
        end
        me:ReleaseControl()
    end
end
