-- HKC_VillagerScreamer.lua
-- Entity script for HKC_VillagerScreamer in Q_WizardBattle
-- Ported from NScript::CQ_WizardBattleScript::CHKC_VillagerScreamer

local SCRIPT_AI_PRIORITY_LOW     = 2
local SCRIPT_AI_PRIORITY_MEDIUM  = 3
local SCRIPT_AI_PRIORITY_HIGHEST = 5
local GROUP_SELECT_NONE          = 0

local CurrentAlpha = 0

function Init(quest, me)
    CurrentAlpha = 0
end

function Main(quest, me)
    local S = WizardBattleState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_MEDIUM) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:SetThingHasInformation(me, false, true, false)

    while not S.VillagersTurnOnHero do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            me:ReleaseControl()
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end

            quest:StartMovieSequence("")
            quest:PauseAllNonScriptedEntities(true)

            local hero = quest:GetHero()
            if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
                me:Speak(hero, "TEXT_QST_075_VILLAGER_HINT", GROUP_SELECT_NONE, false, true, false)
                while me:IsPerformingScriptTask() do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then
                        me:ReleaseControl()
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        return
                    end
                end
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            me:ReleaseControl()

            while not me:AcquireControl(SCRIPT_AI_PRIORITY_LOW) do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end
        end
    end

    me:ReleaseControl()

    if not S.MazeDefeated then
        local screamer = quest:CreateCreature("CREATURE_SCREAMER_01", me:GetPos(), "SpawnedScreamer", true)
        local hero = quest:GetHero()
        if screamer and not screamer:IsNull() and hero and not hero:IsNull() then
            quest:GiveThingBestEnemyTarget(screamer, hero)
        end
        quest:RemoveThing(me, false, true)
    end
end
