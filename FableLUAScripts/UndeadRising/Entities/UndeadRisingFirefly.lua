-- UndeadRisingFirefly entity script (ported from NScript::CQ_UndeadRisingScript::CUndeadRisingFirefly)

local CUTSCENE_BEHAVIOUR_NOT_PAUSED = 2

function Main(quest, me)
    local S = UndeadRisingState

    while S.QuestStatus ~= S.STATUS_GRUNT_BATTLE do
        if not quest:NewScriptFrame() then return end
    end

    local timer = quest:RegisterTimer()
    quest:SetTimer(timer, 0)

    local function SpawnAndWait()
        local grave = quest:GetRandomThingWithScriptName("UndeadRisingGrave")
        if not grave or grave:IsNull() then return true end

        local creature = quest:CreateCreature("CREATURE_OK_UNDEAD_SOLDIER_SWORD", grave:GetPos(), "UndeadRisingZombieAttacker")
        if creature and not creature:IsNull() then
            quest:EntitySetCutsceneBehaviour(creature, CUTSCENE_BEHAVIOUR_NOT_PAUSED)
            while creature:IsAlive() do
                if not quest:NewScriptFrame() then return false end
            end
        end
        quest:SetTimer(timer, 7)
        return true
    end

    if S.QuestStatus == S.STATUS_GRUNT_BATTLE then
        if not SpawnAndWait() then
            quest:DeregisterTimer(timer)
            return
        end
    end

    while S.QuestStatus == S.STATUS_GRUNT_BATTLE do
        if not quest:NewScriptFrame() then break end
        while quest:GetTimer(timer) > 0 do
            if not quest:NewScriptFrame() then
                quest:DeregisterTimer(timer)
                return
            end
        end
        if S.QuestStatus == S.STATUS_GRUNT_BATTLE then
            if not SpawnAndWait() then
                quest:DeregisterTimer(timer)
                return
            end
        end
    end

    quest:DeregisterTimer(timer)
end
