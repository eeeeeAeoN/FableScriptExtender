-- TH_Whisper.lua
-- Entity script for TH_Whisper in V_TravellingHeroes
-- Port of NScript::CV_TravellingHeroesScript::CTH_Whisper

local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14
local EGP_THE_SHIP                 = 2100

local function isHitAggressivelyByHero(me)
    if me:MsgIsHitBy("SCRIPT_NAME_HERO") then
        return true
    end
    if me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
        and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO") then
        return true
    end
    return false
end

function Init(quest, me)
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    local postSave = quest:GetMasterGameState("PostSavePosition") or 0
    if postSave > EGP_THE_SHIP then
        quest:RemoveRumourCategory("TravHero Whisper")
        quest:RemoveThing(me, false, true)
        return
    end

    quest:SetThingHasInformation(me, false, true, false)
    quest:SetThingPersistent(me, true)
    quest:SetIsPushableByHero(me, false)
    quest:EntitySheatheWeapons(me, false)
    quest:EntitySetAppearanceMorphSeed(me, 1)

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            return
        end
    end

    local turnTimer       = 0
    local chatCount       = 0
    local conversationId  = -1
    local chatDelayFrames = 0

    while true do
        local hero = quest:GetHero()

        if isHitAggressivelyByHero(me) then
            if conversationId ~= -1 then
                quest:RemoveConversation(conversationId, false)
                conversationId = -1
            end
            quest:RemoveRumourCategory("TravHero Whisper")
            quest:SetStateBool("WhisperCutscenePlayed", true)
            me:ReleaseControl()
            quest:RunCutsceneWithSetup("CS_TRAVHERO_WHISPERLEAVE", { HERO = hero, RIVAL = me }, nil, false, true, true, nil)
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame() or not quest:IsAlive(me) then
                    return
                end
            end
        elseif me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if conversationId ~= -1 then
                quest:RemoveConversation(conversationId, false)
                conversationId = -1
            end
            quest:RemoveRumourCategory("TravHero Whisper")
            quest:SetStateBool("WhisperCutscenePlayed", true)
            me:ReleaseControl()
            quest:RunCutsceneWithSetup("CS_TRAVHERO_WHISPERPUB", { HERO = hero, RIVAL = me }, nil, false, true, true, nil)
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame() or not quest:IsAlive(me) then
                    return
                end
            end
        elseif hero and not hero:IsNull()
            and quest:IsDistanceBetweenThingsUnder(me, hero, 5.0)
            and quest:IsDistanceBetweenThingsOver(me, hero, 1.0) then
            if chatDelayFrames <= 0 then
                if chatCount > 3 then
                    chatCount = 1
                end
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                conversationId = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(conversationId, hero)
                quest:AddLineToConversation(conversationId, "TEXT_QST_B14_WHISPERPUB_" .. tostring(chatCount), me, hero, false)
                chatCount = chatCount + 1
                chatDelayFrames = 15 * (math.random(0, 29) + 30)
                turnTimer = 15
            elseif turnTimer <= 0 then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                turnTimer = 15
            end
        end

        turnTimer = turnTimer - 1
        chatDelayFrames = chatDelayFrames - 1
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            me:ReleaseControl()
            return
        end
    end
end
