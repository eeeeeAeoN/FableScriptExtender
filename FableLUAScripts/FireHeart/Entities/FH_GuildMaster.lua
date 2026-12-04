-- FH_GuildMaster.lua
-- Entity script for FH_GuildMaster in Q_FireHeart
-- Ported from NScript::CQ_FireHeartScript::CFH_GuildMaster

local SCRIPT_AI_PRIORITY_HIGHEST  = 5
local GROUP_SELECT_NONE           = 0
local ENTITY_MOVE_WALK            = 0
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

local NextLine = 1

function Init(quest, me)
    quest:EntitySetAsKillable(me, false, true)
    quest:SetIsPushableByHero(me, false)
    quest:SetIsThingForcePushable(me, false)
    quest:EntitySetAsUseMovementInActions(me, false)
    NextLine = 1
end

local function SpeakWait(quest, me, hero, key)
    quest:StartMovieSequence("")
    quest:PauseAllNonScriptedEntities(true)
    if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
        me:Speak(hero, key, GROUP_SELECT_NONE, false, true, false)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                return false
            end
        end
    end
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    return true
end

function Main(quest, me)
    local S = FireHeartState
    S.GuildMaster = me
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while not S.HasScytheCutscenePlayed do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    local gmMarker = quest:GetThingWithScriptName("FH_GuildMasterMarker")
    if gmMarker and not gmMarker:IsNull() then
        local pos = gmMarker:GetPos()
        while me:GetDistanceBetweenThingAndPos(pos) > 2.0 do
            me:MoveToPosition(pos, 0.0, ENTITY_MOVE_WALK)
            while me:IsPerformingScriptTask() do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    me:ReleaseControl()
                    return
                end
            end
            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end
    end

    local lookAt = quest:GetThingWithScriptName("FH_GuildMasterLookAt")
    if lookAt and not lookAt:IsNull() then
        quest:EntitySetFacingAngleTowardsThing(me, lookAt, false)
    end
    quest:SetThingHasInformation(me, false, true, false)

    local pointTimer = quest:RegisterTimer()
    quest:SetTimer(pointTimer, 5)

    while not S.MissionSucceeded do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(pointTimer)
            me:ReleaseControl()
            return
        end

        local hero = quest:GetHero()
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if not SpeakWait(quest, me, hero, "TEXT_QST_B01_GM_SPEECH") then
                quest:DeregisterTimer(pointTimer)
                me:ReleaseControl()
                return
            end
        elseif FireHeartState.HitByHero(me) then
            if not SpeakWait(quest, me, hero, "TEXT_QST_B01_GM_ATTACKED") then
                quest:DeregisterTimer(pointTimer)
                me:ReleaseControl()
                return
            end
        elseif quest:GetTimer(pointTimer) <= 0 and hero and not hero:IsNull()
               and quest:IsDistanceBetweenThingsUnder(me, hero, 7.0) then
            quest:EntitySetFacingAngleTowardsThing(me, hero, false)
            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            quest:AddLineToConversation(cid, "TEXT_QST_B01_GM_ENTER_DOOR" .. NextLine, me, hero, false)
            NextLine = NextLine + 1
            if NextLine > 3 then NextLine = 1 end
            quest:SetTimer(pointTimer, math.random(15, 30))
        end
    end

    quest:DeregisterTimer(pointTimer)
    me:ReleaseControl()
end
