-- WillDummy.lua
-- Entity script for Quest GuildTraining (CQ_GuildTrainingScript::CWillDummy)

local HERO_ABILITY_LIGHTNING_SPELL = 11
local GUI_WillDummySpinTimer = 3.0

function Init(quest, me)
end

function Main(quest, me)
    if not me or not me:IsAlive() then return end

    local hero = quest:GetHero()
    local initialAngle = me:GetAngleXY()

    if not quest:NewScriptFrame(me) then return end
    if not quest:NewScriptFrame(me) then return end

    local willHelpTimer = quest:GetStateInt("WillHelpTimer") or 0
    if willHelpTimer > 0 then
        quest:SetTimer(willHelpTimer, 15)
    end

    while not quest:GetMasterGameState("WillTrainingStarted") do
        if not quest:NewScriptFrame(me) then return end
    end

    while not quest:IsActiveThreadTerminating() do
        local hitByLightning = false
        local hitByOther = false

        while true do
            hitByLightning = me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_LIGHTNING_SPELL, "SCRIPT_NAME_HERO")
            if hitByLightning then
                break
            end
            hitByOther = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            if hitByOther then
                break
            end
            if not quest:NewScriptFrame(me) then return end
        end

        if quest:IsActiveThreadTerminating() then return end

        if me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_LIGHTNING_SPELL, "SCRIPT_NAME_HERO") or hitByLightning then
            quest:EntityPlayObjectAnimation(me, "GET_HIT_SPIN", false)
            quest:EntitySetFacingAngle(me, initialAngle + 0.25, true)
            if not quest:NewScriptFrame(me) then return end
            if not quest:NewScriptFrame(me) then return end

            quest:EntitySetFacingAngle(me, initialAngle + 0.5, true)
            quest:SetMasterGameState("WillScore", (quest:GetMasterGameState("WillScore") or 0) + 1)

            willHelpTimer = quest:GetStateInt("WillHelpTimer") or 0
            if willHelpTimer <= 0 or quest:GetTimer(willHelpTimer) <= 0 then
                local willApprentice = quest:GetThingWithScriptName("WillApprentice")
                if willApprentice and willApprentice:IsAlive() then
                    local conv = quest:AddNewConversation(willApprentice, false, false)
                    quest:AddPersonToConversation(conv, hero)
                    quest:AddLineToConversation(conv, "TEXT_QST_028_APPRENTICE_WILL_GOOD_HIT", willApprentice, hero, false)
                else
                    local gm = quest:GetThingWithScriptName("TheRealGuildmaster")
                    if gm and gm:IsAlive() then
                        local conv = quest:AddNewConversation(gm, false, false)
                        quest:AddPersonToConversation(conv, hero)
                        quest:AddLineToConversation(conv, "TEXT_QST_028_GUILDMASTER_WILL_GOOD_HIT", gm, hero, false)
                    end
                end
                if willHelpTimer > 0 then
                    quest:SetTimer(willHelpTimer, 7)
                end
            end

            quest:EntitySetTargetable(me, false)
            quest:Pause(GUI_WillDummySpinTimer)
            quest:EntitySetFacingAngle(me, initialAngle + 0.25, true)
            if not quest:NewScriptFrame(me) then return end
            if not quest:NewScriptFrame(me) then return end

            quest:EntitySetFacingAngle(me, initialAngle, true)
            quest:EntitySetTargetable(me, true)
        elseif me:MsgIsHitBy("SCRIPT_NAME_HERO") or hitByOther then
            willHelpTimer = quest:GetStateInt("WillHelpTimer") or 0
            if willHelpTimer <= 0 or quest:GetTimer(willHelpTimer) <= 0 then
                local willApprentice = quest:GetThingWithScriptName("WillApprentice")
                if willApprentice and willApprentice:IsAlive() then
                    local conv = quest:AddNewConversation(willApprentice, false, false)
                    quest:AddPersonToConversation(conv, hero)
                    quest:AddLineToConversation(conv, "TEXT_QST_028_APPRENTICE_WILL_TROUBLE", willApprentice, hero, false)
                else
                    local gm = quest:GetThingWithScriptName("TheRealGuildmaster")
                    if gm and gm:IsAlive() then
                        local conv = quest:AddNewConversation(gm, false, false)
                        quest:AddPersonToConversation(conv, hero)
                        quest:AddLineToConversation(conv, "TEXT_QST_028_GUILDMASTER_WILL_TROUBLE", gm, hero, false)
                    end
                end
                if willHelpTimer > 0 then
                    quest:SetTimer(willHelpTimer, 7)
                end
            end
        end

        if not quest:NewScriptFrame(me) then return end
    end
end
