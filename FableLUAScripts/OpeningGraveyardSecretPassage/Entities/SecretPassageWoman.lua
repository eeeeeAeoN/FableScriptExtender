-- SecretPassageWoman.lua
-- Entity script for SecretPassageWoman in Q_OpeningGraveyardSecretPassage
-- Ported from NScript::CQ_OpeningGraveyardSecretPassageScript::CSecretPassageWoman

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local GROUP_SELECT_NONE          = 0
local ENTITY_MOVE_WALK           = 0
local ENTITY_MOVE_RUN            = 1

local SaidIntro = false

function Init(quest, me)
    SaidIntro = false
end

function OnTerminated(quest, me)
    OpeningGraveyardSecretPassageState.RecordFriendlyKilled(quest, me)
end

local function FleeAndFade(quest, me, escapeMarker, lineKey)
    quest:SetCreatureBrain(me, "BRAIN_GOOD_VILLAGER_BASE")
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        local cid = quest:AddNewConversation(me, false, false)
        quest:AddPersonToConversation(cid, hero)
        quest:AddLineToConversation(cid, lineKey, me, hero, false)
    end
    if escapeMarker and not escapeMarker:IsNull() and escapeMarker:IsAlive() then
        me:MoveToPosition(escapeMarker:GetPos(), 3.0, ENTITY_MOVE_RUN, false, true)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end
    end
    me:FadeOutAndKillEntity(true, 1.0, true)
    me:ReleaseControl()
end

function Main(quest, me)
    local S = OpeningGraveyardSecretPassageState
    if not me:IsAlive() then return end

    quest:SetCreatureBrain(me, "BRAIN_PASSIVE_OVERRIDE")
    quest:SetWanderCentrePoint(me, me:GetHomePos())
    quest:SetWanderMinDistance(me, 0.0)
    quest:SetWanderMaxDistance(me, 4.0)
    quest:SetScriptingStateGroup(me, 4)

    local escapeMarker = quest:GetThingWithScriptName("GraveFriendLeavingMarker")
    local talked = false

    while not S.GravekeeperIntroduced and not talked do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if me:IsTalkedToByHero() then
                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
                end
                quest:StartMovieSequence("")
                quest:PauseAllNonScriptedEntities(true)
                if quest:GetHealth(me) > 0.0 then
                    me:Speak(hero, "TEXT_QST_049_GATEWOMAN_ASIDE", GROUP_SELECT_NONE, false, true, false)
                    while me:IsPerformingScriptTask() do
                        if not me:IsAlive() or not quest:NewScriptFrame(me) then break end
                    end
                end
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                me:ReleaseControl()
                talked = true
                break
            elseif S.HitByHero(me) then
                S.VisitorsAttacked = true
                FleeAndFade(quest, me, escapeMarker, "TEXT_QST_049_GATEWOMAN_PRE_DOOR_ATTACKED")
                return
            elseif S.VisitorsAttacked then
                FleeAndFade(quest, me, escapeMarker, "TEXT_QST_049_GATEWOMAN_PRE_DOOR_RUN_AWAY")
                return
            end
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    if not escapeMarker or escapeMarker:IsNull() or not escapeMarker:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
    me:MoveToPosition(escapeMarker:GetPos(), 3.0, ENTITY_MOVE_WALK, false, true)

    local walkChat = false
    while me:IsPerformingScriptTask() do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if me:IsTalkedToByHero() then
                me:ClearCommands()
                local line = walkChat and "TEXT_QST_049_GATEWOMAN_ASIDE_LEAVING_SECOND" or "TEXT_QST_049_GATEWOMAN_ASIDE_LEAVING_FIRST"
                walkChat = true
                quest:StartMovieSequence("")
                quest:PauseAllNonScriptedEntities(true)
                if quest:GetHealth(me) > 0.0 then
                    me:Speak(hero, line, GROUP_SELECT_NONE, false, true, false)
                    while me:IsPerformingScriptTask() do
                        if not me:IsAlive() or not quest:NewScriptFrame(me) then break end
                    end
                end
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                me:MoveToPosition(escapeMarker:GetPos(), 3.0, ENTITY_MOVE_WALK, false, true)
            elseif S.HitByHero(me) then
                S.VisitorsAttacked = true
                FleeAndFade(quest, me, escapeMarker, "TEXT_QST_049_GATEWOMAN_PRE_DOOR_ATTACKED")
                return
            elseif S.VisitorsAttacked then
                FleeAndFade(quest, me, escapeMarker, "TEXT_QST_049_GATEWOMAN_PRE_DOOR_RUN_AWAY")
                return
            end
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    me:FadeOutAndKillEntity(true, 1.0, true)
    me:ReleaseControl()
end
