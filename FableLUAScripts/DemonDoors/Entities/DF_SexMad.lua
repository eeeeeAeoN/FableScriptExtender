-- DF_SexMad.lua
-- Entity script for DF_SexMad (Bordello / Darkwood Bordello Demon Door - Sex Count)
-- Port of NScript::CV_DemonDoorsScript::CDF_SexMad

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
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if quest:IsActiveThreadTerminating() then
                me:ReleaseControl()
                return
            end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            local sexCount = quest:GetNumberOfTimesHeroHasHadSex() or 0
            local hero = quest:GetHero()

            if sexCount == 0 then
                if (quest:GetHealth(me) or 0.0) > 0.0 and hero then
                    me:Speak(hero, "TEXT_QST_B19_SEX_DOOR_NONE", GROUP_SELECT_NONE, false, true, false)
                end
            elseif sexCount < 4 then
                if (quest:GetHealth(me) or 0.0) > 0.0 and hero then
                    me:Speak(hero, "TEXT_QST_B19_SEX_DOOR_LOW", GROUP_SELECT_NONE, false, true, false)
                end
            elseif sexCount < 7 then
                if (quest:GetHealth(me) or 0.0) > 0.0 and hero then
                    me:Speak(hero, "TEXT_QST_B19_SEX_DOOR_MEDIUM", GROUP_SELECT_NONE, false, true, false)
                end
            elseif sexCount < 10 then
                if (quest:GetHealth(me) or 0.0) > 0.0 and hero then
                    me:Speak(hero, "TEXT_QST_B19_SEX_DOOR_HIGH", GROUP_SELECT_NONE, false, true, false)
                end
            else
                if (quest:GetHealth(me) or 0.0) > 0.0 and hero then
                    me:Speak(hero, "TEXT_QST_B19_SEX_DOOR_DONE", GROUP_SELECT_NONE, false, true, false)
                end

                if not quest:IsActiveThreadTerminating() then
                    me:FadeOutAndKillEntity(false, 3.0, true)
                    local door = quest:GetThingWithScriptName("DD_SexMad")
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
