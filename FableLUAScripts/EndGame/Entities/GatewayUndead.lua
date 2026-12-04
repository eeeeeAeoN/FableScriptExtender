-- GatewayUndead.lua
-- Entity script for GatewayUndead in Q_EndGame
-- Ported from NScript::CQ_EndGameScript::CGatewayUndead (Init & Main COMDAT-merged)

function Init(quest, me)
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
    end
end

local function CreditKill(me, raiseAmount)
    local S = EndGameState
    local amount = (raiseAmount and raiseAmount > 0.0) and raiseAmount or 50.0
    local delta
    if S.UndeadBar < 50.0 then
        delta = amount * 3.0
    elseif S.UndeadBar < 250.0 then
        delta = amount * 2.0
    elseif S.UndeadBar < 500.0 then
        delta = amount
    else
        delta = amount * 0.5
    end
    S.UndeadBar = S.UndeadBar + delta
end

function OnPredicateFail(quest, me)
    -- Fallback if engine terminates thread externally via OnPredicateFail
    if me and not me:IsNull() and me:MsgIsKilledBy("") then
        CreditKill(me, 50.0)
    end
end

function Main(quest, me)
    local raiseAmount = quest:GetHealth(me) or 0.0
    if raiseAmount <= 0.0 then
        raiseAmount = 50.0
    end
    local credited = false

    local function TryCredit()
        if not credited and (me:MsgIsKilledBy("") or me:IsDead() or not me:IsAlive()) then
            credited = true
            CreditKill(me, raiseAmount)
        end
    end

    if not me:IsAlive() then
        TryCredit()
        return
    end
    if not quest:NewScriptFrame(me) then
        TryCredit()
        return
    end

    while me:IsAlive() do
        if me:MsgIsKilledBy("") or me:IsDead() then
            TryCredit()
            return
        end
        if not quest:NewScriptFrame(me) then
            TryCredit()
            return
        end
    end

    TryCredit()
end
