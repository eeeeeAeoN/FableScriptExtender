-- SpawnNewHobbe.lua
-- Entity script for SpawnNewHobbe markers in OrchardFarmEast (HobbeToothContest)
-- Port of NScript::CQ_HobbeToothContestScript::CSpawnNewHobbe

function Init(quest, me)
end

function Main(quest, me)
    while quest:GetStateBool("DrinkingHobbesNotHit") do
        if not quest:NewScriptFrame(me) then return end
    end

    while not quest:GetStateBool("CS_OutroBegin") do
        if not quest:NewScriptFrame(me) then return end

        local allHobbes = quest:GetAllThingsWithScriptName("Q_HobbeToothHobbe")
        local hero = quest:GetHero()
        local whisper = quest:GetThingWithScriptName("Q_HobbeToothWhisper")

        local heroNear = hero and quest:IsDistanceBetweenThingsUnder(hero, me, 10.0)
        local whisperNear = whisper and not whisper:IsNull() and quest:IsDistanceBetweenThingsUnder(whisper, me, 10.0)

        if not heroNear and not whisperNear and #allHobbes < 3 then
            local defName = "CREATURE_HOBBE_GRUNT"
            if math.random(0, 3) == 0 then
                if math.random(0, 3) == 0 then
                    defName = "CREATURE_HOBBE_LIEUTENANT"
                else
                    defName = "CREATURE_HOBBE_SPELLCASTER"
                end
            end

            local newHobbe = quest:CreateCreature(defName, me:GetPos(), "Q_HobbeToothHobbe")
            if newHobbe and not newHobbe:IsNull() then
                local heroDist = hero and quest:GetDistanceBetweenThings(newHobbe, hero) or 1000000.0
                local whisperDist = (whisper and not whisper:IsNull() and whisper:IsAlive())
                    and quest:GetDistanceBetweenThings(newHobbe, whisper) or 1000000.0

                if heroDist <= whisperDist then
                    if hero then
                        quest:GiveThingBestEnemyTarget(newHobbe, hero)
                    end
                elseif whisper and not whisper:IsNull() then
                    quest:GiveThingBestEnemyTarget(newHobbe, whisper)
                end
            end

            if not quest:Pause(8.0) then return end
        end
    end
end
