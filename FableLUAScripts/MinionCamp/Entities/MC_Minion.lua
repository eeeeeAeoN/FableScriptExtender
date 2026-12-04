-- MC_Minion.lua
-- Entity script for MC_Minion in Q_MinionCamp
-- Ported from NScript::CQ_MinionCampScript::CMC_Minion

local downCounted = false

function Init(quest, me)
    downCounted = false
    local S = MinionCampState
    S.NumberOfMinions = S.NumberOfMinions + 1
    quest:ModifyThingHealth(me, 100.0 - quest:GetHealth(me), false)
end

local function OnMinionDown(quest)
    if downCounted then return end
    downCounted = true
    local S = MinionCampState
    S.NumberOfMinions = S.NumberOfMinions - 1
    if S.NumberOfMinions < 0 then
        S.NumberOfMinions = 0
    end
    if S.NumberOfMinions < S.MaxNumberOfMinions
       and (not S.MinionSpawnTimer or quest:GetTimer(S.MinionSpawnTimer) <= 0) then
        MinionCampState.StartMinionSpawnTimer(quest)
    end
end

function OnPredicateFail(quest, me)
    if me:MsgIsKilledBy("") or me:IsDead() or not me:IsAlive() then
        OnMinionDown(quest)
    end
end

function Main(quest, me)
    local S = MinionCampState
    if not me:IsAlive() or me:IsUnconscious() then
        OnMinionDown(quest)
        return
    end
    if not quest:NewScriptFrame(me) then
        OnMinionDown(quest)
        return
    end

    local briar = quest:GetThingWithScriptName("BriarRose")
    local hero  = quest:GetHero()
    local target

    if briar and not briar:IsNull() and briar:IsAlive() and math.random(0, 2) ~= 0 then
        target = briar
    else
        target = hero
    end

    if target and not target:IsNull() then
        quest:GiveThingBestEnemyTarget(me, target)
    end

    while me:IsAlive() and not me:IsUnconscious() do
        if MinionCampState.HitByHero(me) then
            local curHero = quest:GetHero()
            if curHero and not curHero:IsNull() and (not target or target:IsNull() or not target:IsEqualTo(curHero)) then
                target = curHero
                quest:GiveThingBestEnemyTarget(me, curHero)
            end
        end
        if not quest:NewScriptFrame(me) then
            OnMinionDown(quest)
            return
        end
    end

    OnMinionDown(quest)
end
