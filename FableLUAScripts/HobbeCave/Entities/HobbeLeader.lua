-- HobbeLeader.lua
-- Entity script for HobbeLeader in Q_HobbeCave
-- Port of NScript::CQ_HobbeCaveScript::CHobbeLeader

local SCRIPT_AI_PRIORITY_HIGH = 2

function Init(quest, me)
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGH) do
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            return
        end
    end

    while not me:IsAwareOfHero() do
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            me:ReleaseControl()
            return
        end
    end

    if not quest:GetStateBool("KingGruntedOrders") then
        quest:PlayCriteriaSoundOnThing(me, "HOBBE_ALARM_CALL")
        quest:SetStateBool("KingGruntedOrders", true)
    end

    local timerId = quest:RegisterTimer()
    quest:SetTimer(timerId, 8)

    while (quest:GetTimer(timerId) or 0) > 0 do
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            quest:DeregisterTimer(timerId)
            me:ReleaseControl()
            return
        end
        if me:MsgIsHitBy("") then
            break
        end
    end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
    end
    me:ReleaseControl()
    quest:DeregisterTimer(timerId)

    while quest:NewScriptFrame() and quest:IsAlive(me) do
    end
end
