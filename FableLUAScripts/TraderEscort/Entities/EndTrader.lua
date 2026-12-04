-- EndTrader.lua
-- Entity script for EndTrader in BarrowFields (TraderEscort)
-- Port of NScript::CQ_TraderEscortScript::CEndTrader

local GROUP_SELECT_NONE   = 0
local GROUP_SELECT_RANDOM = 1
local ENTITY_MOVE_WALK    = 0

local endingCanStart = false

local function SpeakLineInMovieSequence(quest, me, textKey, selectMethod, prePause, sheatheWeapons)
    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)

    if sheatheWeapons then
        quest:SheatheHeroWeapons()
    end
    if prePause and prePause > 0.0 then
        if not quest:Pause(prePause) then
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            return false
        end
    end

    if (quest:GetHealth(me) or 0.0) > 0.0 then
        local hero = quest:GetHero()
        if hero then
            me:Speak(hero, textKey, selectMethod, false, true, false)
        end
    end

    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    return true
end

function Init(quest, me)
    endingCanStart = false
    quest:SetIsPushableByHero(me, false)
    if quest:GetStateBool("IntroFinished") then
        quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_CORE")
    end
end

function OnPredicateFail(quest, me)
    if me:MsgIsKilledBy("") and endingCanStart then
        quest:SetStateBool("EndStarted", true)
    end
end

function Main(quest, me)
    if not quest:NewScriptFrame(me) or not me:IsAlive() then return end

    while not me:AcquireControl(4) do
        if not quest:NewScriptFrame(me) or not me:IsAlive() then return end
    end

    local startTheEnd = quest:GetThingWithScriptName("M_EndTheQuestHere")

    while true do
        if not quest:GetStateBool("IntroFinished") then
            me:ReleaseControl()
            while me:IsAlive() do
                if not quest:NewScriptFrame(me) then return end
            end
            return
        end

        local hero = quest:GetHero()
        while not (hero and startTheEnd and not startTheEnd:IsNull() and quest:IsDistanceBetweenThingsUnder(startTheEnd, hero, 3.0)) do
            if not quest:NewScriptFrame(me) or not me:IsAlive() then
                me:ReleaseControl()
                return
            end
            hero = quest:GetHero()
        end

        local traders = quest:GetAllThingsWithScriptName("DarkwoodTrader")
        local aliveCounter = quest:GetStateInt("TradersStillAliveCounter") or 0
        if #traders == aliveCounter and aliveCounter > 0 then
            endingCanStart = true
            break
        end

        if not SpeakLineInMovieSequence(quest, me, "TEXT_QST_067_ENDTRADER_NOT_ALL_PRESENT", GROUP_SELECT_NONE, 0.5, false) then
            me:ReleaseControl()
            return
        end

        while quest:IsRegionLoaded("BarrowFields") do
            if not quest:NewScriptFrame(me) or not me:IsAlive() then
                me:ReleaseControl()
                return
            end
            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                SpeakLineInMovieSequence(quest, me, "TEXT_QST_067_ENDTRADER_NOT_ALL_PRESENT", GROUP_SELECT_NONE, 0.0, false)
            end
        end

        if not quest:NewScriptFrame(me) or not me:IsAlive() then
            me:ReleaseControl()
            return
        end
    end

    if not SpeakLineInMovieSequence(quest, me, "TEXT_QST_067_ENDTRADER_GREETINGS", GROUP_SELECT_NONE, 0.2, true) then
        me:ReleaseControl()
        return
    end

    quest:SetStateBool("EndStarted", true)

    local endPos = quest:GetThingWithScriptName("TraderEndPos")
    local endPosCoords = endPos and not endPos:IsNull() and endPos:GetPos() or nil

    while endPosCoords and quest:GetDistanceBetweenThingAndPos(me, endPosCoords) > 5.0 do
        me:MoveToPosition_NonBlocking(endPosCoords, 3.0, ENTITY_MOVE_WALK)
        while me:IsPerformingScriptTask() do
            if not quest:NewScriptFrame(me) or not me:IsAlive() then
                me:ReleaseControl()
                return
            end
        end
        if not quest:NewScriptFrame(me) or not me:IsAlive() then
            me:ReleaseControl()
            return
        end
    end

    quest:MiniMapRemoveMarker(me)
    me:ReleaseControl()

    while true do
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            while not me:AcquireControl(4) do
                if not quest:NewScriptFrame(me) or not me:IsAlive() then return end
            end

            SpeakLineInMovieSequence(quest, me, "TEXT_QST_067_ENDTRADER_THANKS", GROUP_SELECT_RANDOM, 0.0, false)
            me:ReleaseControl()
        end

        if not quest:NewScriptFrame(me) or not me:IsAlive() then
            return
        end
    end
end
