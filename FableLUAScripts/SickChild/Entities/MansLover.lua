-- MansLover.lua
-- Entity script for MansLover in BowerstoneNorth
-- Port of NScript::CV_SickChildScript::CMansLover

local GROUP_SELECT_NONE            = 0
local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local ENTITY_MOVE_RUN              = 1

local OBJECT_TO_GIVE_TO_MANS_LOVER = "OBJECT_SICK_CHILD_MANS_LETTER"
local OBJECT_FROM_MANS_LOVER       = "OBJECT_SICK_CHILD_WOMANS_LETTER"
local OBJECT_WOMANS_HERO_LETTER    = "OBJECT_SICK_CHILD_WOMANS_HERO_LETTER"

local TELLING_THE_TRUTH_MORALITY   = 0.01
local LYING_TO_WOMAN_MORALITY      = -0.01

local function speakLine(quest, me, textKey)
    if quest:IsActiveThreadTerminating() then
        return false
    end
    if (quest:GetHealth(me) or 0.0) > 0.0 then
        local hero = quest:GetHero()
        if hero then
            me:Speak(hero, textKey, GROUP_SELECT_NONE, false, true, false)
        end
    end
    return not quest:IsActiveThreadTerminating()
end

function Init(quest, me)
    quest:SetThingPersistent(me, true)
    quest:SetStateBool("MansLover_LeavingRegion", false)
end

function OnPersist(quest, me, context)
    local leavingRegion = quest:GetStateBool("MansLover_LeavingRegion") or false
    leavingRegion = quest:PersistTransferBool(context, "LeavingRegion", leavingRegion)
    quest:SetStateBool("MansLover_LeavingRegion", leavingRegion)
end

function OnPredicateFail(quest, me)
    if me:MsgIsKilledBy("") then
        quest:SetStateInt("MansLoverState", 3)
    end
end

function Main(quest, me)
    if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then return end
    end

    if quest:IsActiveThreadTerminating() then
        me:ReleaseControl()
        return
    end

    if (quest:GetStateInt("MansLoverState") or 0) == 0 then
        quest:SetThingHasInformation(me, true, true, false)
    end

    local triggerFromItem = false

    while true do
        if me:MsgIsPresentedWithItem() and g_PresentedItemName == OBJECT_TO_GIVE_TO_MANS_LOVER then
            if quest:IsActiveThreadTerminating() then
                me:ReleaseControl()
                return
            end
            triggerFromItem = true
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") or triggerFromItem then
            if quest:IsActiveThreadTerminating() then
                me:ReleaseControl()
                return
            end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            quest:FixMovieSequenceCamera(true)

            local hero = quest:GetHero()
            if hero then
                quest:EntitySetFacingAngleTowardsThing(me, hero)
                quest:Pause(1.0)
                hero = quest:GetHero()
                if hero then
                    quest:EntitySetFacingAngleTowardsThing(me, hero)
                end
            end

            if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then
                quest:FixMovieSequenceCamera(false)
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                me:ReleaseControl()
                return
            end

            if triggerFromItem then
                quest:CameraUseCameraPoint("CAM_REL_WOMANHERO", me, -1.0, 0, -1)
            else
                quest:CameraUseCameraPoint("CAM_REL_WOMAN", me, -1.0, 0, -1)
            end

            hero = quest:GetHero()
            local heroHasLetter = hero and quest:IsObjectInThingsPossession(OBJECT_TO_GIVE_TO_MANS_LOVER, hero)

            if heroHasLetter then
                local proceedToLetter = triggerFromItem
                if not proceedToLetter then
                    speakLine(quest, me, "TEXT_QST_B10_MANS_LOVER_INTRO")
                    if quest:IsActiveThreadTerminating() then
                        quest:FixMovieSequenceCamera(false)
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        me:ReleaseControl()
                        return
                    end

                    local ansGive = quest:GiveHeroYesNoQuestion(
                        "TEXT_QST_B10_MANS_LOVER_GIVE_LETTER_QUESTION",
                        "TEXT_OBJECT_HERO_ANSWER_YES",
                        "TEXT_OBJECT_HERO_ANSWER_NO",
                        "",
                        true
                    )

                    if ansGive < 0 or quest:IsActiveThreadTerminating() or not quest:IsAlive(me) then
                        quest:FixMovieSequenceCamera(false)
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        me:ReleaseControl()
                        return
                    end

                    proceedToLetter = (ansGive == 1)
                end

                if quest:IsActiveThreadTerminating() then
                    quest:FixMovieSequenceCamera(false)
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    me:ReleaseControl()
                    return
                end

                if proceedToLetter then
                    if triggerFromItem then
                        triggerFromItem = false
                    else
                        quest:CameraUseCameraPoint("CAM_REL_WOMANHERO", me, -1.0, 0, -1)
                    end

                    quest:TakeObjectFromHero(OBJECT_TO_GIVE_TO_MANS_LOVER)
                    speakLine(quest, me, "TEXT_QST_B10_MANS_LOVER_FROM_YOU_10")

                    if quest:IsActiveThreadTerminating() then
                        quest:FixMovieSequenceCamera(false)
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        me:ReleaseControl()
                        return
                    end

                    local ansFrom = quest:GiveHeroYesNoQuestion(
                        "TEXT_QST_B10_MANS_LOVER_LETTER_FROM_QUESTION",
                        "TEXT_OBJECT_HERO_ANSWER_YES",
                        "TEXT_OBJECT_HERO_ANSWER_NO",
                        "",
                        true
                    )

                    if ansFrom < 0 or quest:IsActiveThreadTerminating() or not quest:IsAlive(me) then
                        quest:FixMovieSequenceCamera(false)
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        me:ReleaseControl()
                        return
                    end

                    quest:CameraUseCameraPoint("CAM_REL_WOMAN", me, -1.0, 0, -1)

                    if ansFrom ~= 0 then
                        speakLine(quest, me, "TEXT_QST_B10_MANS_LOVER_FROM_YOU_20")
                        speakLine(quest, me, "TEXT_QST_B10_MANS_LOVER_FROM_YOU_30")
                        quest:GiveHeroObject(OBJECT_WOMANS_HERO_LETTER, -1, false)
                        speakLine(quest, me, "TEXT_QST_B10_MANS_LOVER_LIKES_YOU_10")
                        quest:GiveHeroMorality(LYING_TO_WOMAN_MORALITY)
                        quest:SetStateInt("MansLoverState", 1)
                    else
                        speakLine(quest, me, "TEXT_QST_B10_MANS_LOVER_MAN_LIKES_ME_10")
                        speakLine(quest, me, "TEXT_QST_B10_MANS_LOVER_MAN_LIKES_ME_20")
                        quest:GiveHeroObject(OBJECT_FROM_MANS_LOVER, -1, false)
                        quest:GiveHeroMorality(TELLING_THE_TRUTH_MORALITY)
                        quest:SetStateInt("MansLoverState", 2)
                    end

                    quest:ClearThingHasInformation(me)
                    quest:SetStateBool("MansLover_LeavingRegion", true)
                else
                    quest:CameraUseCameraPoint("CAM_REL_WOMANHERO", me, -1.0, 0, -1)
                    speakLine(quest, me, "TEXT_QST_B10_MANS_LOVER_MAN_NOT_SEEN_10")
                end
            else
                me:ClearCommands_NonBlocking()

                if quest:GetStateBool("MansLover_LeavingRegion") and math.random(0, 1) == 0 then
                    speakLine(quest, me, "TEXT_QST_B10_MANS_LOVER_LEAVING_REGION_10")
                else
                    local state = quest:GetStateInt("MansLoverState") or 0
                    if state == 0 then
                        speakLine(quest, me, "TEXT_QST_B10_MANS_LOVER_INTRO_PRELETTER")
                    elseif state == 2 then
                        speakLine(quest, me, "TEXT_QST_B10_MANS_LOVER_IN_LOVE_WITH_MAN")
                    else
                        speakLine(quest, me, "TEXT_QST_B10_MANS_LOVER_IN_LOVE_WITH_YOU_10")
                    end
                end
            end

            quest:FixMovieSequenceCamera(false)
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

            if quest:IsActiveThreadTerminating() then
                me:ReleaseControl()
                return
            end
        end

        if quest:GetStateBool("MansLover_LeavingRegion") and not me:IsPerformingScriptTask() then
            if quest:IsActiveThreadTerminating() then
                me:ReleaseControl()
                return
            end

            local exitStageLeft = quest:GetThingWithScriptName("MansLoverLeavesHere")
            if exitStageLeft then
                if quest:IsDistanceBetweenThingsOver(me, exitStageLeft, 2.0) then
                    me:MoveToThing_NonBlocking(exitStageLeft, 1.0, ENTITY_MOVE_RUN)
                else
                    me:FadeOutAndKillEntity(true, 1.5, true)
                    return
                end
            end
        end

        if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then
            me:ReleaseControl()
            return
        end
    end
end
