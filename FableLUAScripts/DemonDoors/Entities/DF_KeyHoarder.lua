-- DF_KeyHoarder.lua
-- Entity script for DF_KeyHoarder (Necropolis Demon Door - Silver Keys)
-- Port of NScript::CV_DemonDoorsScript::CDF_KeyHoarder

local GROUP_SELECT_NONE          = 0
local SCRIPT_AI_PRIORITY_HIGHEST = 5
local SILVER_KEY_OBJECT          = "OBJECT_SILVER_KEY"

local function restoreCameraAndHero(quest)
    local hero = quest:GetHero()
    if hero then
        quest:EntitySetAsDrawable(hero, true)
    end
    quest:FixMovieSequenceCamera(false)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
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

    while true do
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if quest:IsActiveThreadTerminating() then
                me:ReleaseControl()
                return
            end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            quest:FixMovieSequenceCamera(true)

            local camFace = quest:GetThingWithScriptName("CAM_NDD_FACE")
            if camFace then
                quest:CameraUseCameraPoint(camFace, {}, {}, -1.0, 0, -1)
            end

            local hero = quest:GetHero()
            if hero then
                quest:EntitySetAsDrawable(hero, false)
            end

            if (quest:GetHealth(me) or 0.0) > 0.0 and hero then
                me:Speak(hero, "TEXT_QST_B19_SILVER_DOOR_INTRO", GROUP_SELECT_NONE, false, true, false)
            end

            if quest:IsActiveThreadTerminating() then
                restoreCameraAndHero(quest)
                me:ReleaseControl()
                return
            end

            local ans1 = quest:GiveHeroYesNoQuestion(
                "TEXT_QST_B19_SILVER_DOOR_QUESTION",
                "TEXT_OBJECT_HERO_ANSWER_YES",
                "TEXT_OBJECT_HERO_ANSWER_NO",
                "",
                true
            )

            if ans1 < 0 or quest:IsActiveThreadTerminating() or not quest:IsAlive(me) then
                restoreCameraAndHero(quest)
                me:ReleaseControl()
                return
            end

            if ans1 == 0 then
                if (quest:GetHealth(me) or 0.0) > 0.0 then
                    local h = quest:GetHero()
                    if h then
                        me:Speak(h, "TEXT_QST_B19_SILVER_DOOR_REFUSAL", GROUP_SELECT_NONE, false, true, false)
                    end
                end
                restoreCameraAndHero(quest)
            else
                local h = quest:GetHero()
                local hasKeys = h and quest:IsObjectInThingsPossession(SILVER_KEY_OBJECT, h)

                if not hasKeys then
                    if (quest:GetHealth(me) or 0.0) > 0.0 and h then
                        me:Speak(h, "TEXT_QST_B19_SILVER_DOOR_ACCEPT_NONE", GROUP_SELECT_NONE, false, true, false)
                    end

                    if not quest:IsActiveThreadTerminating() then
                        me:FadeOutAndKillEntity(false, 3.0, true)
                        local door = quest:GetThingWithScriptName("DD_KeyHoarder")
                        if door then
                            quest:OpenDoor(door)
                            quest:SetThingPersistent(door, true)
                        end
                        if regionExit then
                            quest:SetRegionExitAsActive(regionExit, true)
                        end
                        restoreCameraAndHero(quest)
                        me:ReleaseControl()
                        quest:RemoveThing(me, false, true)
                        return
                    end

                    restoreCameraAndHero(quest)
                    me:ReleaseControl()
                    return
                else
                    if (quest:GetHealth(me) or 0.0) > 0.0 and h then
                        me:Speak(h, "TEXT_QST_B19_SILVER_DOOR_FIRST_OK", GROUP_SELECT_NONE, false, true, false)
                    end

                    if quest:IsActiveThreadTerminating() then
                        restoreCameraAndHero(quest)
                        me:ReleaseControl()
                        return
                    end

                    local ans2 = quest:GiveHeroYesNoQuestion(
                        "TEXT_QST_B19_SILVER_DOOR_SECOND_QUESTION",
                        "TEXT_OBJECT_HERO_ANSWER_YES",
                        "TEXT_OBJECT_HERO_ANSWER_NO",
                        "",
                        true
                    )

                    if ans2 < 0 or quest:IsActiveThreadTerminating() or not quest:IsAlive(me) then
                        restoreCameraAndHero(quest)
                        me:ReleaseControl()
                        return
                    end

                    if ans2 == 0 then
                        if (quest:GetHealth(me) or 0.0) > 0.0 then
                            local h2 = quest:GetHero()
                            if h2 then
                                me:Speak(h2, "TEXT_QST_B19_SILVER_DOOR_REFUSAL", GROUP_SELECT_NONE, false, true, false)
                            end
                        end
                        restoreCameraAndHero(quest)
                    else
                        if (quest:GetHealth(me) or 0.0) > 0.0 then
                            local h2 = quest:GetHero()
                            if h2 then
                                me:Speak(h2, "TEXT_QST_B19_SILVER_DOOR_ACCEPT_SOME", GROUP_SELECT_NONE, false, true, false)
                            end
                        end

                        if quest:IsActiveThreadTerminating() then
                            restoreCameraAndHero(quest)
                            me:ReleaseControl()
                            return
                        end

                        local curHero = quest:GetHero()
                        if curHero and quest:IsObjectInThingsPossession(SILVER_KEY_OBJECT, curHero) then
                            repeat
                                if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then
                                    restoreCameraAndHero(quest)
                                    me:ReleaseControl()
                                    return
                                end
                                quest:TakeObjectFromHero(SILVER_KEY_OBJECT)
                                curHero = quest:GetHero()
                            until not (curHero and quest:IsObjectInThingsPossession(SILVER_KEY_OBJECT, curHero))
                        end

                        if not quest:IsActiveThreadTerminating() then
                            me:FadeOutAndKillEntity(false, 3.0, true)
                            local door = quest:GetThingWithScriptName("DD_KeyHoarder")
                            if door then
                                quest:OpenDoor(door)
                                quest:SetThingPersistent(door, true)
                            end
                            if regionExit then
                                quest:SetRegionExitAsActive(regionExit, true)
                            end
                            restoreCameraAndHero(quest)
                            me:ReleaseControl()
                            quest:RemoveThing(me, false, true)
                            return
                        end

                        restoreCameraAndHero(quest)
                        me:ReleaseControl()
                        return
                    end
                end
            end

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
