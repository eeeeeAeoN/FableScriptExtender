-- SwordCrowd entity script (ported from NScript::CV_SwordInTheStoneScript::CSwordCrowd)

local GROUP_SELECT_RANDOM_NO_REPEAT = 2
local ENTITY_MOVE_WALK              = 0
local ENTITY_MOVE_RUN               = 1
local SCRIPT_AI_PRIORITY_HIGHEST    = 5

local function Acquire(quest, thing, priority)
    while not thing:AcquireControl(priority) do
        if not thing:IsAlive() or not quest:NewScriptFrame() then return false end
    end
    return true
end

function Main(quest, me)
    local S = SwordInTheStoneState
    if not quest:NewScriptFrame() then return end

    quest:SetThingHasInformation(me, true, false, false)
    local sword = quest:GetThingWithScriptName("SwordOfStrength")
    if sword and not sword:IsNull() then
        quest:EntitySetFacingAngleTowardsThing(me, sword, true)
    end

    local saidHitTimer = quest:RegisterTimer()
    quest:SetTimer(saidHitTimer, 0)
    local hasControl = false

    while me:IsAlive() do
        local hitByHero = (me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or me:MsgIsHitByAnyAggressiveSpecialAbilityFrom("SCRIPT_NAME_HERO"))
            and (quest:GetHealth(me) > 0.0001)

        if hitByHero then
            if quest:GetTimer(saidHitTimer) == 0 and not S.AttackedByHero then
                S.AttackedByHero = true
                local hero = quest:GetHero()
                if hero and not hero:IsNull() then
                    local cid = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(cid, hero)
                    quest:AddLineToConversation(cid, "TEXT_QST_062_ATTACK", me, hero, false)
                    quest:SetTimer(saidHitTimer, 2)
                    while quest:IsConversationActive(cid) do
                        if not me:IsAlive() or not quest:NewScriptFrame() then
                            quest:DeregisterTimer(saidHitTimer)
                            if hasControl then me:ReleaseControl() end
                            return
                        end
                    end
                end
                S.AttackedByHero = false
            end
        elseif S.SwordCutscene then
            if hasControl then me:ReleaseControl(); hasControl = false end
            while S.SwordCutscene do
                if not me:IsAlive() or not quest:NewScriptFrame() then
                    quest:DeregisterTimer(saidHitTimer)
                    return
                end
            end
            if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then
                quest:DeregisterTimer(saidHitTimer)
                return
            end
            hasControl = true
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if S.HeroHasBeenToldSwordLegend then
                if hasControl then me:ReleaseControl(); hasControl = false end
                if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then
                    quest:DeregisterTimer(saidHitTimer)
                    return
                end
                hasControl = true

                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)

                local hero = quest:GetHero()
                if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
                    me:Speak(hero, "TEXT_QST_062_TRYING", GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false)
                    while me:IsPerformingScriptTask() do
                        if not me:IsAlive() or not quest:NewScriptFrame() then
                            quest:PauseAllNonScriptedEntities(false)
                            quest:EndMovieSequence()
                            me:ReleaseControl()
                            quest:DeregisterTimer(saidHitTimer)
                            return
                        end
                    end
                end

                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            else
                local hero = quest:GetHero()
                local hasHero = false
                if hero and not hero:IsNull() then
                    hasHero = hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST)
                end

                if hasControl then me:ReleaseControl(); hasControl = false end
                if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then
                    if hasHero and hero and not hero:IsNull() then hero:ReleaseControl() end
                    quest:DeregisterTimer(saidHitTimer)
                    return
                end
                hasControl = true

                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)

                local actors = { ME = me }
                if hero and not hero:IsNull() then actors.HERO = hero end
                quest:RunCutsceneWithSetup("CS_SWORDINSTONE_INTRO", actors, nil, false, true, false, nil)
                quest:GiveHeroQuestCardDirectly("OBJECT_QUEST_CARD_SWORD_IN_THE_STONE", S.GetQuestName(quest), true)
                S.HeroHasBeenToldSwordLegend = true

                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                if hasHero and hero and not hero:IsNull() then hero:ReleaseControl() end
            end

            if hasControl then me:ReleaseControl(); hasControl = false end
        end

        if S.HeroHasTakenSword and not S.HeroCongratulated then
            S.HeroCongratulated = true
            S.CrowdDisperse     = true
        end

        if S.CrowdDisperse then
            quest:ClearThingHasInformation(me)
            local exitPt = quest:GetThingWithScriptName("M_SIS_ExitPoint")
            if hasControl then me:ReleaseControl(); hasControl = false end
            if Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then
                if exitPt and not exitPt:IsNull() and exitPt:IsAlive() then
                    me:MoveToPosition(exitPt:GetPos(), 1.0, ENTITY_MOVE_RUN)
                    while not quest:IsDistanceBetweenThingsUnder(me, exitPt, 2.0) do
                        if not me:IsAlive() or not quest:NewScriptFrame() then
                            me:ReleaseControl()
                            quest:DeregisterTimer(saidHitTimer)
                            return
                        end
                    end
                    me:FadeOutAndKillEntity(true, 1.0, true)
                end
                me:ReleaseControl()
            end
            quest:DeregisterTimer(saidHitTimer)
            return
        end

        if S.CrowdSwordTimer and quest:GetTimer(S.CrowdSwordTimer) == 0 and not S.CrowdSwordPullActive then
            local swordThing = quest:GetThingWithScriptName("SwordOfStrength")
            if not S.CrowdAttemptingToPullSword and math.random(0, 1) == 1 then
                S.CrowdSwordPullActive       = true
                S.CrowdAttemptingToPullSword = true
                S.CrowdMemberPullingCurrent  = me
                S.DeathWatchActive           = true
                quest:CreateThread("WatchForDeathDuringSwordPull")

                if swordThing and not swordThing:IsNull() then
                    quest:SetThingAsUsable(swordThing, false)
                end

                if hasControl then me:ReleaseControl(); hasControl = false end
                if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then
                    S.DeathWatchActive = false
                    quest:DeregisterTimer(saidHitTimer)
                    return
                end
                hasControl = true

                local pullMarker = quest:GetThingWithScriptName("MK_SIS_HERO")
                local moveTo     = (pullMarker and not pullMarker:IsNull()) and pullMarker:GetPos() or nil
                if moveTo then
                    while S.CrowdAttemptingToPullSword and quest:GetDistanceBetweenThingAndPos(me, moveTo) > 0.1 do
                        if not quest:NewScriptFrame() or not me:IsAlive() then
                            S.DeathWatchActive = false
                            me:ReleaseControl()
                            quest:DeregisterTimer(saidHitTimer)
                            return
                        end
                        me:MoveToPosition(moveTo, 0.0, ENTITY_MOVE_WALK, true, false)
                        while me:IsPerformingScriptTask() do
                            if not quest:NewScriptFrame() or not me:IsAlive() or not S.CrowdAttemptingToPullSword then break end
                        end
                    end
                end

                if S.CrowdAttemptingToPullSword and swordThing and not swordThing:IsNull() then
                    quest:EntitySetFacingAngleTowardsThing(me, swordThing, true)
                    quest:EntitySetAsOpinionSourceByString(me, "OPINION_SOURCE_SWORD_IN_THE_STONE_VILLAGER")
                    quest:SetIsPushableByHero(me, false)
                    me:ClearCommands()

                    me:PlayAnimation("ST_LIFT_SWORD_TRY_INTO", false, false, false, false, true, true, false)
                    me:PlayLoopingAnimation("ST_LIFT_SWORD_TRY_LOOP", math.random(1, 2), false, false, false, true, false, true, false)
                    me:PlayLoopingAnimation("ST_LIFT_SWORD_TRY_REST1", math.random(2, 6), false, false, false, true, false, true, false)
                    me:PlayLoopingAnimation("ST_LIFT_SWORD_TRY_LOOP", math.random(1, 2), false, false, false, true, false, true, false)
                    me:PlayAnimation("ST_LIFT_SWORD_TRY_REST_INTO", false, false, false, false, true, true, false)
                    me:PlayLoopingAnimation("ST_LIFT_SWORD_TRY_REST2", math.random(3, 5), false, false, false, true, false, true, false)
                    me:PlayAnimation("ST_LIFT_SWORD_TRY_REST_INTO_GIVEUP", false, false, true, false, true, true, false)

                    while me:IsPerformingScriptTask() do
                        if not quest:NewScriptFrame() or not me:IsAlive() then
                            S.DeathWatchActive = false
                            me:ReleaseControl()
                            quest:DeregisterTimer(saidHitTimer)
                            return
                        end
                    end

                    local homePos = me:GetHomePos()
                    while homePos and quest:GetDistanceBetweenThingAndPos(me, homePos) > 2.1 do
                        if not quest:NewScriptFrame() or not me:IsAlive() then
                            S.DeathWatchActive = false
                            me:ReleaseControl()
                            quest:DeregisterTimer(saidHitTimer)
                            return
                        end
                        me:MoveToPosition(homePos, 0.1, ENTITY_MOVE_WALK, true, false)
                        while me:IsPerformingScriptTask() do
                            if not quest:NewScriptFrame() or not me:IsAlive() then break end
                        end
                    end
                end

                S.ResetCrowdSwordTimer(quest)
                if hasControl then me:ReleaseControl(); hasControl = false end
                quest:SetIsPushableByHero(me, true)
                quest:EntityUnsetAsOpinionSource(me, true)
                S.DeathWatchActive = false
            end

            S.CrowdAttemptingToPullSword = false
            if swordThing and not swordThing:IsNull() then
                quest:SetThingAsUsable(swordThing, true)
            end
            S.CrowdSwordPullActive      = false
            S.CrowdMemberPullingCurrent = nil
        end

        if not quest:NewScriptFrame() then
            if hasControl then me:ReleaseControl() end
            quest:DeregisterTimer(saidHitTimer)
            return
        end
    end

    if hasControl then me:ReleaseControl() end
    quest:DeregisterTimer(saidHitTimer)
end
