-- BH_GangDeputy1 entity script (ported from NScript::CQ_BountyHuntScript::CBH_GangDeputy1)

local GROUP_SELECT_NONE            = 0
local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14
local ENTITY_MOVE_RUN              = 1
local ESSG_WANDER_NEAR             = 4

function Init(quest, me)
    BountyHuntState.ActiveDeputy1 = me
    quest:CreateThread("WatchForDeputy1Killed")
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
            scriptName     = "BH_GangDeputy1",
            teleportTo     = "Fisherman",
            teleportMkr    = "M_BH_Deputy1Pos",
        })
        me:ReleaseControl()
        me:FadeOutAndKillEntity(true, 1.0, true)

        while not quest:IsRegionLoaded("Fisherman") do
            if not quest:NewScriptFrame() then return end
        end
        while true do
            if not quest:NewScriptFrame() then return end
        end
    elseif quest:IsRegionLoaded("Fisherman") then
        local teleportMkr = quest:GetThingWithScriptName("M_BH_Deputy1Pos")
        if teleportMkr and not teleportMkr:IsNull() then
            quest:SetWanderCentrePoint(me, teleportMkr:GetPos())
        end
        quest:SetWanderMinDistance(me, 0.0)
        quest:SetWanderMaxDistance(me, C.Deputy1WanderDist)
        quest:SetScriptingStateGroup(me, ESSG_WANDER_NEAR)
        quest:SetThingHasInformation(me, false, true, false)

        local hostage1 = quest:GetThingWithScriptName("BH_Hostage1")
        if hostage1 and not hostage1:IsNull() then
            quest:EntitySetThingAsAllyOfThing(me, hostage1)
            quest:EntitySetThingAsAllyOfThing(hostage1, me)
        end

        while me:IsAlive() do
            if S.Hostage1Killed or (hostage1 and not hostage1:IsNull() and not hostage1:IsAlive()) then
                if Acquire(quest, me) then
                    local exitMkr = quest:GetThingWithScriptName("M_BH_FishermanExit")
                    if exitMkr and not exitMkr:IsNull() and exitMkr:IsAlive() then
                        me:MoveToPosition(exitMkr:GetPos(), 1.0, ENTITY_MOVE_RUN)
                        while not quest:IsDistanceBetweenThingsUnder(me, exitMkr, 2.0) do
                            if not me:IsAlive() or not quest:NewScriptFrame() then me:ReleaseControl(); return end
                        end
                        S.Deputy1Escaped = true
                        me:ReleaseControl()
                        me:FadeOutAndKillEntity(true, 1.0, true)
                    else
                        me:ReleaseControl()
                    end
                end
                while true do
                    if not quest:NewScriptFrame() then return end
                end
            end

            if not S.Deputy1IntroComplete then
                while true do
                    local hero = quest:GetHero()
                    local seen = hero and not hero:IsNull() and quest:CanThingBe_Seen_ByOtherThing(hero, me)
                    local near = hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, C.Deputy1AttackProx)
                    if near or seen or HitByHeroNonHeal(me) or S.Hostage1Killed then
                        break
                    end
                    if not me:IsAlive() or not quest:NewScriptFrame() then return end
                end

                local hero = quest:GetHero()
                if quest:GetHealth(me) > 0.0001 and hero and not hero:IsNull() then
                    quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                    if Acquire(quest, me) then
                        quest:StartMovieSequence()
                        quest:PauseAllNonScriptedEntities(true)
                        if quest:GetHealth(me) > 0.0 then
                            me:Speak(hero, "TEXT_QST_017_DEPUTY1", GROUP_SELECT_NONE, false, true, false)
                            while me:IsPerformingScriptTask() do
                                if not me:IsAlive() or not quest:NewScriptFrame() then break end
                            end
                        end
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        me:ReleaseControl()
                    end
                end

                S.Deputy1IntroComplete = true
                if not S.SpawnDeputy1Grunts then
                    S.SpawnBanditGangGrunts(quest, "M_BH_GruntSpawnFisher")
                    S.SpawnDeputy1Grunts = true
                end
                quest:CreateThread("WatchForDeputy1GruntsKilled")
            end

            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                quest:GiveThingBestEnemyTarget(me, hero)
            end

            while me:IsAlive() and not S.Hostage1Killed do
                if not quest:NewScriptFrame() then return end
            end
            if not quest:NewScriptFrame() then return end
        end
    end
end
