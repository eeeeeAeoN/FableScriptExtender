-- FH_Villager.lua
-- Entity script for FH_Villager in Q_FireHeart
-- Ported from NScript::CQ_FireHeartScript::CFH_Villager

local SCRIPT_AI_PRIORITY_HIGHEST     = 5
local GROUP_SELECT_RANDOM_NO_REPEAT  = 2
local ENTITY_MOVE_RUN                = 1

local MyID = 0

function Init(quest, me)
    local S = FireHeartState
    MyID = tonumber(me:GetDataString()) or 0
    S.Villagers[MyID] = me
    S.ShouldVillagerSpeak[MyID] = false
    quest:SetIsPushableByHero(me, false)
end

local function MyGroupHit()
    local S = FireHeartState
    if MyID < 3 then
        return S.HasHeroHitVillagersGroupOne
    else
        return S.HasHeroHitVillagersGroupTwo
    end
end

function Main(quest, me)
    local S = FireHeartState
    if MyGroupHit() then
        quest:RemoveThing(me, false, true)
        return
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while not S.MissionSucceeded and not MyGroupHit() do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end

        local hero = quest:GetHero()
        if FireHeartState.HitByHero(me) then
            if MyID < 3 then
                S.HasHeroHitVillagersGroupOne = true
            else
                S.HasHeroHitVillagersGroupTwo = true
            end
        elseif S.ShouldVillagerSpeak[MyID] then
            if hero and not hero:IsNull() then
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, "TEXT_QST_B01_VILLAGER" .. MyID .. "_COMMENT_NEW", me, hero, false)
            end
            S.ShouldVillagerSpeak[MyID] = false
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            quest:StartMovieSequence("")
            quest:PauseAllNonScriptedEntities(true)
            if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
                me:Speak(hero, "TEXT_QST_B01_VILLAGER" .. MyID .. "_ON_TALK", GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false)
                while me:IsPerformingScriptTask() do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        me:ReleaseControl()
                        return
                    end
                end
            end
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end
    end

    if MyGroupHit() and S.VillagerEscapeMarker and not S.VillagerEscapeMarker:IsNull() then
        me:MoveToPosition(S.VillagerEscapeMarker:GetPos(), 1.0, ENTITY_MOVE_RUN)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end
        if quest:IsDistanceBetweenThingsUnder(me, S.VillagerEscapeMarker, 4.0) then
            quest:FadeOutAndKillEntity(me, true, 2.5, true)
        else
            quest:RemoveThing(me, false, true)
        end
    else
        quest:RemoveThing(me, false, true)
    end

    me:ReleaseControl()
end
