-- MotherTorture.lua
-- Entity script for MotherTorture in Q_SecretPassage
-- Ported from NScript::CQ_SecretPassageScript::CMotherTorture

local SCRIPT_AI_PRIORITY_HIGHEST    = 5
local GROUP_SELECT_RANDOM_NO_REPEAT = 2
local MUSIC_SET_DANGER              = 24

function Init(quest, me)
    quest:EntitySetAllStategroupsEnabled(me, false)
    quest:EntitySetStategroupEnabled(me, "SG_MINION_FOLLOW_THING", true)
    quest:EntitySetAsRespondingToFollowAndWaitExpressions(me, false)
end

local function SpeakWait(quest, me, hero, line)
    quest:StartMovieSequence("")
    quest:PauseAllNonScriptedEntities(true)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            return false
        end
    end
    if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
        me:Speak(hero, line, GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then break end
        end
    end
    me:ReleaseControl()
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    return true
end

function Main(quest, me)
    local S = SecretPassageState
    if not me:IsAlive() then return end

    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_CORE")

    if not S.MotherFound then
        while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
        end

        local lever    = quest:GetThingWithScriptName("MotherCellLever")
        local cellDoor = quest:GetThingWithScriptName("MotherCellDoor")
        if cellDoor and not cellDoor:IsNull() and cellDoor:IsAlive() then
            quest:EntitySetTargetable(cellDoor, false)
        end

        while not (lever and not lever:IsNull() and lever:MsgIsUsedByHero()) do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end

        if cellDoor and not cellDoor:IsNull() and cellDoor:IsAlive() then
            quest:OpenDoor(cellDoor)
        end
        quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_PRISON_ESCAPE_OBJECTIVE_06", "GraveyardCircle", "")
        quest:MiniMapSetMarkerGraphic(me, "HUD_ORB_GREEN_SMALL")
        S.MotherFound = true
        me:ReleaseControl()
    end

    local hero = quest:GetHero()
    quest:EntitySetDeedReactionsEnabled(me, false)
    quest:EntitySetOpinionReactionsEnabled(me, false)
    quest:EntitySetWillBeUsingNarrator(me, "SCARLET_ROBE")
    if hero and not hero:IsNull() then
        quest:EntityFollowThing(me, hero, 3.0, true)
        quest:SetEntityAsRegionFollowing(hero, me, true)
    end
    quest:OverrideMusic(MUSIC_SET_DANGER, false, false)

    local speechTimer = quest:RegisterTimer()
    quest:SetTimer(speechTimer, 0)

    while true do
        hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if me:IsTalkedToByHero() then
                if not SpeakWait(quest, me, hero, "TEXT_QST_055_MOTHER_LETS_GO") then
                    quest:DeregisterTimer(speechTimer)
                    return
                end
            end

            if S.HitByHero(me) then
                if not SpeakWait(quest, me, hero, "TEXT_QST_055_MOTHER_ON_HIT") then
                    quest:DeregisterTimer(speechTimer)
                    return
                end
                if not quest:NewScriptFrame(me) then
                    quest:DeregisterTimer(speechTimer)
                    return
                end
            elseif quest:GetTimer(speechTimer) == 0 then
                local line = nil
                if me:MsgIsHitBy("") then
                    line = "TEXT_QST_055_MOTHER_HIT_BY_ENEMY"
                elseif quest:GetPlayerCreatureCombatMultiplierRunningNumHits() > 3 and math.random(0, 99) == 0 then
                    line = "TEXT_QST_055_MOTHER_FIGHTING_COMPLIMENT"
                elseif quest:IsPlayerCreatureFlourishEnabled() and math.random(0, 199) == 0 then
                    line = "TEXT_QST_055_MOTHER_USE_FLOURISH"
                elseif math.random(0, 399) == 0 then
                    line = "TEXT_QST_055_MOTHER_NOT_FAR_NOW"
                end

                if line then
                    local cid = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(cid, hero)
                    quest:AddLineToConversation(cid, line, me, hero, false)
                    quest:SetTimer(speechTimer, 15)
                end
            end
        end

        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(speechTimer)
            return
        end
    end
end
