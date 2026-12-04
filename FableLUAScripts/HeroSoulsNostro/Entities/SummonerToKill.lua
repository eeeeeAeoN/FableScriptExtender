-- SummonerToKill.lua
-- Entity script for SummonerToKill in Q_HeroSoulsNostro
-- Ported from NScript::CQ_HeroSoulsNostroScript::CSummonerToKill

function Init(quest, me)
    HeroSoulsNostroState.SummonerCount = HeroSoulsNostroState.SummonerCount + 1
end

local function OnPredicateFail(quest, me)
    if me:MsgIsKilledBy("") then
        HeroSoulsNostroState.SummonerCount = HeroSoulsNostroState.SummonerCount - 1
    end
end

function Main(quest, me)
    local S = HeroSoulsNostroState
    if not me:IsAlive() then OnPredicateFail(quest, me) return end
    if not quest:NewScriptFrame(me) then return end

    while not S.KickedOffQuestStartScreen do
        if not me:IsAlive() then OnPredicateFail(quest, me) return end
        if not quest:NewScriptFrame(me) then return end
    end

    quest:RemoveThing(me, false, true)
end
