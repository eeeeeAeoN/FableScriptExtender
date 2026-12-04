-- SecretPassageKeeperFriend.lua
-- Entity script for SecretPassageKeeperFriend in Q_OpeningGraveyardSecretPassage
-- Ported from NScript::CQ_OpeningGraveyardSecretPassageScript::CSecretPassageKeeperFriend

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local GROUP_SELECT_NONE          = 0
local ENTITY_MOVE_WALK           = 0
local ENTITY_MOVE_RUN            = 1

local TALK_LINES = {
    [0] = { "TEXT_QST_049_GRAVEFRIEND_GET_OFF",             1 },
    [1] = { "TEXT_QST_049_GRAVEFRIEND_GET_OFF_AGAIN",       2 },
    [2] = { "TEXT_QST_049_GRAVEFRIEND_GET_OFF_SHOUT",       3 },
    [3] = { "TEXT_QST_049_GRAVEFRIEND_GET_OFF_SHOUT_AGAIN", 2 },
}

function OnTerminated(quest, me)
    OpeningGraveyardSecretPassageState.RecordFriendlyKilled(quest, me)
end

function Main(quest, me)
    local S = OpeningGraveyardSecretPassageState
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
    quest:EntitySetAsKillable(me, false, true)
    quest:EntitySetTargetable(me, false)
    quest:EntitySetAsDamageable(me, false)

    while not S.GravekeeperCutsceneStart do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    quest:EntitySetAsKillable(me, true, true)
    quest:EntitySetTargetable(me, true)
    quest:EntitySetAsDamageable(me, true)
    me:ReleaseControl()

    while not S.GravekeeperIntroduced do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local escapeMarker = quest:GetThingWithScriptName("GraveFriendLeavingMarker")
    if not escapeMarker or escapeMarker:IsNull() or not escapeMarker:IsAlive() then
        me:ReleaseControl()
        return
    end

    me:MoveToPosition(escapeMarker:GetPos(), 3.0, ENTITY_MOVE_WALK, false, true)
    local talkState = 0
    local beenHit   = false

    while quest:IsDistanceBetweenThingsOver(me, escapeMarker, 3.0) and not beenHit do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if S.HitByHero(me) then
                beenHit = true
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, "TEXT_QST_049_GRAVEFRIEND_ATTACKED", me, hero, false)
                me:ClearCommands()
                me:MoveToPosition(escapeMarker:GetPos(), 2.0, ENTITY_MOVE_RUN, false, true)
            elseif me:IsTalkedToByHero() then
                me:ClearCommands()
                local entry = TALK_LINES[talkState] or TALK_LINES[3]
                talkState = entry[2]
                quest:StartMovieSequence("")
                quest:PauseAllNonScriptedEntities(true)
                if quest:GetHealth(me) > 0.0 then
                    me:Speak(hero, entry[1], GROUP_SELECT_NONE, false, true, false)
                    while me:IsPerformingScriptTask() do
                        if not me:IsAlive() or not quest:NewScriptFrame(me) then break end
                    end
                end
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                me:MoveToPosition(escapeMarker:GetPos(), 3.0, ENTITY_MOVE_WALK, false, true)
            end
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    while me:IsPerformingScriptTask() do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    me:FadeOutAndKillEntity(true, 1.0, true)
    me:ReleaseControl()
end
