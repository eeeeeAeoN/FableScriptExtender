-- BH_Hostage1 entity script (ported from NScript::CQ_BountyHuntScript::CBH_Hostage1)

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local OPINION_REACTION_TYPE_FLEE = 34
local ENTITY_MOVE_RUN            = 1

function Init(quest, me)
    quest:EntitySetOpinionReactionEnabled(me, OPINION_REACTION_TYPE_FLEE, false)
    BountyHuntState.ActiveHostage1 = me
    quest:CreateThread("WatchForHostage1Killed")
    quest:EntitySetAsScared(me, true)
    quest:EntitySetAsOpinionSourceByString(me, "OPINION_SOURCE_VILLAGER_HOSTAGE")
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
            scriptName     = "BH_Hostage1",
            teleportTo     = "Fisherman",
            teleportMkr    = "M_BH_Hostage1Pos",
        })
        me:ReleaseControl()
        me:FadeOutAndKillEntity(true, 1.0, true)

        while not quest:IsRegionLoaded("Fisherman") do
            if not quest:NewScriptFrame() then return end
        end
    elseif quest:IsRegionLoaded("Fisherman") then
        quest:FadeScreenOutUntilNextCallToFadeScreenIn(0.5, 0.0)
        quest:EntitySetAsKillable(me, true, true)
        quest:SetIsThingLightningable(me, false)

        local deputy1 = quest:GetThingWithScriptName("BH_GangDeputy1")
        quest:SetThingHasInformation(me, false, true, false)

        local hero       = quest:GetHero()
        local hasMe      = Acquire(quest, me)
        local hasDeputy1 = Acquire(quest, deputy1)
        local hasHero    = Acquire(quest, hero)

        local actors = {}
        if hero    and not hero:IsNull()    then actors.Hero   = hero    end
        if hasMe                            then actors.Victim = me      end
        if deputy1 and not deputy1:IsNull() then actors.Bandit = deputy1 end

        quest:StartMovieSequence()
        quest:PauseAllNonScriptedEntities(true)
        quest:PlayCutscene("BOUNTY_HUNT_FISHERMAN_VICTIM", actors, {}, {}, true)
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()

        if hasHero    and hero    and not hero:IsNull()    then hero:ReleaseControl()    end
        if hasDeputy1 and deputy1 and not deputy1:IsNull() then deputy1:ReleaseControl() end

        while me:IsAlive() do
            if not hasMe then hasMe = Acquire(quest, me) end
            if deputy1 and not deputy1:IsNull() and deputy1:IsAlive() and not S.Deputy1Killed then
                quest:EntitySetFacingAngleTowardsThing(me, deputy1, false)
            end

            if S.Deputy1Killed and S.AllDeputy1GruntsKilled then
                quest:EntitySetAsScared(me, false)
                S.FishComplete = true

                hero    = quest:GetHero()
                if not hasMe then hasMe = Acquire(quest, me) end
                hasHero = Acquire(quest, hero)
                local outroActors = {}
                if hero and not hero:IsNull() then outroActors.Hero   = hero end
                if me   and not me:IsNull()   then outroActors.Victim = me   end

                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                quest:PlayCutscene("CS_BOUNTYHUNT_FISHERMANVICTIM_OUTRO", outroActors, {}, {}, true)
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                if hasHero and hero and not hero:IsNull() then hero:ReleaseControl() end

                quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_BOUNTY_HUNT_OBJECTIVE_03", "GreatwoodLake", "Greatwood")
                S.Hostage1Safe = true

                if not hasMe then hasMe = Acquire(quest, me) end
                local exitMkr = quest:GetThingWithScriptName("M_BH_FishermanExit")
                if exitMkr and not exitMkr:IsNull() and exitMkr:IsAlive() then
                    me:MoveToPosition(exitMkr:GetPos(), 1.0, ENTITY_MOVE_RUN)
                    while not quest:IsDistanceBetweenThingsUnder(me, exitMkr, 2.0) do
                        if not me:IsAlive() or not quest:NewScriptFrame() then
                            if hasMe then me:ReleaseControl() end
                            return
                        end
                    end
                    if hasMe then me:ReleaseControl() end
                    me:FadeOutAndKillEntity(true, 1.0, true)
                    quest:GiveHeroRenownPoints(C.RenownHostage1)
                    return
                elseif hasMe then
                    me:ReleaseControl()
                    hasMe = false
                end
            end

            if not quest:NewScriptFrame() then
                if hasMe then me:ReleaseControl() end
                return
            end
        end
        if hasMe then me:ReleaseControl() end
    end
end
