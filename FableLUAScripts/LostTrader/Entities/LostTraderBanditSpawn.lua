-- LostTraderBanditSpawn entity script (ported from NScript::CV_LostTraderScript::CLostTraderBanditSpawn)

local function WaitWhileAlive(quest, thing)
    while thing and not thing:IsNull() and thing:IsAlive() do
        if not quest:NewScriptFrame() then return false end
    end
    return true
end

local function WaitUntilOffscreenAndFar(quest, me)
    while true do
        local hero = quest:GetHero()
        local pos  = me:GetPos()
        if not quest:IsCameraPosOnScreen(pos)
           and (not hero or hero:IsNull() or not quest:IsDistanceBetweenThingsUnder(me, hero, 15.0)) then
            return true
        end
        if not quest:NewScriptFrame() then return false end
    end
end

function Main(quest, me)
    local S = LostTraderState

    -- Wave 1
    local bandit = quest:CreateCreature(S.GetRandomBanditName(), me:GetPos(), "")
    if not WaitWhileAlive(quest, bandit) then return end

    -- Wave 2
    if not WaitUntilOffscreenAndFar(quest, me) then return end
    local hero = quest:GetHero()
    bandit = quest:CreateCreature(S.GetRandomBanditName(), me:GetPos(), "")
    if bandit and not bandit:IsNull() and hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(bandit, hero)
    end
    if not WaitWhileAlive(quest, bandit) then return end

    -- Wave 3
    while not S.ReachedTrader do
        if not quest:NewScriptFrame() then return end
    end
    if not WaitUntilOffscreenAndFar(quest, me) then return end
    hero = quest:GetHero()
    bandit = quest:CreateCreature(S.GetRandomBanditName(), me:GetPos(), "")
    if bandit and not bandit:IsNull() and hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(bandit, hero)
    end
    if not WaitWhileAlive(quest, bandit) then return end

    -- Wave 4 (final ambush)
    while true do
        hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 30.0) then
            break
        end
        if not quest:NewScriptFrame() then return end
    end

    quest:CreateCreature(S.GetRandomBanditName(), me:GetPos(), "")
    quest:RemoveThing(me, false, true)
end
