-- SickChild.lua
-- Entity script for SickChild in BowerstoneSlums
-- Port of NScript::CV_SickChildScript::CSickChild

local HERO_ABILITY_HEAL_LIFE_SPELL = 14
local GROUP_SELECT_NONE            = 0
local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local SICK_CHILD_SLEEPING_ANIM     = "CS_SICK_CHILD_SHIVER"

function Init(quest, me)
    quest:SetIsPushableByHero(me, false)
end

function Main(quest, me)
    if not quest:NewScriptFrame(me) then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame(me) or not me:IsAlive() then return end
    end

    quest:SetIsPushableByHero(me, false)

    local garbledSpeakTimer = quest:RegisterTimer()

    local function cleanup()
        quest:DeregisterTimer(garbledSpeakTimer)
        me:ReleaseControl()
    end

    local bed = quest:GetThingWithScriptName("SickChildBed")
    if bed then
        local bedInfo = quest:GetSleepingPositionAndOrientationFromBed(me, bed)
        if bedInfo and bedInfo.pos and bedInfo.orient then
            local rad = math.atan(bedInfo.orient.x, bedInfo.orient.y)
            local normAngle = (rad / (2.0 * math.pi)) % 1.0
            if normAngle < 0.0 or normAngle >= 1.0 then
                normAngle = 0.0
            end
            quest:EntityTeleportToPosition(me, bedInfo.pos, normAngle, false, false)
        end
    end

    me:PlayLoopingAnimation_NonBlocking(SICK_CHILD_SLEEPING_ANIM, -1, false, false)

    if bed then
        quest:SetBedAvailability(bed, false)
        quest:SetThingAsUsable(bed, false)
    end

    quest:EntitySetTargetable(me, false)
    quest:EntitySetAsRespondToHit(me, false)
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)

    local lineNumber = 10
    while not quest:GetStateBool("FinishedQuest") do
        if not quest:NewScriptFrame(me) or not me:IsAlive() then
            cleanup()
            return
        end

        local hero = quest:GetHero()
        local timerExpired = (quest:GetTimer(garbledSpeakTimer) or 0) <= 0
        local shouldJabber = (timerExpired and hero and quest:IsDistanceBetweenThingsUnder(me, hero, 14.0))
            or me:MsgIsTalkedToBy("SCRIPT_NAME_HERO")

        if shouldJabber then
            if quest:IsActiveThreadTerminating() then
                cleanup()
                return
            end

            local convoID = quest:AddNewConversation(me, false, false)
            if hero then
                quest:AddPersonToConversation(convoID, hero)
            end

            local fullText = "TEXT_QST_B10_BOY_JABBERS_" .. tostring(lineNumber)
            if not quest:TextEntryExists(fullText) then
                lineNumber = 10
                fullText = "TEXT_QST_B10_BOY_JABBERS_10"
            end
            lineNumber = lineNumber + 10

            if hero then
                quest:AddLineToConversation(convoID, fullText, me, hero, false)
            end
            quest:SetTimer(garbledSpeakTimer, 20)
        end
    end

    if quest:IsActiveThreadTerminating() or not me:IsAlive() then
        cleanup()
        return
    end

    local bedAfter = quest:GetThingWithScriptName("SickChildBed")
    if bedAfter then
        quest:SetBedAvailability(bedAfter, true)
    end

    local marker = quest:GetThingWithScriptName("MK_SC_BOY")
    if marker then
        quest:EntityTeleportToThing(me, marker, false)
    end

    me:ClearAllActionsIncludingLoopingAnimations()
    quest:EntitySetAsRespondToHit(me, true)
    quest:EntitySetTargetable(me, true)

    while true do
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if quest:IsActiveThreadTerminating() then
                cleanup()
                return
            end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if (quest:GetHealth(me) or 0.0) > 0.0 then
                local hero = quest:GetHero()
                if hero then
                    me:Speak(hero, "TEXT_QST_B10_BOY_CURED_10", GROUP_SELECT_NONE, false, true, false)
                end
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

            if quest:IsActiveThreadTerminating() then
                cleanup()
                return
            end
        end

        local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

        if hitByHero then
            if quest:IsActiveThreadTerminating() then
                cleanup()
                return
            end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if (quest:GetHealth(me) or 0.0) > 0.0 then
                local hero = quest:GetHero()
                if hero then
                    me:Speak(hero, "TEXT_QST_B10_MOTHER_HIT", GROUP_SELECT_NONE, false, true, false)
                end
            end

            if not quest:IsActiveThreadTerminating() then
                local hero = quest:GetHero()
                if hero then
                    quest:EntitySetThingAsAllyOfThing(me, hero)
                    quest:EntitySetThingAsAllyOfThing(hero, me)
                end
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

            if quest:IsActiveThreadTerminating() then
                cleanup()
                return
            end
        end

        if not quest:NewScriptFrame(me) or not me:IsAlive() then
            cleanup()
            return
        end
    end
end
