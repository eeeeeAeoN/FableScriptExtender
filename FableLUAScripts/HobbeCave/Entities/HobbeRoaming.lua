-- HobbeRoaming.lua
-- Entity script for HobbeRoaming in Q_HobbeCave
-- Port of NScript::CQ_HobbeCaveScript::CHobbeRoaming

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

    local hero = quest:GetHero()

    if quest:GetStateBool("AlarmTriggered") then
        if math.random(0, 3) == 0 then
            while true do
                if (hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0))
                    or me:IsAwareOfHero() then
                    break
                end
                if not quest:NewScriptFrame() or not quest:IsAlive(me) then
                    me:ReleaseControl()
                    return
                end
            end
            quest:PlayCriteriaSoundOnThing(me, "HOBBE_ALARM_CALL")
        end
    else
        while not quest:GetStateBool("AlarmTriggered") do
            if not quest:NewScriptFrame() or not quest:IsAlive(me) then
                me:ReleaseControl()
                return
            end
            if me:IsAwareOfHero() then
                quest:PlayCriteriaSoundOnThing(me, "HOBBE_ALARM_CALL")
                quest:SetStateBool("AlarmTriggered", true)
            end
        end
    end

    hero = quest:GetHero()
    local followers = (hero and not hero:IsNull() and quest:GetFollowingEntityList(hero)) or {}
    if #followers > 0 and math.random(0, 2) == 0 and not quest:IsRegionLoaded("HobbeCaveNymphFocal") then
        local idx = math.random(1, #followers)
        quest:GiveThingBestEnemyTarget(me, followers[idx])
    else
        if hero and not hero:IsNull() then
            quest:GiveThingBestEnemyTarget(me, hero)
        end
    end

    me:ReleaseControl()

    local bandit = quest:GetThingWithScriptName("BanditSacrifice")
    while bandit and not bandit:IsNull() and quest:IsAlive(bandit) do
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            return
        end
        if not quest:GetStateBool("HobbesCloseby") and quest:IsDistanceBetweenThingsUnder(me, bandit, 10.0) then
            quest:SetStateBool("HobbesCloseby", true)
        end
    end

    while quest:NewScriptFrame() and quest:IsAlive(me) do
    end
end
