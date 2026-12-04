-- SpeakingMarker.lua
-- Entity script for SpeakingMarker in Q_OpeningGraveyardSecretPassage
-- Ported from NScript::CQ_OpeningGraveyardSecretPassageScript::CSpeakingMarker

local test = 0

function Init(quest, me)
    test = 0
end

local WARN_LINES = {
    [1] = "TEXT_QST_049_VOICE_WARN1",
    [2] = "TEXT_QST_049_VOICE_WARN2",
    [3] = "TEXT_QST_049_VOICE_WARN4",
    [4] = "TEXT_QST_049_VOICE_WARN3",
}

function Main(quest, me)
    local S = OpeningGraveyardSecretPassageState
    if not me:IsAlive() then return end
    test = 1

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(hero, me, 8.0) then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local id = tonumber(me:GetDataString()) or 0
    local line = WARN_LINES[id]
    local hero = quest:GetHero()
    if line and hero and not hero:IsNull() then
        local cid = quest:AddNewConversation(me, false, false)
        quest:AddPersonToConversation(cid, hero)
        quest:AddLineToConversation(cid, line, me, hero, false)
    end

    if id == 3 then
        local markers = quest:GetAllThingsWithScriptName("SecondUndeadAmbush") or {}
        for _, m in ipairs(markers) do
            if m and not m:IsNull() and m:IsAlive() then
                local newUndead = quest:CreateCreature("CREATURE_OK_UNDEAD_GENERAL_LOW_DETAIL", m:GetPos(), "UndeadLieutenant")
                S.LieutenantAround = true
                if newUndead and not newUndead:IsNull() and newUndead:IsAlive() and hero and not hero:IsNull() then
                    quest:GiveThingBestEnemyTarget(newUndead, hero)
                end
            end
        end
    end

    while me:IsAlive() and quest:NewScriptFrame(me) do end
end
