-- SickChildsSister.lua
-- Entity script for SickChildsSister in BowerstoneSlums
-- Port of NScript::CV_SickChildScript::CSickChildsSister

local HERO_ABILITY_HEAL_LIFE_SPELL  = 14
local GROUP_SELECT_NONE             = 0
local GROUP_SELECT_RANDOM_NO_REPEAT = 2
local SCRIPT_AI_PRIORITY_HIGHEST    = 5
local ENTITY_MOVE_WALK              = 0
local ENTITY_MOVE_RUN               = 1

local ATTENTION_ANIMS = {
    "ST_TELLING_YOU_TO_COME",
    "STANDARD_WAVE_INFO",
    "STANDARD_WAVE",
}

local function isHitByHero(me)
    return me:MsgIsHitBy("SCRIPT_NAME_HERO")
        or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
            and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
end

local function speakMovie(quest, me, textKey, selectMethod)
    if quest:IsActiveThreadTerminating() then
        return false
    end

    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)

    if (quest:GetHealth(me) or 0.0) > 0.0 then
        local hero = quest:GetHero()
        if hero then
            me:Speak(hero, textKey, selectMethod, false, true, false)
        end
    end

    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    return not quest:IsActiveThreadTerminating()
end

function Init(quest, me)
    quest:SetStateBool("Sister_LeadHeroToSickChild", false)
    quest:SetThingHasInformation(me, false, true, false)
end

function OnPersist(quest, me, context)
    local leadHero = quest:GetStateBool("Sister_LeadHeroToSickChild") or false
    leadHero = quest:PersistTransferBool(context, "LeadHeroToSickChild", leadHero)
    quest:SetStateBool("Sister_LeadHeroToSickChild", leadHero)
end

function Main(quest, me)
    if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then return end
    end

    if not quest:GetStateBool("Sister_LeadHeroToSickChild") and not quest:GetStateBool("MotherIntroDone") then
        if quest:IsActiveThreadTerminating() then
            me:ReleaseControl()
            return
        end

        local heroInit = quest:GetHero()
        if heroInit then
            me:FollowThing_NonBlocking(heroInit, 1.0, true)
        end

        local getAttentionTimer = quest:RegisterTimer()

        while not me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") and not quest:GetStateBool("MotherIntroDone") do
            if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then
                quest:DeregisterTimer(getAttentionTimer)
                me:ReleaseControl()
                return
            end

            if (quest:GetTimer(getAttentionTimer) or 0) <= 0 then
                if quest:IsActiveThreadTerminating() then
                    quest:DeregisterTimer(getAttentionTimer)
                    me:ReleaseControl()
                    return
                end

                local hero = quest:GetHero()
                if hero then
                    me:StopFollowingThing_NonBlocking(hero)
                    local convoID = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(convoID, hero)
                    quest:AddLineToConversation(convoID, "TEXT_QST_B10_SISTER_CALLS_OVER_10", me, hero, false)
                end

                local anim = ATTENTION_ANIMS[math.random(1, #ATTENTION_ANIMS)]
                me:PlayAnimation_NonBlocking(anim, false, false, false)
                while me:IsPerformingScriptTask() do
                    if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then
                        quest:DeregisterTimer(getAttentionTimer)
                        me:ReleaseControl()
                        return
                    end
                end

                if quest:IsActiveThreadTerminating() then
                    quest:DeregisterTimer(getAttentionTimer)
                    me:ReleaseControl()
                    return
                end

                quest:SetTimer(getAttentionTimer, 10)
                local curHero = quest:GetHero()
                if curHero then
                    me:FollowThing_NonBlocking(curHero, 1.0, true)
                end
            end

            if isHitByHero(me) then
                if quest:IsActiveThreadTerminating() then
                    quest:DeregisterTimer(getAttentionTimer)
                    me:ReleaseControl()
                    return
                end

                local hero = quest:GetHero()
                if hero then
                    me:StopFollowingThing_NonBlocking(hero)
                end

                if not speakMovie(quest, me, "TEXT_QST_B10_SISTER_ON_HIT", GROUP_SELECT_RANDOM_NO_REPEAT) then
                    quest:DeregisterTimer(getAttentionTimer)
                    me:ReleaseControl()
                    return
                end

                local curHero = quest:GetHero()
                if curHero then
                    me:FollowThing_NonBlocking(curHero, 1.0, true)
                end
            end
        end

        if quest:IsActiveThreadTerminating() then
            quest:DeregisterTimer(getAttentionTimer)
            me:ReleaseControl()
            return
        end

        local heroAfter = quest:GetHero()
        if heroAfter then
            me:StopFollowingThing_NonBlocking(heroAfter)
        end

        if not quest:GetStateBool("MotherIntroDone") then
            if quest:IsActiveThreadTerminating() then
                quest:DeregisterTimer(getAttentionTimer)
                me:ReleaseControl()
                return
            end

            quest:FixMovieSequenceCamera(true)
            quest:CameraUseCameraPoint("CAM_SC_GIRL", me, -1.0, 0, -1)

            if not speakMovie(quest, me, "TEXT_QST_B10_SISTER_THIS_WAY", GROUP_SELECT_NONE) then
                quest:FixMovieSequenceCamera(false)
                quest:DeregisterTimer(getAttentionTimer)
                me:ReleaseControl()
                return
            end
            quest:FixMovieSequenceCamera(false)

            local mother = quest:GetThingWithScriptName("SickChildsMother")
            quest:SetThingHasInformation(me, false, false, false)

            local latch = false
            local moveState = 0
            local callToHeroTimer = quest:RegisterTimer()

            me:ClearCommands_NonBlocking()
            if mother then
                local motherPos = mother:GetPos()
                if motherPos then
                    me:MoveToPosition_NonBlocking(motherPos, 1.0, ENTITY_MOVE_RUN)
                end
            end

            while mother and not quest:IsDistanceBetweenThingsUnder(me, mother, 2.0) do
                if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then
                    quest:DeregisterTimer(callToHeroTimer)
                    quest:DeregisterTimer(getAttentionTimer)
                    me:ReleaseControl()
                    return
                end

                local hero = quest:GetHero()
                if not hero then
                    break
                end

                local distMeToMother = quest:GetDistanceBetweenThings(me, mother) or 0.0
                local distHeroToMother = quest:GetDistanceBetweenThings(hero, mother) or 0.0
                local sisterCloser = distHeroToMother > distMeToMother

                if quest:IsDistanceBetweenThingsUnder(me, hero, 15.0) or not sisterCloser then
                    if quest:IsDistanceBetweenThingsUnder(me, hero, 11.0) or not sisterCloser then
                        if moveState ~= 0 then
                            me:ClearCommands_NonBlocking()
                            local motherPos = mother:GetPos()
                            if motherPos then
                                me:MoveToPosition_NonBlocking(motherPos, 1.0, ENTITY_MOVE_RUN)
                            end
                            moveState = 0
                        end
                    else
                        if moveState ~= 1 then
                            me:ClearCommands_NonBlocking()
                            local motherPos = mother:GetPos()
                            if motherPos then
                                me:MoveToPosition_NonBlocking(motherPos, 1.0, ENTITY_MOVE_WALK)
                            end
                            moveState = 1
                        end
                    end

                    latch = false

                    if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                        me:ClearCommands_NonBlocking()
                        if not speakMovie(quest, me, "TEXT_QST_B10_SISTER_THIS_WAY", GROUP_SELECT_NONE) then
                            quest:DeregisterTimer(callToHeroTimer)
                            quest:DeregisterTimer(getAttentionTimer)
                            me:ReleaseControl()
                            return
                        end
                        moveState = 2
                    end

                    if isHitByHero(me) then
                        me:ClearCommands_NonBlocking()
                        if not speakMovie(quest, me, "TEXT_QST_B10_SISTER_ON_HIT", GROUP_SELECT_RANDOM_NO_REPEAT) then
                            quest:DeregisterTimer(callToHeroTimer)
                            quest:DeregisterTimer(getAttentionTimer)
                            me:ReleaseControl()
                            return
                        end
                        moveState = 2
                    end
                else
                    me:ClearCommands_NonBlocking()
                    me:ClearAllActions_NonBlocking()

                    if not latch then
                        if quest:IsActiveThreadTerminating() then
                            quest:DeregisterTimer(callToHeroTimer)
                            quest:DeregisterTimer(getAttentionTimer)
                            me:ReleaseControl()
                            return
                        end

                        quest:EntitySetFacingAngleTowardsThing(me, hero)
                        local convoID = quest:AddNewConversation(me, false, false)
                        quest:AddPersonToConversation(convoID, hero)
                        quest:AddLineToConversation(convoID, "TEXT_QST_B10_SISTER_THIS_WAY", me, hero, false)

                        while me:IsPerformingScriptTask() do
                            if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then
                                quest:DeregisterTimer(callToHeroTimer)
                                quest:DeregisterTimer(getAttentionTimer)
                                me:ReleaseControl()
                                return
                            end
                        end

                        quest:Pause(0.8)
                        me:PlayAnimation_NonBlocking("STANDARD_WAVE", false, false, false)
                        while me:IsPerformingScriptTask() do
                            if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then
                                quest:DeregisterTimer(callToHeroTimer)
                                quest:DeregisterTimer(getAttentionTimer)
                                me:ReleaseControl()
                                return
                            end
                        end

                        if quest:IsActiveThreadTerminating() then
                            quest:DeregisterTimer(callToHeroTimer)
                            quest:DeregisterTimer(getAttentionTimer)
                            me:ReleaseControl()
                            return
                        end

                        latch = true
                        moveState = 2
                        quest:SetTimer(callToHeroTimer, 5)
                    end

                    if (quest:GetTimer(callToHeroTimer) or 0) <= 0 then
                        latch = false
                    end
                end
            end

            quest:DeregisterTimer(callToHeroTimer)
            if quest:IsActiveThreadTerminating() then
                quest:DeregisterTimer(getAttentionTimer)
                me:ReleaseControl()
                return
            end
            quest:SetStateBool("Sister_LeadHeroToSickChild", true)
        end

        quest:DeregisterTimer(getAttentionTimer)
    end

    quest:ClearThingHasInformation(me)

    if quest:IsActiveThreadTerminating() then
        me:ReleaseControl()
        return
    end

    local lineNumber = 10
    while true do
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if quest:IsActiveThreadTerminating() then
                me:ReleaseControl()
                return
            end

            if quest:GetStateBool("FinishedQuest") then
                if not speakMovie(quest, me, "TEXT_QST_B10_SISTER_THANKS", GROUP_SELECT_NONE) then
                    me:ReleaseControl()
                    return
                end
            elseif quest:GetStateBool("MotherIntroDone") then
                local fullText = "TEXT_QST_B10_SISTER_REMINDER_POSTINTRO_" .. tostring(lineNumber)
                if not quest:TextEntryExists(fullText) then
                    lineNumber = 10
                    fullText = "TEXT_QST_B10_SISTER_REMINDER_POSTINTRO_10"
                end
                lineNumber = lineNumber + 10

                if not speakMovie(quest, me, fullText, GROUP_SELECT_NONE) then
                    me:ReleaseControl()
                    return
                end
            else
                if not speakMovie(quest, me, "TEXT_QST_B10_SISTER_REMINDER", GROUP_SELECT_NONE) then
                    me:ReleaseControl()
                    return
                end
            end
        end

        if isHitByHero(me) then
            if not speakMovie(quest, me, "TEXT_QST_B10_SISTER_ON_HIT", GROUP_SELECT_NONE) then
                me:ReleaseControl()
                return
            end
        end

        if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then
            me:ReleaseControl()
            return
        end
    end
end
