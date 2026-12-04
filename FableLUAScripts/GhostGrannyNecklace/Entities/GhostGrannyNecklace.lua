-- GhostGrannyNecklace.lua (Entity)
-- Entity script for GhostGrannyNecklace in V_GhostGrannyNecklace
-- Port of NScript::CV_GhostGrannyNecklaceScript::CGhostGrannyNecklace

local SCRIPT_AI_PRIORITY_MEDIUM  = 2 -- SCRIPT_AI_PRIORITY_NORMAL
local SCRIPT_AI_PRIORITY_HIGHEST = 5

-- Constants from main.def
local GGN_GHOST_CLUE_TIME     = 10
local GGN_GHOST_TALK_DISTANCE = 8.0

local BrainState = 1

local function distanceBetween(a, b)
    if not a or not b then return math.huge end
    local p1 = a:GetPos()
    local p2 = b:GetPos()
    if not p1 or not p2 or not p1.x or not p2.x then return math.huge end
    local dx = p1.x - p2.x
    local dy = p1.y - p2.y
    local dz = p1.z - p2.z
    return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local function reacquire(quest, me, priority)
    me:ReleaseControl()
    while not me:AcquireControl(priority) do
        if not quest:NewScriptFrame() or not me:IsAlive() then
            return false
        end
    end
    return true
end

function Init(quest, me)
    BrainState = 1
end

function OnPersist(quest, me, context)
    BrainState = quest:PersistTransferInt(context, "BrainState", BrainState or 1)
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    quest:EntitySetAllStategroupsEnabled(me, false)
    quest:EntitySetTargetable(me, false)

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_MEDIUM) do
        if not quest:NewScriptFrame() or not me:IsAlive() then
            return
        end
    end

    local clueTimer  = quest:RegisterTimer()
    local introTimer = quest:RegisterTimer()
    local hasInfoSet = false

    local function cleanup()
        quest:DeregisterTimer(introTimer)
        quest:DeregisterTimer(clueTimer)
    end

    if BrainState == 1 then
        while BrainState == 1 do
            if not quest:NewScriptFrame() or not me:IsAlive() then
                cleanup()
                return
            end

            if not hasInfoSet and quest:GetStateBool("QuestCardGiven") then
                quest:SetThingHasInformation(me, false, false, false)
                hasInfoSet = true
            end

            local hero = quest:GetHero()
            if hero and not hero:IsNull()
                and distanceBetween(me, hero) < GGN_GHOST_TALK_DISTANCE
                and (quest:GetTimer(introTimer) or 0) <= 0
                and quest:GetStateBool("QuestCardGiven") then
                if not reacquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then
                    cleanup()
                    return
                end

                quest:FixMovieSequenceCamera(true)
                quest:PlayCutscene("CS_GHOSTGRANNY_GRANNY", { HERO = hero, GRAN = me })
                quest:FixMovieSequenceCamera(false)

                quest:SetStateBool("HeroKnowsAboutNecklace", true)

                local activeQuest = quest:GetActiveQuestName()
                if activeQuest == "" then activeQuest = "V_GhostGrannyNecklace" end
                quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_GHOST_GRANNY_NECKLACE_OBJECTIVE_02", "GreatwoodLake", "")

                BrainState = 3
                if not reacquire(quest, me, SCRIPT_AI_PRIORITY_MEDIUM) then
                    cleanup()
                    return
                end
                quest:SetTimer(introTimer, GGN_GHOST_CLUE_TIME)
                break
            end
        end
    end

    if BrainState == 3 then
        while BrainState == 3 do
            if not quest:NewScriptFrame() or not me:IsAlive() then
                cleanup()
                return
            end

            local hero = quest:GetHero()
            if (quest:GetTimer(clueTimer) or 0) <= 0 and hero and not hero:IsNull() and distanceBetween(me, hero) < GGN_GHOST_TALK_DISTANCE then
                if not reacquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then
                    cleanup()
                    return
                end
                local convoId = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(convoId, hero)
                quest:AddLineToConversation(convoId, "TEXT_QST_026_GHOST_CLUE", me, hero, false)
                while quest:IsConversationActive(convoId) do
                    if not quest:NewScriptFrame() or not me:IsAlive() then
                        cleanup()
                        return
                    end
                end
                quest:SetTimer(clueTimer, GGN_GHOST_CLUE_TIME)
                if not reacquire(quest, me, SCRIPT_AI_PRIORITY_MEDIUM) then
                    cleanup()
                    return
                end
            end

            if quest:GetStateBool("NecklaceReturned") then
                BrainState = 5
                break
            end
            if quest:GetStateBool("BanditKilled") then
                BrainState = 4
                break
            end

            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") and hero and not hero:IsNull() then
                if not reacquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then
                    cleanup()
                    return
                end
                local convoId = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(convoId, hero)
                quest:AddLineToConversation(convoId, "TEXT_QST_026_GHOST_INTRO_BRIEF_REPRISE_01", me, hero, false)
                while quest:IsConversationActive(convoId) do
                    if not quest:NewScriptFrame() or not me:IsAlive() then
                        cleanup()
                        return
                    end
                end
                quest:SetTimer(introTimer, GGN_GHOST_CLUE_TIME)
                if not reacquire(quest, me, SCRIPT_AI_PRIORITY_MEDIUM) then
                    cleanup()
                    return
                end
            end
        end
    end

    if BrainState == 4 then
        while BrainState == 4 do
            if not quest:NewScriptFrame() or not me:IsAlive() then
                cleanup()
                return
            end

            if quest:GetStateBool("NecklaceReturned") then
                BrainState = 5
                break
            end

            local hero = quest:GetHero()
            if (quest:GetTimer(introTimer) or 0) <= 0 and hero and not hero:IsNull() and distanceBetween(me, hero) < GGN_GHOST_TALK_DISTANCE then
                if not reacquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then
                    cleanup()
                    return
                end
                local convoId = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(convoId, hero)
                quest:AddLineToConversation(convoId, "TEXT_QST_026_GHOST_NOT_RETURNED_NECKLACE_10", me, hero, false)
                quest:AddLineToConversation(convoId, "TEXT_QST_026_GHOST_NOT_RETURNED_NECKLACE_20", me, hero, false)
                while quest:IsConversationActive(convoId) do
                    if not quest:NewScriptFrame() or not me:IsAlive() then
                        cleanup()
                        return
                    end
                end
                if not reacquire(quest, me, SCRIPT_AI_PRIORITY_MEDIUM) then
                    cleanup()
                    return
                end
                quest:SetTimer(introTimer, GGN_GHOST_CLUE_TIME)
            end
        end
    end

    if BrainState == 5 then
        while BrainState == 5 do
            if not quest:NewScriptFrame() or not me:IsAlive() then
                cleanup()
                return
            end

            local hero = quest:GetHero()
            if hero and not hero:IsNull()
                and distanceBetween(me, hero) < GGN_GHOST_TALK_DISTANCE
                and not quest:GetStateBool("GhostToRest") then
                quest:SetStateBool("GhostToRest", true)
                if not reacquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then
                    cleanup()
                    return
                end

                local convoId = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(convoId, hero)
                local baseKey = quest:GetValidTextEntryNameWithAttitude(me, "TEXT_QST_026_GHOST_FAREWELL")
                if not baseKey or baseKey == "" then
                    baseKey = "TEXT_QST_026_GHOST_FAREWELL"
                end
                quest:AddLineToConversation(convoId, baseKey .. "_10", me, hero, false)
                quest:AddLineToConversation(convoId, baseKey .. "_20", me, hero, false)
                quest:AddLineToConversation(convoId, baseKey .. "_30", me, hero, false)

                while quest:IsConversationActive(convoId) do
                    if not quest:NewScriptFrame() or not me:IsAlive() then
                        cleanup()
                        return
                    end
                end

                if not reacquire(quest, me, SCRIPT_AI_PRIORITY_MEDIUM) then
                    cleanup()
                    return
                end

                local pos = me:GetPos()
                if pos and pos.x then
                    quest:CreateEffectAtPos("Ghost_Appear_01", pos, 0.0, false, false)
                end
                quest:FadeOutAndKillEntity(me, true, 2.0, true)

                while quest:NewScriptFrame() and me:IsAlive() do
                end
                break
            end
        end
    end

    cleanup()
end
