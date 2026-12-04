-- ProphetCage.lua
-- Entity script for ProphetCage in Q_FireHeart
-- Ported from NScript::CQ_FireHeartScript::CProphetCage

local IWasActivated = false
local MyID          = 0

function Init(quest, me)
    IWasActivated = false
    MyID = tonumber(me:GetDataString()) or 0
end

function Main(quest, me)
    local S = FireHeartState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    while not IWasActivated do
        if S.ProphetsReleased[MyID] then
            while not quest:GetCutsceneFlag("OPENCAGE") do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end
            quest:CreateEffectAtPos("CRYSTAL_IMPLODE_01", me:GetPos(), 0.0, false, false)
            quest:FadeOutAndKillEntity(me, true, 0.2, true)
            quest:SetCutsceneFlag("OPENCAGE", false)
            IWasActivated = true
        elseif S.ProphetsKilled[MyID] then
            while not quest:GetCutsceneFlag("OPENCAGE") do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end
            quest:CreateEffectAtPos("CRYSTAL_OPEN_01", me:GetPos(), 0.0, false, false)
            quest:FadeOutAndKillEntity(me, true, 0.2, true)
            quest:SetCutsceneFlag("OPENCAGE", false)
            IWasActivated = true
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while me:IsAlive() and quest:NewScriptFrame(me) do
    end
end
