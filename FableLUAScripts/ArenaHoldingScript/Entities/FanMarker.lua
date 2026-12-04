-- FanMarker.lua
-- Ported from NScript::CQ_ArenaHoldingScriptScript::CFanMarker

ArenaHoldingScriptState = ArenaHoldingScriptState or {
    PlayerAttackedFans   = false,
    FansCanLeaveNow      = false,
    OakvaleInsult        = false,
    ArenaOver            = false,
    InHitCutsceneAlready = false,
}
local S = ArenaHoldingScriptState

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local GROUP_SELECT_NONE          = 0

local function HandleFansHitReaction(quest, oakvaleFan, bowerstoneFan, hookCoastFan, useAmbientFallback)
    oakvaleFan:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST)
    bowerstoneFan:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST)
    hookCoastFan:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST)

    local hero = quest:GetHero()
    if useAmbientFallback and S.InHitCutsceneAlready then
        local cid = quest:AddNewConversation(oakvaleFan, false, false)
        quest:AddPersonToConversation(cid, hookCoastFan)
        quest:AddPersonToConversation(cid, bowerstoneFan)
        quest:AddPersonToConversation(cid, hero)
        quest:AddLineToConversation(cid, "TEXT_QST_005_V2_FAN_OAKVALE_CHAT_HIT", oakvaleFan, hero, false)
        quest:AddLineToConversation(cid, "TEXT_QST_005_V2_FAN_BOWERSTONE_CHAT_HIT", hookCoastFan, hero, false)
        quest:AddLineToConversation(cid, "TEXT_QST_005_V2_FAN_HOOK_COAST_CHAT_HIT", bowerstoneFan, hero, false)
    elseif not S.InHitCutsceneAlready then
        S.InHitCutsceneAlready = true
        quest:StartMovieSequence()
        quest:PauseAllNonScriptedEntities(true)
        if quest:GetHealth(oakvaleFan) > 0.0 then
            oakvaleFan:Speak(hero, "TEXT_QST_005_V2_FAN_OAKVALE_CHAT_HIT", GROUP_SELECT_NONE, false, true, false)
        end
        if quest:GetHealth(bowerstoneFan) > 0.0 then
            bowerstoneFan:Speak(hero, "TEXT_QST_005_V2_FAN_BOWERSTONE_CHAT_HIT", GROUP_SELECT_NONE, false, true, false)
        end
        if quest:GetHealth(hookCoastFan) > 0.0 then
            hookCoastFan:Speak(hero, "TEXT_QST_005_V2_FAN_HOOK_COAST_CHAT_HIT", GROUP_SELECT_NONE, false, true, false)
        end
        S.InHitCutsceneAlready = false
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
    end

    S.FansCanLeaveNow = true
    quest:EntitySetAsKillable(oakvaleFan, true, true)
    quest:EntitySetAsKillable(hookCoastFan, true, true)
    quest:EntitySetAsKillable(bowerstoneFan, true, true)
    oakvaleFan:ReleaseControl()
end

local function PlayTwoFanLine(quest, speaker, listener, textKey)
    local cid = quest:AddNewConversation(speaker, false, false)
    quest:AddPersonToConversation(cid, listener)
    quest:AddLineToConversation(cid, textKey, speaker, listener, false)
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    local oakvaleFan    = quest:GetThingWithScriptName("OakvaleFan")
    local bowerstoneFan = quest:GetThingWithScriptName("BowerstoneFan")
    local hookCoastFan  = quest:GetThingWithScriptName("HookCoastFan")

    quest:EntitySetAsKillable(oakvaleFan, false, true)
    quest:EntitySetAsKillable(hookCoastFan, false, true)
    quest:EntitySetAsKillable(bowerstoneFan, false, true)

    local timer = quest:RegisterTimer()
    quest:SetTimer(timer, 0)

    local chatLevel = 0
    while me:IsAlive() and not S.FansCanLeaveNow and not quest:IsQuestCompleted("Q_Arena") do
        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(timer)
            return
        end

        if S.PlayerAttackedFans then
            HandleFansHitReaction(quest, oakvaleFan, bowerstoneFan, hookCoastFan, true)
        elseif quest:IsDistanceBetweenThingsUnder(me, quest:GetHero(), 4.0) and quest:GetTimer(timer) <= 0 then
            if chatLevel == 0 then
                PlayTwoFanLine(quest, bowerstoneFan, oakvaleFan, "TEXT_QST_005_V2_FAN_EARLY_CHAT_FIRST")
                chatLevel = 1
            elseif chatLevel == 1 then
                PlayTwoFanLine(quest, oakvaleFan, bowerstoneFan, "TEXT_QST_005_V2_FAN_EARLY_CHAT_SECOND")
                chatLevel = 2
            elseif chatLevel == 2 then
                PlayTwoFanLine(quest, hookCoastFan, oakvaleFan, "TEXT_QST_005_V2_FAN_EARLY_CHAT_THIRD")
                chatLevel = 3
            elseif chatLevel == 3 then
                PlayTwoFanLine(quest, hookCoastFan, oakvaleFan, "TEXT_QST_005_V2_FAN_EARLY_CHAT_FOURTH")
                chatLevel = 4
            elseif chatLevel == 4 then
                PlayTwoFanLine(quest, bowerstoneFan, hookCoastFan, "TEXT_QST_005_V2_FAN_EARLY_CHAT_FIFTH")
                chatLevel = 5
            elseif chatLevel == 5 then
                PlayTwoFanLine(quest, oakvaleFan, hookCoastFan, "TEXT_QST_005_V2_FAN_EARLY_CHAT_SIXTH")
                chatLevel = 6
            elseif chatLevel == 6 then
                PlayTwoFanLine(quest, bowerstoneFan, oakvaleFan, "TEXT_QST_005_V2_FAN_EARLY_CHAT_SEVENTH")
                chatLevel = 7
            elseif chatLevel == 7 then
                PlayTwoFanLine(quest, oakvaleFan, bowerstoneFan, "TEXT_QST_005_V2_FAN_EARLY_CHAT_EIGTH")
                chatLevel = 8
            elseif chatLevel == 8 then
                PlayTwoFanLine(quest, bowerstoneFan, oakvaleFan, "TEXT_QST_005_V2_FAN_EARLY_CHAT_NINTH")
                S.OakvaleInsult = true
                chatLevel = 9
            elseif chatLevel == 9 then
                PlayTwoFanLine(quest, oakvaleFan, bowerstoneFan, "TEXT_QST_005_V2_FAN_EARLY_CHAT_TENTH")
                chatLevel = 10
            elseif chatLevel == 10 then
                PlayTwoFanLine(quest, bowerstoneFan, oakvaleFan, "TEXT_QST_005_V2_FAN_EARLY_CHAT_ELEVENTH")
                chatLevel = 11
            elseif chatLevel == 11 then
                PlayTwoFanLine(quest, oakvaleFan, bowerstoneFan, "TEXT_QST_005_V2_FAN_EARLY_CHAT_TWELFTH")
                chatLevel = 12
            elseif chatLevel == 12 then
                PlayTwoFanLine(quest, bowerstoneFan, oakvaleFan, "TEXT_QST_005_V2_FAN_EARLY_CHAT_OAKVALE_INSULT")
                chatLevel = 13
            elseif chatLevel == 13 then
                PlayTwoFanLine(quest, oakvaleFan, bowerstoneFan, "TEXT_QST_005_V2_FAN_EARLY_CHAT_BOWERSTONE_INSULT")
                chatLevel = 12
            end
            quest:SetTimer(timer, 3)
        end
    end

    local lateChatLevel = 0
    while me:IsAlive() and not S.FansCanLeaveNow and not S.ArenaOver do
        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(timer)
            return
        end

        if S.PlayerAttackedFans then
            HandleFansHitReaction(quest, oakvaleFan, bowerstoneFan, hookCoastFan, false)
        elseif quest:IsDistanceBetweenThingsUnder(me, quest:GetHero(), 4.0) and quest:GetTimer(timer) <= 0 then
            if lateChatLevel == 0 then
                PlayTwoFanLine(quest, oakvaleFan, bowerstoneFan, "TEXT_QST_005_V2_FAN_LATE_CHAT_FIRST")
                quest:SetTimer(timer, 3)
                lateChatLevel = 1
                quest:AddItemToContainer(oakvaleFan, "OBJECT_HERO_HELMET_CHAINMAIL")
            elseif lateChatLevel == 1 then
                PlayTwoFanLine(quest, bowerstoneFan, hookCoastFan, "TEXT_QST_005_V2_FAN_LATE_CHAT_SECOND")
                quest:SetTimer(timer, 3)
                lateChatLevel = 2
            elseif lateChatLevel == 2 then
                PlayTwoFanLine(quest, oakvaleFan, bowerstoneFan, "TEXT_QST_005_V2_FAN_LATE_CHAT_THIRD")
                quest:SetTimer(timer, 3)
                lateChatLevel = 3
            elseif lateChatLevel == 3 then
                PlayTwoFanLine(quest, hookCoastFan, bowerstoneFan, "TEXT_QST_005_V2_FAN_LATE_CHAT_FOURTH")
                quest:SetTimer(timer, 3)
                lateChatLevel = 4
            elseif lateChatLevel == 4 then
                PlayTwoFanLine(quest, oakvaleFan, hookCoastFan, "TEXT_QST_005_V2_FAN_LATE_CHAT_FIFTH")
                quest:SetTimer(timer, 3)
                lateChatLevel = 5
            elseif lateChatLevel == 5 then
                PlayTwoFanLine(quest, hookCoastFan, bowerstoneFan, "TEXT_QST_005_V2_FAN_LATE_CHAT_SIXTH")
                quest:SetTimer(timer, 3)
                lateChatLevel = 6
            elseif lateChatLevel == 6 then
                PlayTwoFanLine(quest, bowerstoneFan, hookCoastFan, "TEXT_QST_005_V2_FAN_LATE_CHAT_SEVENTH")
                quest:SetTimer(timer, 3)
                S.ArenaOver = true
                lateChatLevel = 7
                quest:EntitySetAsKillable(oakvaleFan, true, true)
                quest:EntitySetAsKillable(hookCoastFan, true, true)
                quest:EntitySetAsKillable(bowerstoneFan, true, true)
            end
        end
    end

    while me:IsAlive() do
        if not quest:NewScriptFrame() then break end
    end

    quest:DeregisterTimer(timer)
end
