-- SP_UndeadTrigger.lua
-- Entity script for SP_UndeadTrigger in Q_SecretPassage
-- Ported from NScript::CQ_SecretPassageScript::CSP_UndeadTrigger

function Main(quest, me)
    local S = SecretPassageState
    if not me:IsAlive() then return end

    if not S.DoorsBeingDone then
        S.DoorsBeingDone = true
        quest:CreateThread("SP_SwitchDoorsOnAndOff")
    end

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 2.5) then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local spawnScriptName = "SP_UndeadSpawnPoint" .. me:GetDataString()
    local spawnMarkers    = quest:GetAllThingsWithScriptName(spawnScriptName) or {}
    local spawnedEnemies  = {}
    local hero            = quest:GetHero()

    for _, m in ipairs(spawnMarkers) do
        if m and not m:IsNull() and m:IsAlive() then
            if m:GetDataString() == "BlockADoor" then
                S.DoorsBlocked = true
            end
            local undead = quest:CreateCreature("CREATURE_OK_UNDEAD_SOLDIER_SWORD", m:GetPos(), "EnemySeekingHero")
            if undead and not undead:IsNull() and undead:IsAlive() then
                if hero and not hero:IsNull() then
                    quest:GiveThingBestEnemyTarget(undead, hero)
                end
                table.insert(spawnedEnemies, undead)
            end
        end
    end

    while S.AnyAlive(spawnedEnemies) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    S.DoorsBlocked = false
    quest:RemoveThing(me, false, true)
end
