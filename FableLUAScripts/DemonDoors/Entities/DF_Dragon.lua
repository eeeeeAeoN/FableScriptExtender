-- DF_Dragon.lua
-- Entity script for DF_Dragon (Greatwood Gorge / Necropolis Demon Door - High Renown)
-- Port of NScript::CV_DemonDoorsScript::CDF_Dragon

local GROUP_SELECT_NONE          = 0
local SCRIPT_AI_PRIORITY_HIGHEST = 5

local RENOWN_LINES = {
    [0] = "TEXT_QST_088_DRAGON_RENOWN_ZERO",
    [1] = "TEXT_QST_088_DRAGON_RENOWN_ZERO",
    [2] = "TEXT_QST_088_DRAGON_RENOWN_ONE",
    [3] = "TEXT_QST_088_DRAGON_RENOWN_ONE",
    [4] = "TEXT_QST_088_DRAGON_RENOWN_TWO",
    [5] = "TEXT_QST_088_DRAGON_RENOWN_TWO",
    [6] = "TEXT_QST_088_DRAGON_RENOWN_THREE",
}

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
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if quest:IsActiveThreadTerminating() then
                me:ReleaseControl()
                return
            end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            local renown = quest:GetHeroRenownLevel() or 0
            local hero = quest:GetHero()

            if renown == 7 then
                if (quest:GetHealth(me) or 0.0) > 0.0 and hero then
                    me:Speak(hero, "TEXT_QST_088_DRAGON_RENOWN_FOUR", GROUP_SELECT_NONE, false, true, false)
                end

                if not quest:IsActiveThreadTerminating() then
                    me:FadeOutAndKillEntity(false, 3.0, true)
                    local door = quest:GetThingWithScriptName("DD_Dragon")
                    if door then
                        quest:OpenDoor(door)
                        quest:SetThingPersistent(door, true)
                    end
                    if regionExit then
                        quest:SetRegionExitAsActive(regionExit, true)
                    end
                    quest:ActivateQuest("Q_DragonBossFight")
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    me:ReleaseControl()
                    quest:RemoveThing(me, false, true)
                    return
                end

                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                me:ReleaseControl()
                return
            end

            local lineKey = RENOWN_LINES[renown]
            if lineKey and (quest:GetHealth(me) or 0.0) > 0.0 and hero then
                me:Speak(hero, lineKey, GROUP_SELECT_NONE, false, true, false)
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
end
