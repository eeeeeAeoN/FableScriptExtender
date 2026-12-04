-- Q_HobbeToothWhisper.lua
-- Entity script for Q_HobbeToothWhisper in OrchardFarmEast (HobbeToothContest)
-- Port of NScript::CQ_HobbeToothContestScript::CQ_HobbeToothWhisper

local HERO_ABILITY_HEAL_LIFE_SPELL = 14
local ENTITY_MOVE_RUN              = 1

local function AcquireWhisperControl(quest, me, priority)
    while not me:AcquireControl(priority) do
        if not quest:NewScriptFrame(me) or not me:IsAlive() then
            return false
        end
        if quest:GetStateBool("CS_OutroBegin") then
            return false
        end
    end
    return true
end

function Init(quest, me)
    quest:EntitySetInFaction(me, "FACTION_HERO")
    quest:EntitySetAsKillable(me, false, true)
    quest:EntitySetBossPhase(me, 2)
    quest:SetThingHasInformation(me, false, true, false)
end

function Main(quest, me)
    while not quest:GetStateBool("CS_IntroDone") do
        if not quest:NewScriptFrame(me) or not me:IsAlive() then return end

        local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

        if hitByHero then
            quest:SetStateBool("WhisperOrFarmerHit", true)
            quest:EntitySetInFaction(me, "FACTION_HERO")
        end
    end

    if not AcquireWhisperControl(quest, me, 1) then return end

    while not quest:GetStateBool("CS_OutroBegin") do
        local enemy = quest:GetNearestWithScriptName(me, "Q_HobbeToothHobbe")
        if not enemy or enemy:IsNull() or not enemy:IsAlive() then
            enemy = quest:GetNearestWithScriptName(me, "DrinkingHobbe")
        end

        if enemy and not enemy:IsNull() and enemy:IsAlive() then
            quest:EntitySetThingAsEnemyOfThing(me, enemy)
            quest:GiveThingBestEnemyTarget(me, enemy)
            me:MoveToThing_NonBlocking(enemy, 0.0, ENTITY_MOVE_RUN)

            while enemy:IsAlive() and not quest:GetStateBool("CS_OutroBegin") do
                if not quest:NewScriptFrame(me) or not me:IsAlive() then
                    me:ReleaseControl()
                    return
                end
                quest:ModifyThingHealth(me, 1.0, false)
            end
        else
            local generator = quest:GetNearestWithScriptName(me, "SpawnNewHobbe")
            me:ReleaseControl()
            if not AcquireWhisperControl(quest, me, 4) then return end

            if generator and not generator:IsNull() then
                me:MoveToThing_NonBlocking(generator, 0.0, ENTITY_MOVE_RUN)
                while me:IsPerformingScriptTask() and not quest:GetStateBool("CS_OutroBegin") do
                    if not quest:NewScriptFrame(me) or not me:IsAlive() then
                        me:ReleaseControl()
                        return
                    end
                end
            end

            me:ReleaseControl()
            if quest:GetStateBool("CS_OutroBegin") then break end
            if not AcquireWhisperControl(quest, me, 1) then return end
        end

        if quest:GetStateBool("CS_OutroBegin") then break end
        if not quest:NewScriptFrame(me) or not me:IsAlive() then
            me:ReleaseControl()
            return
        end
    end

    me:ReleaseControl()
end
