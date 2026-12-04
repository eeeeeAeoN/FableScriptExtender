-- M_UndeadHere entity script (ported from NScript::CV_HauntedHouseScript::CM_UndeadHere)

local SPAWN_DISTANCE = 3.0

local Counter = 0

function Main(quest, me)
    local S = HauntedHouseState
    while not S.InHouse do
        if not quest:NewScriptFrame() then return end
    end

    local myCreature = nil
    while not S.CellarDoorOpen do
        if not quest:NewScriptFrame() then return end

        if S.UndeadAlive < S.MaxUndead then
            local shouldSpawn = false
            if Counter < 10 and quest:IsDistanceBetweenThingsOver(me, quest:GetHero(), SPAWN_DISTANCE) then
                shouldSpawn = true
            else
                quest:Pause(1.0)
                if S.UndeadAlive < S.MaxUndead and not S.CellarDoorOpen
                   and quest:IsDistanceBetweenThingsOver(me, quest:GetHero(), SPAWN_DISTANCE) then
                    shouldSpawn = true
                end
            end

            if shouldSpawn then
                S.UndeadAlive = S.UndeadAlive + 1
                quest:SetCreatureCreationDelayFrames(1)
                local defName = (math.random(0, 1) == 0)
                    and "CREATURE_OK_UNDEAD_SOLDIER_SWORD_HH"
                    or  "CREATURE_OK_UNDEAD_SOLDIER_AXE_HH"
                myCreature = quest:CreateCreature(defName, me:GetPos(), "HHUndead", true)
                quest:ResetCreatureCreationDelayFrames()
                Counter = Counter + 1
            end
        end

        while myCreature and not myCreature:IsNull() and myCreature:IsAlive() do
            if not quest:NewScriptFrame() then return end
        end
    end
end
