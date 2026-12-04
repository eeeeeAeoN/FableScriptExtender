-- DF_DoDamage.lua
-- Entity script for DF_DoDamage (Rose Cottage / Heroes Guild Demon Door? - Strike Hard)
-- Port of NScript::CV_DemonDoorsScript::CDF_DoDamage

local HERO_ABILITY_HEAL_LIFE_SPELL = 14
local GROUP_SELECT_NONE            = 0
local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local DAMAGE_LIMIT                 = 30.0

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
    quest:EntitySetMaxHealth(me, 1000.0, true)
    quest:ModifyThingHealth(me, 1000.0, false)
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)

    local regionExit = quest:GetNearestWithDefName(me, "REGION_EXIT_POINT")
    if regionExit then
        quest:SetRegionExitAsActive(regionExit, false)
    end

    local startHealth = quest:GetHealth(me) or 1000.0

    if quest:IsActiveThreadTerminating() then
        me:ReleaseControl()
        return
    end

    while true do
        local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

        if hitByHero then
            if quest:IsActiveThreadTerminating() then
                me:ReleaseControl()
                return
            end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            local newHealth = quest:GetHealth(me) or 0.0
            local hero = quest:GetHero()

            if (startHealth - newHealth) <= DAMAGE_LIMIT then
                local lineKey = (math.random(0, 1) == 0)
                    and "TEXT_QST_088_DO_DAMAGE_TOO_WEAK_B"
                    or "TEXT_QST_088_DO_DAMAGE_TOO_WEAK_A"

                if (quest:GetHealth(me) or 0.0) > 0.0 and hero then
                    me:Speak(hero, lineKey, GROUP_SELECT_NONE, false, true, false)
                end

                quest:ModifyThingHealth(me, 1000.0, false)
                startHealth = quest:GetHealth(me) or 1000.0
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()

                if quest:IsActiveThreadTerminating() then
                    me:ReleaseControl()
                    return
                end
            else
                if not quest:IsActiveThreadTerminating() then
                    if (quest:GetHealth(me) or 0.0) > 0.0 and hero then
                        me:Speak(hero, "TEXT_QST_088_DO_DAMAGE_OPENING", GROUP_SELECT_NONE, false, true, false)
                    end

                    if not quest:IsActiveThreadTerminating() then
                        me:FadeOutAndKillEntity(false, 3.0, true)
                        local door = quest:GetThingWithScriptName("DD_DoDamage")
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
                me:ReleaseControl()
                return
            end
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
                    me:Speak(hero, "TEXT_QST_088_DO_DAMAGE_INTRO", GROUP_SELECT_NONE, false, true, false)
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
