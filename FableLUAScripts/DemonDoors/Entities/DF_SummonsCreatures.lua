-- DF_SummonsCreatures.lua
-- Entity script for DF_SummonsCreatures (Abandoned Road / Knothole Glade? Demon Door - Summons Hobbe Waves)
-- Port of NScript::CV_DemonDoorsScript::CDF_SummonsCreatures

local GROUP_SELECT_NONE          = 0
local SCRIPT_AI_PRIORITY_HIGHEST = 5

local CREATURE_TYPES = {
    "CREATURE_HOBBE_BASIC_SPIKE",
    "CREATURE_HOBBE_BASIC",
    "CREATURE_HOBBE_GRUNT_HAMMER",
    "CREATURE_HOBBE_SPELLCASTER",
    "CREATURE_HOBBE_LIEUTENANT",
}

local function areAllCreaturesDead(quest, creatures)
    for _, creature in ipairs(creatures) do
        if creature and not creature:IsNull() and quest:IsAlive(creature) then
            return false
        end
    end
    return true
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

            local hero = quest:GetHero()
            if (quest:GetHealth(me) or 0.0) > 0.0 and hero then
                me:Speak(hero, "TEXT_QST_088_SUMMON_WARNING", GROUP_SELECT_NONE, false, true, false)
            end

            if quest:IsActiveThreadTerminating() then
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                me:ReleaseControl()
                return
            end

            local answer = quest:GiveHeroYesNoQuestion(
                "TEXT_QST_088_SUMMON_QUESTION",
                "TEXT_OBJECT_HERO_ANSWER_YES",
                "TEXT_OBJECT_HERO_ANSWER_NO",
                "",
                true
            )

            if answer < 0 or quest:IsActiveThreadTerminating() or not quest:IsAlive(me) then
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                me:ReleaseControl()
                return
            end

            if answer == 1 then
                local curHero = quest:GetHero()
                if (quest:GetHealth(me) or 0.0) > 0.0 and curHero then
                    me:Speak(curHero, "TEXT_QST_088_SUMMON_INTRO", GROUP_SELECT_NONE, false, true, false)
                end

                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()

                if quest:IsActiveThreadTerminating() then
                    me:ReleaseControl()
                    return
                end

                local nasties = {}
                for _, creatureType in ipairs(CREATURE_TYPES) do
                    if quest:IsActiveThreadTerminating() then
                        me:ReleaseControl()
                        return
                    end

                    local generators = quest:GetAllThingsWithScriptName("DemonDoor_NastyGen")
                    if generators then
                        for _, gen in ipairs(generators) do
                            local pos = gen:GetPos()
                            if pos then
                                local spawned = quest:CreateCreature(creatureType, pos, "DD_GeneratedNasty")
                                if spawned then
                                    nasties[#nasties + 1] = spawned
                                end
                            end
                        end
                    end

                    while not areAllCreaturesDead(quest, nasties) do
                        if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then
                            me:ReleaseControl()
                            return
                        end
                    end
                end

                if not quest:IsActiveThreadTerminating() and quest:IsAlive(me) then
                    quest:StartMovieSequence()
                    quest:PauseAllNonScriptedEntities(true)
                    quest:Pause(2.0)

                    local finishHero = quest:GetHero()
                    if (quest:GetHealth(me) or 0.0) > 0.0 and finishHero then
                        me:Speak(finishHero, "TEXT_QST_088_SUMMON_OPENING", GROUP_SELECT_NONE, false, true, false)
                    end

                    if not quest:IsActiveThreadTerminating() then
                        me:FadeOutAndKillEntity(false, 3.0, true)
                        local door = quest:GetThingWithScriptName("DD_SummonsCreatures")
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
                end

                me:ReleaseControl()
                return
            else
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
end
