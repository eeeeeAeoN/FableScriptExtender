-- DF_BeEvil.lua
-- Entity script for DF_BeEvil (Barrow Fields Demon Door? - Perform Evil Deed)
-- Port of NScript::CV_DemonDoorsScript::CDF_BeEvil

local GROUP_SELECT_NONE          = 0
local SCRIPT_AI_PRIORITY_HIGHEST = 5
local MORALITY_SUPER_EVIL        = 0
local TRIGGER_DISTANCE           = 10.0
local EVILNESS_NEEDED            = 0.0125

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

    local evilEnough = false

    while not quest:IsActiveThreadTerminating() do
        local hero = quest:GetHero()
        while not (hero and quest:IsDistanceBetweenThingsUnder(me, hero, TRIGGER_DISTANCE)) do
            if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then
                me:ReleaseControl()
                return
            end
            hero = quest:GetHero()
        end

        if quest:IsActiveThreadTerminating() then
            me:ReleaseControl()
            return
        end

        local initialMorality = quest:GetHeroMorality() or 0.0

        while true do
            if quest:IsActiveThreadTerminating() then
                me:ReleaseControl()
                return
            end

            local alreadyEvil = (quest:GetHeroMoralityCategory() == MORALITY_SUPER_EVIL)
            local curMorality = quest:GetHeroMorality() or 0.0
            if alreadyEvil or (initialMorality - curMorality >= EVILNESS_NEEDED) then
                evilEnough = true
            end

            local checkHero = quest:GetHero()
            if checkHero and quest:IsDistanceBetweenThingsOver(me, checkHero, TRIGGER_DISTANCE) then
                break
            end

            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                if quest:IsActiveThreadTerminating() then
                    me:ReleaseControl()
                    return
                end

                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)

                local talkHero = quest:GetHero()
                if evilEnough then
                    local openKey = alreadyEvil
                        and "TEXT_QST_088_BE_EVIL_ALREADY_EVIL_OPENING"
                        or "TEXT_QST_088_BE_EVIL_OPENING"

                    if (quest:GetHealth(me) or 0.0) > 0.0 and talkHero then
                        me:Speak(talkHero, openKey, GROUP_SELECT_NONE, false, true, false)
                    end

                    if not quest:IsActiveThreadTerminating() then
                        me:FadeOutAndKillEntity(false, 3.0, true)
                        local door = quest:GetThingWithScriptName("DD_BeEvil")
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
                    return
                else
                    if (quest:GetHealth(me) or 0.0) > 0.0 and talkHero then
                        me:Speak(talkHero, "TEXT_QST_088_BE_EVIL_INTRO", GROUP_SELECT_NONE, false, true, false)
                    end
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()

                    if quest:IsActiveThreadTerminating() then
                        me:ReleaseControl()
                        return
                    end
                end
            end

            if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then
                me:ReleaseControl()
                return
            end
        end

        if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then
            me:ReleaseControl()
            return
        end
    end

    me:ReleaseControl()
end
