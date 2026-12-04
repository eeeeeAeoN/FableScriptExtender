-- DF_ThreeSuits.lua
-- Entity script for DF_ThreeSuits (Lookout Point / Greatwood Demon Door? - Three Suits)
-- Port of NScript::CV_DemonDoorsScript::CDF_ThreeSuits

local GROUP_SELECT_NONE          = 0
local SCRIPT_AI_PRIORITY_HIGHEST = 5

local GOOD_KNIGHT_OUTFIT = {
    "OBJECT_HERO_SHIRT_ARMOUR_GOOD",
    "OBJECT_HERO_GLOVES_ARMOUR_GOOD",
    "OBJECT_HERO_TROUSERS_ARMOUR_GOOD",
    "OBJECT_HERO_BOOTS_ARMOUR_GOOD",
}

local EVIL_MAGE_OUTFIT = {
    "OBJECT_HERO_SHIRT_WILLROBE_EVIL",
    "OBJECT_HERO_GLOVES_WILLROBE_EVIL",
    "OBJECT_HERO_TROUSERS_WILLROBE_EVIL",
    "OBJECT_HERO_BOOTS_WILLROBE_EVIL",
}

local BANDIT_OUTFIT = {
    "OBJECT_HERO_SHIRT_BANDITCAMP",
    "OBJECT_HERO_TROUSERS_BANDITCAMP",
    "OBJECT_HERO_HAT_BANDITCAMP",
    "OBJECT_HERO_BOOTS_BANDITCAMP",
    "OBJECT_HERO_GLOVES_BANDITCAMP",
}

local function isWearingSuit(quest, outfit)
    local hero = quest:GetHero()
    if not hero then
        return false
    end
    for _, item in ipairs(outfit) do
        if not quest:IsWearingClothingItem(hero, item) then
            return false
        end
    end
    return true
end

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

function Main(quest, me)
    if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then return end
    end

    if quest:IsActiveThreadTerminating() then
        me:ReleaseControl()
        return
    end

    quest:SetThingPersistent(me, true)
    quest:EntitySetAsDamageable(me, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:EntitySetAsKillable(me, false, false)

    local regionExit = quest:GetNearestWithDefName(me, "REGION_EXIT_POINT")
    if regionExit then
        quest:SetRegionExitAsActive(regionExit, false)
    end

    if quest:IsActiveThreadTerminating() then
        me:ReleaseControl()
        return
    end

    local stage = 0

    while true do
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if quest:IsActiveThreadTerminating() then
                me:ReleaseControl()
                return
            end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if stage == 0 then
                if not speakLine(quest, me, "TEXT_QST_088_THREE_SUITS_INTRO") then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    me:ReleaseControl()
                    return
                end
                stage = 1
            end

            if stage == 1 then
                if not isWearingSuit(quest, GOOD_KNIGHT_OUTFIT) then
                    speakLine(quest, me, "TEXT_QST_088_THREE_SUITS_WANT_KNIGHT")
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    if quest:IsActiveThreadTerminating() then
                        me:ReleaseControl()
                        return
                    end
                else
                    if not speakLine(quest, me, "TEXT_QST_088_THREE_SUITS_SEEN_KNIGHT") then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        me:ReleaseControl()
                        return
                    end
                    stage = 2
                end
            end

            if stage == 2 then
                if not isWearingSuit(quest, EVIL_MAGE_OUTFIT) then
                    speakLine(quest, me, "TEXT_QST_088_THREE_SUITS_WANT_MAGE")
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    if quest:IsActiveThreadTerminating() then
                        me:ReleaseControl()
                        return
                    end
                else
                    if not speakLine(quest, me, "TEXT_QST_088_THREE_SUITS_SEEN_MAGE") then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        me:ReleaseControl()
                        return
                    end
                    stage = 3
                end
            end

            if stage == 3 then
                if not isWearingSuit(quest, BANDIT_OUTFIT) then
                    speakLine(quest, me, "TEXT_QST_088_THREE_SUITS_WANT_BANDIT")
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    if quest:IsActiveThreadTerminating() then
                        me:ReleaseControl()
                        return
                    end
                else
                    if not speakLine(quest, me, "TEXT_QST_088_THREE_SUITS_SEEN_BANDIT") then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        me:ReleaseControl()
                        return
                    end

                    if not speakLine(quest, me, "TEXT_QST_088_THREE_SUITS_OPENING") then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        me:ReleaseControl()
                        return
                    end

                    me:FadeOutAndKillEntity(false, 3.0, true)
                    local door = quest:GetThingWithScriptName("DD_ThreeSuits")
                    if door then
                        quest:OpenDoor(door)
                        quest:SetThingPersistent(door, true)
                    end
                    if regionExit then
                        quest:SetRegionExitAsActive(regionExit, true)
                    end
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    me:ReleaseControl()
                    quest:RemoveThing(me, false, true)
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
