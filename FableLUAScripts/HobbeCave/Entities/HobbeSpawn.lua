-- HobbeSpawn.lua
-- Entity script for HobbeSpawn in Q_HobbeCave
-- Port of NScript::CQ_HobbeCaveScript::CHobbeSpawn

local HC_SPAWN_COUNT_POST_RELEASE_GSON = 1
local HC_REDUCE_COUNT_POST_SIDE_ROOM   = 1
local HC_SPAWN_GENERATION_RADIUS       = 5.0
local HC_HOBBE_SPAWN_DELAY             = 12
local HC_HOBBE_MAX_NUMBER_IN_REGION    = 10

function Init(quest, me)
end

function Main(quest, me)
    local timerId = quest:RegisterTimer()
    local numberToGenerate = 0

    if quest:GetStateBool("ReleaseBrat") then
        numberToGenerate = HC_SPAWN_COUNT_POST_RELEASE_GSON
    elseif quest:GetStateBool("KilledSideRoomHobbes") then
        numberToGenerate = (tonumber(me:GetDataString()) or 0) - HC_REDUCE_COUNT_POST_SIDE_ROOM
    else
        numberToGenerate = tonumber(me:GetDataString()) or 0
    end

    local hobbesToSpawn = quest:GetStateInt("HobbesToSpawn")
    if numberToGenerate > hobbesToSpawn then
        numberToGenerate = hobbesToSpawn
    end

    while numberToGenerate > 0 do
        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(timerId)
            return
        end

        if quest:GetStateBool("AlarmTriggered") and (quest:GetTimer(timerId) or 0) <= 0 then
            local hobbeCount = quest:GetAllThingsWithScriptName("HobbeRoaming") or {}
            while #hobbeCount > HC_HOBBE_MAX_NUMBER_IN_REGION do
                if not quest:NewScriptFrame() then
                    quest:DeregisterTimer(timerId)
                    return
                end
                local anyDead = false
                while not anyDead do
                    if not quest:NewScriptFrame() then
                        quest:DeregisterTimer(timerId)
                        return
                    end
                    for _, h in ipairs(hobbeCount) do
                        if h and not h:IsNull() and quest:IsDead(h) then
                            anyDead = true
                        end
                    end
                end
                hobbeCount = quest:GetAllThingsWithScriptName("HobbeRoaming") or {}
            end

            if not quest:GetStateBool("InCutscene") then
                local pos = me:GetPos()
                local hero = quest:GetHero()
                if not quest:IsCameraPosOnScreen(pos)
                    and hero and not hero:IsNull()
                    and quest:IsDistanceBetweenThingsOver(me, hero, 8.0) then
                    local hobbe = quest:CreateCreatureNearby("CREATURE_HOBBE_GRUNT", pos, HC_SPAWN_GENERATION_RADIUS, "HobbeRoaming")
                    if hobbe and not hobbe:IsNull() then
                        quest:GiveThingBestEnemyTarget(hobbe, hero)
                    end
                    numberToGenerate = numberToGenerate - 1
                end
            end

            quest:SetTimer(timerId, HC_HOBBE_SPAWN_DELAY)
        end
    end

    local curSpawn = quest:GetStateInt("HobbesToSpawn")
    if curSpawn > 1 then
        quest:SetStateInt("HobbesToSpawn", curSpawn - 1)
    end

    quest:DeregisterTimer(timerId)
end
