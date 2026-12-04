-- GuardInWoods.lua
-- Entity script for GuardInWoods in Q_HeroSoulsGuildmaster
-- Ported from NScript::CQ_HeroSoulsGuildmasterScript::CGuardInWoods (Init COMDAT-merged)

local deathHandled = false

function Init(quest, me)
    deathHandled = false
    HeroSoulsGuildmasterState.GuardInWoodsCount = HeroSoulsGuildmasterState.GuardInWoodsCount + 1
end

function OnPredicateFail(quest, me)
    if deathHandled then return end
    if me:MsgIsKilledBy("") or me:IsDead() or not me:IsAlive() then
        deathHandled = true
        if HeroSoulsGuildmasterState.GuardInWoodsCount > 0 then
            HeroSoulsGuildmasterState.GuardInWoodsCount = HeroSoulsGuildmasterState.GuardInWoodsCount - 1
        end
    end
end

function Main(quest, me)
    local S = HeroSoulsGuildmasterState
    if not me:IsAlive() then OnPredicateFail(quest, me) return end
    if not quest:NewScriptFrame(me) then OnPredicateFail(quest, me) return end

    while not S.PlayedGuildMasterCS do
        if not me:IsAlive() then OnPredicateFail(quest, me) return end
        if not quest:NewScriptFrame(me) then OnPredicateFail(quest, me) return end
    end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
    end

    while me:IsAlive() do
        if not quest:NewScriptFrame(me) then break end
    end

    OnPredicateFail(quest, me)
end
