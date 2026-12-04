-- ChasingScreamer.lua
-- Entity script for ChasingScreamer in Q_WizardBattle
-- Ported from NScript::CQ_WizardBattleScript::CChasingScreamer

local SCRIPT_AI_PRIORITY_HIGHEST = 5

function Main(quest, me)
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local chasee = quest:GetThingWithScriptName("HKC_ChasedMan")
    if chasee and not chasee:IsNull() then
        quest:GiveThingBestEnemyTarget(me, chasee)
        me:FollowThing(chasee, 1.0, true)
    end

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(hero, me, 4.0) then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
    end
    me:ReleaseControl()
end
