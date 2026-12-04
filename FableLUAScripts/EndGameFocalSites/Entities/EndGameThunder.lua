-- EndGameThunder.lua
-- Entity script for EndGameThunder in Q_EndGameFocalSites
-- Ported from NScript::CQ_EndGameFocalSitesScript::CEndGameThunder

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_RUN            = 1

local function CheckFriendlyFire(quest, me)
    if EndGameFocalSitesState.HitByHero(me) then
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            quest:EntitySetThingAsAllyOfThing(me, hero)
            quest:EntitySetThingAsAllyOfThing(hero, me)
        end
    end
end

function Main(quest, me)
    local S = EndGameFocalSitesState
    if not me:IsAlive() then return end

    quest:EntitySetAsDamageable(me, false)
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetInFaction(me, "FACTION_VILLAGERS")
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)

    if not S.JackLeaves then
        while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
        end

        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            me:MoveToPosition(hero:GetPos(), 2.0, ENTITY_MOVE_RUN)
            while quest:IsDistanceBetweenThingsOver(hero, me, 4.0) do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    me:ReleaseControl()
                    return
                end
                hero = quest:GetHero()
                if not me:IsPerformingScriptTask() and hero and not hero:IsNull() then
                    me:MoveToPosition(hero:GetPos(), 2.0, ENTITY_MOVE_RUN)
                end
            end

            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            -- Retail checks WhisperKilledByHero or HeroMarriedLadyGrey (note inverted text keys in retail)
            local firstLine
            if quest:GetMasterGameState("WhisperKilledByHero")
               or quest:GetMasterGameState("HeroMarriedLadyGrey") then
                firstLine = "TEXT_QST_001_THUNDER_NOT_MARRIED_LADY_10"
            else
                firstLine = "TEXT_QST_001_THUNDER_MARRIED_LADY_10"
            end
            quest:AddLineToConversation(cid, firstLine, me, hero, false)
            quest:AddLineToConversation(cid, "TEXT_QST_001_THUNDER_CONVERSATION_FIRST_LINE", me, hero, false)
            quest:AddLineToConversation(cid, "TEXT_QST_001_THUNDER_CONVERSATION_SECOND_LINE", me, hero, false)
        end

        me:ReleaseControl()
    end

    while not S.JackLeaves do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end

        CheckFriendlyFire(quest, me)

        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsOver(hero, me, 8.0) then
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end

            me:MoveToPosition(hero:GetPos(), 2.0, ENTITY_MOVE_RUN)
            while true do
                hero = quest:GetHero()
                if not hero or hero:IsNull() or not quest:IsDistanceBetweenThingsOver(hero, me, 4.0) then
                    break
                end
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    me:ReleaseControl()
                    return
                end
                CheckFriendlyFire(quest, me)
                if S.JackLeaves then
                    me:ReleaseControl()
                    return
                end
                if not me:IsPerformingScriptTask() then
                    me:MoveToPosition(hero:GetPos(), 2.0, ENTITY_MOVE_RUN)
                end
            end

            me:ReleaseControl()
        end
    end
end
