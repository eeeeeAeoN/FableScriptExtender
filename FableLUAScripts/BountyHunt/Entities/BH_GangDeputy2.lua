-- BH_GangDeputy2 entity script (ported from NScript::CQ_BountyHuntScript::CBH_GangDeputy2)

local GROUP_SELECT_NONE            = 0
local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14
local ENTITY_MOVE_RUN              = 1
local ESSG_WANDER_NEAR             = 4

function Init(quest, me)
    BountyHuntState.ActiveDeputy2 = me
    quest:CreateThread("WatchForDeputy2Killed")
end

local function HitByHeroNonHeal(me)
    return me:MsgIsHitBy("SCRIPT_NAME_HERO")
        or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
            and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
end

local function Acquire(quest, me)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame() then return false end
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
        if not S.FishComplete then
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
                scriptName     = "BH_GangDeputy2",
                teleportTo     = "GreatwoodEntrance",
                teleportMkr    = "M_BH_Deputy2Pos",
            })
            me:ReleaseControl()
            me:FadeOutAndKillEntity(true, 1.0, true)

            while not (quest:IsRegionLoaded("GreatwoodLake") and S.FishComplete) do
                if not quest:NewScriptFrame() then return end
            end
        else
            local teleportMkr = quest:GetThingWithScriptName("M_BH_Deputy2Pos")
            if teleportMkr and not teleportMkr:IsNull() then
                quest:SetWanderCentrePoint(me, teleportMkr:GetPos())
            end
            quest:SetWanderMinDistance(me, 0.0)
            quest:SetWanderMaxDistance(me, C.Deputy2WanderDist)
            quest:SetScriptingStateGroup(me, ESSG_WANDER_NEAR)
            quest:SetThingHasInformation(me, false, true, false)

            if not S.SpawnDeputy2Grunts then
                local sp = quest:GetAllThingsWithScriptName("BH_GangGruntSpawn") or {}
                local gr = quest:GetAllThingsWithScriptName("BH_GangGrunt") or {}
                if (#sp + #gr) < 4 then
                    S.SpawnBanditGangGrunts(quest, "M_BH_GruntSpawnEntrance2")
                    quest:CreateThread("WatchForDeputy2GruntsKilled")
                end
                S.SpawnDeputy2Grunts = true
            end

            while true do
                local hero = quest:GetHero()
                local near = hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 5.0)
                if S.AllDeputy2GruntsKilled or HitByHeroNonHeal(me) or near then
                    break
                end
                if not me:IsAlive() or not quest:NewScriptFrame() then return end
            end

            if not Acquire(quest, me) then return end
            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                me:FollowThing(hero, 1.0, true)
            end

            while true do
                hero = quest:GetHero()
                local near = hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, C.Deputy2AttackProx)
                if quest:GetHealth(me) > 0.0001 and (near or HitByHeroNonHeal(me) or S.Hostage2Killed) then
                    break
                end
                if not me:IsAlive() or not quest:NewScriptFrame() then me:ReleaseControl(); return end
            end

            if not S.Deputy2IntroComplete then
                if hero and not hero:IsNull() then
                    me:StopFollowingThing(hero)
                    quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                end
                me:ReleaseControl()
                if not Acquire(quest, me) then return end

                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
                    me:Speak(hero, "TEXT_QST_017_DEPUTY2", GROUP_SELECT_NONE, false, true, false)
                    while me:IsPerformingScriptTask() do
                        if not me:IsAlive() or not quest:NewScriptFrame() then break end
                    end
                end
                me:ReleaseControl()
                quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_BOUNTY_HUNT_OBJECTIVE_04", "GreatwoodLake", "Greatwood")
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                S.Deputy2IntroComplete = true
            else
                me:ReleaseControl()
            end

            hero = quest:GetHero()
            if hero and not hero:IsNull() then
                quest:GiveThingBestEnemyTarget(me, hero)
            end

            while me:IsAlive() do
                if not quest:NewScriptFrame() then return end
            end
        end
    end
end
