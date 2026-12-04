-- FH_Prisoner.lua
-- Entity script for FH_Prisoner in Q_FireHeart
-- Ported from NScript::CQ_FireHeartScript::CFH_Prisoner

local Chosen       = false
local MyCageNumber = 0

function Init(quest, me)
    local S = FireHeartState
    Chosen = false
    MyCageNumber = tonumber(me:GetDataString()) or 0
    S.ShouldProphetSpeak[MyCageNumber] = false
    S.Prophets[MyCageNumber] = me
end

local function MakeComment(quest, me)
    local S = FireHeartState
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        local cid = quest:AddNewConversation(me, true, false)
        quest:AddPersonToConversation(cid, hero)
        quest:AddLineToConversation(cid, S.ProphetComment, me, hero, false)
    end
    S.ShouldProphetSpeak[MyCageNumber] = false
end

local function MakeRoundStartComment(quest, me)
    local S = FireHeartState
    local tag = "TEXT_QST_B01_PROPHET" .. (MyCageNumber + 1) .. "_START"
    if S.PuzzleRound > 0 then
        if S.MissionHistory == S.EMH_ALL_PROPHETS_FREED then
            tag = tag .. "GOOD"
        elseif S.MissionHistory == S.EMH_SOME_PROPHETS_FREED then
            tag = tag .. "DEFAULT"
        else
            tag = tag .. "BAD"
        end
    end
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        local cid = quest:AddNewConversation(me, true, false)
        quest:AddPersonToConversation(cid, hero)
        quest:AddLineToConversation(cid, tag, me, hero, false)
    end
end

local function GetEndSpeech()
    local S = FireHeartState
    local tag = "TEXT_QST_B01_PROPHET" .. (S.PuzzleRound + 1)
    if S.PuzzleRound == 0 then
        return tag .. "_FREED"
    elseif S.MissionHistory == S.EMH_ALL_PROPHETS_FREED then
        return tag .. "_FREED_ASEXPECTED"
    elseif S.MissionHistory == S.EMH_SOME_PROPHETS_FREED then
        return tag .. "_FREED_DEFAULT"
    else
        return tag .. "_FREED_SURPRISE"
    end
end

local function GetEndCutscene()
    local S = FireHeartState
    local tag = "CS_FIREHEART_KILL" .. (MyCageNumber + 1)
    if MyCageNumber > 0 then
        if S.MissionHistory == S.EMH_ALL_PROPHETS_FREED then
            return tag .. "S"
        elseif S.MissionHistory == S.EMH_SOME_PROPHETS_FREED then
            return tag .. "D"
        else
            return tag .. "X"
        end
    end
    return tag
end

local SCRIPT_AI_PRIORITY_HIGHEST = 5

function Main(quest, me)
    local S = FireHeartState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    S.ProphetsScripted = S.ProphetsScripted + 1

    while S.PuzzleRound < MyCageNumber do
        if S.ShouldProphetSpeak[MyCageNumber] then
            MakeComment(quest, me)
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    S.Guest = MyCageNumber
    MakeRoundStartComment(quest, me)

    while not Chosen do
        if S.ProphetsReleased[MyCageNumber] then
            local args = {
                ["$LINE"]   = GetEndSpeech(),
                ["$CAMERA"] = "CAM_FH_PRIS" .. MyCageNumber,
            }
            FireHeartState.PlayCutscene(quest, "CS_FIREHEART_RELEASE", args)
            S.FreedProphets = S.FreedProphets + 1
            S.StartNumberOfSuns = S.StartNumberOfSuns - 1
            FireHeartState.UpdateHistory(false)
            Chosen = true
            S.KilledAllPrisoners = false
            quest:GiveHeroMorality(S.MoralityChangeOnFreed)
        elseif S.ProphetsKilled[MyCageNumber] then
            FireHeartState.PlayCutscene(quest, GetEndCutscene())
            S.KilledProphets = S.KilledProphets + 1
            S.StartNumberOfSuns = S.StartNumberOfSuns + 1
            FireHeartState.UpdateHistory(true)
            Chosen = true
            S.FreedAllPrisoners = false
            quest:GiveHeroMorality(S.MoralityChangeOnKilled)
        elseif S.ShouldProphetSpeak[MyCageNumber] then
            MakeComment(quest, me)
        end

        if not Chosen then
            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end
    end

    S.PuzzleRound = S.PuzzleRound + 1
    quest:CreateThread("FireHeart_CheckCompletion")
    S.Prophets[MyCageNumber] = nil
    me:ReleaseControl()
    quest:RemoveThing(me, false, true)
    quest:HeroQuitFireheartMinigame()
end
