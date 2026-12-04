-- HobbeTorrent.lua
-- Entity script for HobbeTorrent in Q_HobbeCave
-- Port of NScript::CQ_HobbeCaveScript::CHobbeTorrent

local HC_HOBBE_MAX_NUMBER_IN_REGION = 10

local numberToGenerate = 0

function Init(quest, me)
    numberToGenerate = tonumber(me:GetDataString()) or 0
end

function OnPersist(quest, me, context)
    numberToGenerate = quest:PersistTransferInt(context, "NumberToGenerate", numberToGenerate)
end

function Main(quest, me)
    while not quest:GetStateBool("NymphAngry") and not quest:GetStateBool("ReleaseBrat") do
        if not quest:NewScriptFrame() then
            return
        end
    end

    local timerId = quest:RegisterTimer()

    while numberToGenerate > 0 do
        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(timerId)
            return
        end

        local hobbeList = quest:GetAllThingsWithScriptName("HobbeRoaming") or {}
        while #hobbeList > HC_HOBBE_MAX_NUMBER_IN_REGION do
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
                for _, h in ipairs(hobbeList) do
                    if h and not h:IsNull() and quest:IsDead(h) then
                        anyDead = true
                    end
                end
            end
            hobbeList = quest:GetAllThingsWithScriptName("HobbeRoaming") or {}
        end

        if (quest:GetTimer(timerId) or 0) <= 0 then
            local hero = quest:GetHero()
            local pos = me:GetPos()
            if hero and not hero:IsNull()
                and quest:IsDistanceBetweenThingsOver(me, hero, 8.0)
                and not quest:IsCameraPosOnScreen(pos) then
                local creatureType = "CREATURE_HOBBE_GRUNT"
                local roll = math.random(0, 11)
                if roll == 0 then
                    creatureType = "CREATURE_HOBBE_SPELLCASTER"
                elseif roll == 1 then
                    creatureType = "CREATURE_HOBBE_LIEUTENANT"
                elseif roll >= 2 and roll <= 4 then
                    creatureType = "CREATURE_HOBBE_GRUNT_SPIKE"
                elseif roll >= 5 and roll <= 6 then
                    creatureType = "CREATURE_HOBBE_GRUNT_HAMMER"
                end

                quest:CreateCreatureNearby(creatureType, pos, 5.0, "HobbeRoaming")
                numberToGenerate = numberToGenerate - 1
                quest:SetTimer(timerId, 2)
            end
        end
    end

    quest:RemoveThing(me, false, true)
    quest:DeregisterTimer(timerId)
end
