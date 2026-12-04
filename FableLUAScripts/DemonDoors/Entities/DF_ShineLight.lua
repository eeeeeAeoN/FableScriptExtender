-- DF_ShineLight.lua
-- Entity script for DF_ShineLight (Darkwood Demon Door - Hand Lamp)
-- Port of NScript::CV_DemonDoorsScript::CDF_ShineLight

local GROUP_SELECT_NONE          = 0
local SCRIPT_AI_PRIORITY_HIGHEST = 5
local TRIGGER_DISTANCE           = 4.0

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
        local hero = quest:GetHero()
        if hero and quest:IsDistanceBetweenThingsUnder(me, hero, TRIGGER_DISTANCE)
            and quest:IsHeroHandLampLit()
        then
            break
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if quest:IsActiveThreadTerminating() then
                me:ReleaseControl()
                return
            end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            quest:FixMovieSequenceCamera(true)

            local talkHero = quest:GetHero()
            if talkHero then
                quest:EntitySetAsDrawable(talkHero, false)
            end

            local camClose = quest:GetThingWithScriptName("CAM_DD_CLOSE")
            if camClose then
                quest:CameraUseCameraPoint(camClose, me, -1.0, 0, -1)
            end

            if (quest:GetHealth(me) or 0.0) > 0.0 and talkHero then
                me:Speak(talkHero, "TEXT_QST_088_SHINE_LIGHT_INTRO", GROUP_SELECT_NONE, false, true, false)
            end

            local restoreHero = quest:GetHero()
            if restoreHero then
                quest:EntitySetAsDrawable(restoreHero, true)
            end
            quest:FixMovieSequenceCamera(false)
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
    quest:FixMovieSequenceCamera(true)

    local hero = quest:GetHero()
    local marker = quest:GetThingWithScriptName("MK_DD")
    if hero and marker then
        quest:EntityTeleportToThing(hero, marker, false)
    end

    local camWide = quest:GetThingWithScriptName("CAM_DD_WIDE")
    if camWide then
        quest:CameraUseCameraPoint(camWide, me, -1.0, 0, -1)
    end

    if (quest:GetHealth(me) or 0.0) > 0.0 and hero then
        me:Speak(hero, "TEXT_QST_088_SHINE_LIGHT_OPENING", GROUP_SELECT_NONE, false, true, false)
    end

    if not quest:IsActiveThreadTerminating() then
        me:FadeOutAndKillEntity(false, 3.0, true)
        local door = quest:GetThingWithScriptName("DD_ShineLight")
        if door then
            quest:OpenDoor(door)
            quest:SetThingPersistent(door, true)
        end
        if regionExit then
            quest:SetRegionExitAsActive(regionExit, true)
        end
        quest:FixMovieSequenceCamera(false)
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
        me:ReleaseControl()
        quest:RemoveThing(me, false, true)
        return
    end

    quest:FixMovieSequenceCamera(false)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    me:ReleaseControl()
end
