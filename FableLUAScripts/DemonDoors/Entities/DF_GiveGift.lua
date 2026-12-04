-- DF_GiveGift.lua
-- Entity script for DF_GiveGift (Rose Cottage Demon Door - Romantic Gift)
-- Port of NScript::CV_DemonDoorsScript::CDF_GiveGift

local GROUP_SELECT_NONE          = 0
local SCRIPT_AI_PRIORITY_HIGHEST = 5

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

    while true do
        if me:MsgIsPresentedWithItem() and g_PresentedItemName and quest:IsGiftRomantic(g_PresentedItemName) then
            break
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if quest:IsActiveThreadTerminating() then
                me:ReleaseControl()
                return
            end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if (quest:GetHealth(me) or 0.0) > 0.0 then
                local hero = quest:GetHero()
                if hero then
                    me:Speak(hero, "TEXT_QST_088_GIVE_GIFT_INTRO", GROUP_SELECT_NONE, false, true, false)
                end
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

            if quest:IsActiveThreadTerminating() then
                me:ReleaseControl()
                return
            end
        end

        if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then
            me:ReleaseControl()
            return
        end
    end

    if quest:IsActiveThreadTerminating() then
        me:ReleaseControl()
        return
    end

    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)

    local hero = quest:GetHero()
    if (quest:GetHealth(me) or 0.0) > 0.0 and hero then
        me:Speak(hero, "TEXT_QST_088_GIVE_GIFT_OPENING", GROUP_SELECT_NONE, false, true, false)
    end

    if not quest:IsActiveThreadTerminating() then
        me:FadeOutAndKillEntity(false, 3.0, true)
        local door = quest:GetThingWithScriptName("DD_GiveGift")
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

    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    me:ReleaseControl()
end
