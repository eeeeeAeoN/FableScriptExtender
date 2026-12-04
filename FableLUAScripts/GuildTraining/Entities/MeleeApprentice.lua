-- MeleeApprentice.lua
-- Entity script for Quest GuildTraining (CQ_GuildTrainingScript::CMeleeApprentice)

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_RUN = 1

function Init(quest, me)
    quest:SetStateBool("MeleeApprentice_WaitingForFight", true)
    quest:SetStateBool("MeleeApprentice_WillWoodsChatDone", false)
end

function Main(quest, me)
    if not me or not me:IsAlive() then return end

    local hero = quest:GetHero()

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame(me) then return end
    end

    quest:EntitySheatheWeapons(me, false)
    quest:EntitySetInFaction(me, "FACTION_HERO")
    quest:EntitySetAllowBossPhaseChanges(me, false)

    local meleeMarker = quest:GetThingWithScriptName("MeleeApprenticeMarker")
    local willWoodsChatDone = false

    while not quest:IsActiveThreadTerminating() do
        if quest:GetMasterGameState("MeleeApprenticeNeededForCutscene") then
            me:ReleaseControl()
            while quest:GetMasterGameState("MeleeApprenticeNeededForCutscene") do
                if not quest:NewScriptFrame(me) then return end
            end
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame(me) then return end
            end
        end

        if quest:GetStateBool("StartedMeleeTesting") then
            me:ReleaseControl()
            while quest:GetStateBool("StartedMeleeTesting") do
                if not quest:NewScriptFrame(me) then return end
            end
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame(me) then return end
            end
        end

        quest:EntitySheatheWeapons(me, false)

        if not quest:IsQuestActive("Q_GuildTrainingWoodsWill") then
            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                local line = "TEXT_QST_028_WHISPER_MELEE_MOAN"
                if quest:IsQuestActive("Q_GuildTrainingSkill") then
                    line = "TEXT_QST_028_TEEN_WHISPER_SKILL_MOAN"
                elseif quest:IsQuestActive("Q_GuildTrainingWill") then
                    line = "TEXT_QST_028_TEEN_WHISPER_WILL_MOAN"
                elseif quest:IsQuestActive("Q_GuildTrainingDeparture")
                    or quest:IsQuestActive("Q_GuildTrainingWoodsDeparture") then
                    line = "TEXT_QST_028_WHISPER_END_MOAN"
                end

                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                if (quest:GetHealth(me) or 0) > 0 then
                    me:Speak(hero, line, 0)
                end
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()

                if meleeMarker then
                    me:MoveToPosition_NonBlocking(meleeMarker:GetPos(), 3.0, ENTITY_MOVE_RUN)
                end
            end

            if meleeMarker
                and quest:IsDistanceBetweenThingsOver(me, meleeMarker, 4.0)
                and not me:IsPerformingScriptTask() then
                me:MoveToPosition_NonBlocking(meleeMarker:GetPos(), 3.0, ENTITY_MOVE_RUN)
            end
        else
            if willWoodsChatDone then
                if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                    quest:StartMovieSequence()
                    quest:PauseAllNonScriptedEntities(true)
                    if (quest:GetHealth(me) or 0) > 0 then
                        me:Speak(hero, "TEXT_QST_028_WHISPER_SCORPION_WOODS", 0)
                    end
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()

                    local walkMarker = quest:GetThingWithScriptName("MK_GTM_WD_HEROWALK")
                    if walkMarker then
                        me:MoveToPosition_NonBlocking(walkMarker:GetPos(), 3.0, ENTITY_MOVE_RUN)
                    end
                end
            else
                local walkMarker = quest:GetThingWithScriptName("MK_GTM_WD_HEROWALK")
                if walkMarker then
                    me:MoveToPosition_NonBlocking(walkMarker:GetPos(), 3.0, ENTITY_MOVE_RUN)
                end
                willWoodsChatDone = true
            end
        end

        if not quest:NewScriptFrame(me) then return end
    end
end
