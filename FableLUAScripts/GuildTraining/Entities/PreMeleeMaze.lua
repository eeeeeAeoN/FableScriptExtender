-- PreMeleeMaze.lua
-- Entity script for Quest GuildTraining (CQ_GuildTrainingScript::CPreMeleeMaze)

local HERO_ABILITY_HEAL_LIFE_SPELL = 14
local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_WALK = 0

function Init(quest, me)
end

function Main(quest, me)
    if not me or not me:IsAlive() then return end

    me:SetToKillOnLevelUnload(false)
    local hero = quest:GetHero()
    quest:EntitySetAsKillable(me, false, true)
    me:SetFriendsWithEverythingFlag(true)

    local targetMarker = quest:GetThingWithScriptName("PreMeleeMazeTargetMarker")

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame(me) then return end
    end

    while not quest:IsActiveThreadTerminating() do
        if quest:GetMasterGameState("GuildWarningOccuring") then
            me:ReleaseControl()
            while quest:GetMasterGameState("GuildWarningOccuring") do
                if not quest:NewScriptFrame(me) then return end
            end
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame(me) then return end
            end
        end

        if targetMarker
            and quest:IsDistanceBetweenThingsOver(me, targetMarker, 4.0)
            and not me:IsPerformingScriptTask() then
            me:MoveToPosition_NonBlocking(targetMarker:GetPos(), 3.0, ENTITY_MOVE_WALK)
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            me:ClearCommands()
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            if (quest:GetHealth(me) or 0) > 0 then
                me:Speak(hero, "TEXT_QST_028_MAZE_LEAVE_ME", 0)
            end
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end

        local wasHit = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

        if wasHit then
            me:ClearCommands()
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            if (quest:GetHealth(me) or 0) > 0 then
                me:Speak(hero, "TEXT_QST_028_MAZE_HIT", 0)
            end
            me:SetFriendsWithEverythingFlag(true)
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end

        if not quest:NewScriptFrame(me) then return end
    end
end
