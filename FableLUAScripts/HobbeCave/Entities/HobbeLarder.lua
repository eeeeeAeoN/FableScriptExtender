-- HobbeLarder.lua
-- Entity script for HobbeLarder in Q_HobbeCave
-- Port of NScript::CQ_HobbeCaveScript::CHobbeLarder

local SCRIPT_AI_PRIORITY_HIGH = 2
local HC_HOBBE_GRUNT_DELAY = 5

function Init(quest, me)
end

function OnPredicateFail(quest, me)
    quest:SetStateBool("HobbesCloseby", false)
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    if not quest:IsAlive(me) then
        OnPredicateFail(quest, me)
        return
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGH) do
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            OnPredicateFail(quest, me)
            return
        end
    end

    local timerId = quest:RegisterTimer()

    while not quest:GetStateBool("KingGruntedOrders") do
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            quest:DeregisterTimer(timerId)
            me:ReleaseControl()
            OnPredicateFail(quest, me)
            return
        end
        if me:IsAwareOfHero() and (quest:GetTimer(timerId) or 0) <= 0 then
            quest:SetTimer(timerId, HC_HOBBE_GRUNT_DELAY)
        end
    end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
    end
    me:ReleaseControl()

    local bandit = quest:GetThingWithScriptName("BanditSacrifice")
    while bandit and not bandit:IsNull() and quest:IsAlive(bandit) do
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            quest:DeregisterTimer(timerId)
            OnPredicateFail(quest, me)
            return
        end
        if not quest:GetStateBool("HobbesCloseby") and quest:IsDistanceBetweenThingsUnder(me, bandit, 10.0) then
            quest:SetStateBool("HobbesCloseby", true)
        end
    end

    quest:DeregisterTimer(timerId)
    while quest:NewScriptFrame() do
        if not quest:IsAlive(me) then
            OnPredicateFail(quest, me)
            return
        end
    end
end
