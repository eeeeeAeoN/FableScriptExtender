-- OrchardFarmFarmer.lua
-- Entity script for OrchardFarmFarmer in OrchardFarmEast (HobbeToothContest)
-- Port of NScript::CQ_HobbeToothContestScript::COrchardFarmFarmer

local HERO_ABILITY_HEAL_LIFE_SPELL = 14
local GROUP_SELECT_NONE            = 0

local DISAPPROVAL_ANIMS = {
    "ST_OPINION_DISAPPROVAL_POINTING_AWAY_GET_OUT",
    "ST_OPINION_DISAPPROVAL_SHAKE_FIST",
    "ST_OPINION_DISAPPROVAL_DISMISSING_HAND_SWIPE",
}

function Init(quest, me)
    quest:EntitySetAsKillable(me, false, true)
    quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_CORE")
end

function Main(quest, me)
    while not quest:GetStateBool("CS_IntroDone") do
        if not quest:NewScriptFrame(me) or not me:IsAlive() then return end

        local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

        if hitByHero then
            quest:SetStateBool("WhisperOrFarmerHit", true)
            quest:EntitySetInFaction(me, "FACTION_HERO")
        end
    end

    while not me:AcquireControl(4) do
        if not quest:NewScriptFrame(me) or not me:IsAlive() then return end
        if quest:GetStateBool("CS_OutroBegin") then return end
    end

    quest:MiniMapRemoveMarker(me)

    local farmerTimerID = quest:RegisterTimer()
    quest:SetTimer(farmerTimerID, 0)
    local shouldSpeakNow = false

    local function cleanup()
        quest:DeregisterTimer(farmerTimerID)
        me:ReleaseControl()
    end

    while not quest:GetStateBool("CS_OutroBegin") do
        if not quest:NewScriptFrame(me) or not me:IsAlive() then
            cleanup()
            return
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") or shouldSpeakNow then
            shouldSpeakNow = false
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if (quest:GetHealth(me) or 0.0) > 0.0 then
                local hero = quest:GetHero()
                if hero then
                    me:Speak(hero, "TEXT_QST_035_FARMER_CHAT", GROUP_SELECT_NONE, false, true, false)
                end
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end

        local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

        if hitByHero then
            quest:EntitySetInFaction(me, "FACTION_HERO")
        end

        if (quest:GetTimer(farmerTimerID) or 0) <= 0 then
            local hero = quest:GetHero()
            if hero and quest:IsDistanceBetweenThingsUnder(hero, me, 5.5) then
                quest:EntitySetFacingAngleTowardsThing(me, hero)

                local quickTimerID = quest:RegisterTimer()
                quest:SetTimer(quickTimerID, 2)

                while (quest:GetTimer(quickTimerID) or 0) > 0 do
                    if not quest:NewScriptFrame(me) or not me:IsAlive() or quest:GetStateBool("CS_OutroBegin") then
                        quest:DeregisterTimer(quickTimerID)
                        cleanup()
                        return
                    end
                    if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                        shouldSpeakNow = true
                        break
                    end
                end

                quest:DeregisterTimer(quickTimerID)

                if not shouldSpeakNow then
                    local anim = DISAPPROVAL_ANIMS[math.random(1, #DISAPPROVAL_ANIMS)]
                    me:PlayAnimation_NonBlocking(anim, false, false, false)

                    quest:SetTimer(farmerTimerID, 15)
                    local convID = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(convID, hero)
                    quest:AddLineToConversation(convID, "TEXT_QST_035_FARMER_ASIDE", me, hero, false)
                end
            end
        end
    end

    cleanup()
end
