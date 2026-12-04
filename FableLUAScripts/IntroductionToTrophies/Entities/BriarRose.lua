-- BriarRose.lua
-- Entity script for BriarRose in V_IntroductionToTrophies
-- Port of NScript::CV_IntroductionToTrophiesScript::CBriarRose

local SCRIPT_AI_PRIORITY_HIGHEST = 5

local GROUP_SELECT_NONE             = 0
local GROUP_SELECT_RANDOM_NO_REPEAT = 2

local BRIAR_ROSE_OPINION_LOUD   = 0
local BRIAR_ROSE_OPINION_MEDIUM = 1
local BRIAR_ROSE_OPINION_QUIET  = 2

local OPINION_DEED_TYPE_SHOW_TROPHY_GOOD = 56 -- 0x38

-- Constants from main.def
local TROPHIES_OPINION_DEED_TIMER          = 10
local TROPHIES_BRIAR_PROXIMITY_NEAR        = 2.0
local TROPHIES_BRIAR_PROXIMITY_FAR         = 5.0
local TROPHIES_BRIAR_ANIM_TIME             = 10
local TROPHIES_BRIAR_ANIM_TIME_VAR         = 10
local TROPHIES_HIT_COUNT_FOR_BRIAR_ATTACK  = 0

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

local function reacquireHighest(quest, me)
    me:ReleaseControl()
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() or not me:IsAlive() then
            return false
        end
    end
    return true
end

local function waitWhilePerforming(quest, me)
    while me:IsPerformingScriptTask() do
        if not quest:NewScriptFrame() or not me:IsAlive() then
            return false
        end
    end
    return true
end

local function startWatcherApproachLine(quest, hero, textKey)
    local villager = quest:GetRandomThingWithScriptName("TrophiesIntroWatcher")
    if villager and not villager:IsNull() and quest:IsAlive(villager) then
        local convoId = quest:AddNewConversation(villager, false, false)
        quest:AddPersonToConversation(convoId, hero)
        quest:AddLineToConversation(convoId, textKey, villager, hero, false)
    end
end

function Init(quest, me)
    quest:CreateThread("WatchForAttack")
    quest:SetThingHasInformation(me, false, true, false)
    quest:EntitySheatheWeapons(me, false)

    -- EntitySetAsOpinionSourceByString takes std::shared_ptr<CScriptThing>, not raw CScriptThing*
    local briarShared = quest:GetThingWithScriptName("BriarRose")
    if briarShared and not briarShared:IsNull() then
        quest:EntitySetAsOpinionSourceByString(briarShared, "OPINION_SOURCE_BRIAR_ROSE_LOUD")
    end

    quest:EntitySetAsKillable(me, false, true)
    quest:SetIsPushableByHero(me, false)
    quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_VIGNETTE")
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    local deedTimer       = quest:RegisterTimer()
    local standStillTimer = quest:RegisterTimer()
    local animTimer       = quest:RegisterTimer()
    quest:SetTimer(animTimer, 0)
    quest:SetTimer(deedTimer, TROPHIES_OPINION_DEED_TIMER)

    local function cleanup()
        quest:DeregisterTimer(animTimer)
        quest:DeregisterTimer(standStillTimer)
        quest:DeregisterTimer(deedTimer)
    end

    local lookAtMe = quest:GetThingWithScriptName("M_TrophiesLookAtMe")
    if lookAtMe and not lookAtMe:IsNull() and quest:IsAlive(lookAtMe) then
        quest:EntitySetFacingAngleTowardsThing(me, lookAtMe, false)
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() or not me:IsAlive() then
            cleanup()
            return
        end
    end

    while me:IsAlive() do
        local briarShared = quest:GetThingWithScriptName("BriarRose")

        local opinionCurrent  = quest:GetStateInt("OpinionCurrent") or BRIAR_ROSE_OPINION_LOUD
        local opinionRequired = quest:GetStateInt("OpinionRequired") or BRIAR_ROSE_OPINION_LOUD
        if opinionCurrent ~= opinionRequired and briarShared and not briarShared:IsNull() then
            if opinionRequired == BRIAR_ROSE_OPINION_LOUD then
                quest:EntitySetAsOpinionSourceByString(briarShared, "OPINION_SOURCE_BRIAR_ROSE_LOUD")
                quest:SetStateInt("OpinionCurrent", BRIAR_ROSE_OPINION_LOUD)
            elseif opinionRequired == BRIAR_ROSE_OPINION_MEDIUM then
                quest:EntitySetAsOpinionSourceByString(briarShared, "OPINION_SOURCE_BRIAR_ROSE_MEDIUM")
                quest:SetStateInt("OpinionCurrent", BRIAR_ROSE_OPINION_MEDIUM)
            elseif opinionRequired == BRIAR_ROSE_OPINION_QUIET then
                quest:EntitySetAsOpinionSourceByString(briarShared, "OPINION_SOURCE_BRIAR_ROSE_QUIET")
                quest:SetStateInt("OpinionCurrent", BRIAR_ROSE_OPINION_QUIET)
            end
        end

        if (quest:GetStateInt("HitByHeroCount") or 0) > TROPHIES_HIT_COUNT_FOR_BRIAR_ATTACK
            and quest:GetStateBool("AttackSpeechComplete")
            and not quest:GetStateBool("HitWarningComplete") then
            if not reacquireHighest(quest, me) then
                cleanup()
                return
            end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if (quest:GetHealth(me) or 0.0) > 0.0 then
                local hero = quest:GetHero()
                if hero and not hero:IsNull() then
                    me:Speak(hero, "TEXT_QST_038_BRIAR_WARNING", GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false)
                    if not waitWhilePerforming(quest, me) then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        cleanup()
                        return
                    end
                end
            end

            quest:SetStateBool("HitWarningComplete", true)
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end

        if (quest:GetTimer(animTimer) or 0) <= 0 then
            me:ClearCommands_NonBlocking()
            if lookAtMe and not lookAtMe:IsNull() and quest:IsAlive(lookAtMe) then
                quest:EntitySetFacingAngleTowardsThing(me, lookAtMe, false)
            end
            if not waitWhilePerforming(quest, me) then
                cleanup()
                return
            end

            local choice = math.random(0, 7)
            if choice == 0 then
                me:PlayAnimation_NonBlocking("ST_IDLE", false, false, false)
            elseif choice == 1 then
                me:PlayAnimation_NonBlocking("ST_IDLE_SUBTLE", false, false, false)
            elseif choice == 2 then
                me:PlayAnimation_NonBlocking("SCRIPT_TALK_IDLE_01", false, false, false)
            elseif choice == 3 then
                me:PlayAnimation_NonBlocking("SCRIPT_TALK_IDLE_02", false, false, false)
            elseif choice == 4 then
                me:PlayAnimation_NonBlocking("SCRIPT_TALK_IDLE_03", false, false, false)
            elseif choice == 6 then
                me:PlayAnimation_NonBlocking("SCRIPT_LISTEN_BASE_IN", false, false, false)
                if not waitWhilePerforming(quest, me) then cleanup() return end
                me:PlayLoopingAnimation_NonBlocking("SCRIPT_LISTEN_BASE_LOOP", 1, false, false)
                if not waitWhilePerforming(quest, me) then cleanup() return end
                me:PlayAnimation_NonBlocking("SCRIPT_LISTEN_BASE_OUT", false, true, false)
            elseif choice == 7 then
                me:PlayAnimation_NonBlocking("SCRIPT_FOLD_ARMS_IN", false, false, false)
                if not waitWhilePerforming(quest, me) then cleanup() return end
                me:PlayLoopingAnimation_NonBlocking("SCRIPT_FOLD_ARMS_LOOP", 1, false, false)
                if not waitWhilePerforming(quest, me) then cleanup() return end
                me:PlayAnimation_NonBlocking("SCRIPT_FOLD_ARMS_OUT", false, true, false)
            end

            quest:SetTimer(animTimer, TROPHIES_BRIAR_ANIM_TIME + math.random(0, TROPHIES_BRIAR_ANIM_TIME_VAR - 1))
        end

        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsAlive(hero) and quest:GetStateBool("InsideTavern") then
            local dist = distanceBetween(me, hero)
            if not quest:GetStateBool("DoneApproachMessage1") and dist < TROPHIES_BRIAR_PROXIMITY_FAR then
                startWatcherApproachLine(quest, hero, "TEXT_QST_038_BRIAR_APPROACH_01")
                quest:SetStateBool("DoneApproachMessage1", true)
            end
            if not quest:GetStateBool("DoneApproachMessage2") and dist < TROPHIES_BRIAR_PROXIMITY_NEAR then
                startWatcherApproachLine(quest, hero, "TEXT_QST_038_BRIAR_APPROACH_02")
                quest:SetStateBool("DoneApproachMessage2", true)
            end
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            me:ClearCommands_NonBlocking()
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if not waitWhilePerforming(quest, me) then
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                cleanup()
                return
            end

            local talkHero = quest:GetHero()
            if quest:GetStateBool("AttackedByHero") and quest:GetStateBool("AttackSpeechComplete") then
                if not reacquireHighest(quest, me) then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    cleanup()
                    return
                end
                if (quest:GetHealth(me) or 0.0) > 0.0 and talkHero and not talkHero:IsNull() then
                    me:Speak(talkHero, "TEXT_QST_038_BRIAR_SNIFFY", GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false)
                    if not waitWhilePerforming(quest, me) then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        cleanup()
                        return
                    end
                end
            elseif not quest:GetStateBool("DoneBriarIntroSpeech") then
                quest:SetStateBool("CutsceneStarted", true)
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                me:ReleaseControl()
                quest:PlayCutscene("CS_TROPHIES_INTRO", { ROSE = me, HERO = talkHero }, {}, {}, true)
                quest:SetStateBool("CutsceneStarted", false)
                quest:SetStateBool("DoneBriarIntroSpeech", true)
                if not reacquireHighest(quest, me) then
                    cleanup()
                    return
                end
            elseif not quest:GetStateBool("DoneBriarTrophySpeech") then
                quest:SetStateBool("CutsceneStarted", true)
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                me:ReleaseControl()
                quest:PlayCutscene("CS_TROPHIES_TROPHY", { ROSE = me, HERO = talkHero }, {}, {}, true)
                quest:SetStateBool("CutsceneStarted", false)
                quest:SetStateBool("DoneBriarTrophySpeech", true)
                quest:ClearThingHasInformation(me)
                quest:MiniMapRemoveMarker(me)
                if not reacquireHighest(quest, me) then
                    cleanup()
                    return
                end
            else
                if not reacquireHighest(quest, me) then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    cleanup()
                    return
                end
                if (quest:GetHealth(me) or 0.0) > 0.0 and talkHero and not talkHero:IsNull() then
                    me:Speak(talkHero, "TEXT_QST_038_BRIAR_BLATHER", GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false)
                    if not waitWhilePerforming(quest, me) then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        cleanup()
                        return
                    end
                end
            end

            if quest:IsInMovieSequence() then
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            end
        elseif quest:GetStateBool("AttackedByHero") and not quest:GetStateBool("AttackSpeechComplete") then
            quest:ClearThingHasInformation(me)
            if not reacquireHighest(quest, me) then
                cleanup()
                return
            end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if (quest:GetHealth(me) or 0.0) > 0.0 then
                local talkHero = quest:GetHero()
                if talkHero and not talkHero:IsNull() then
                    me:Speak(talkHero, "TEXT_QST_038_BRIAR_ATTACK", GROUP_SELECT_NONE, false, true, false)
                    if not waitWhilePerforming(quest, me) then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        cleanup()
                        return
                    end
                end
            end

            quest:SetStateBool("AttackSpeechComplete", true)
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end

        if (quest:GetTimer(deedTimer) or 0) <= 0 then
            if briarShared and not briarShared:IsNull() then
                quest:EntityPostOpinionDeedToAll(briarShared, OPINION_DEED_TYPE_SHOW_TROPHY_GOOD)
            end
            quest:SetTimer(deedTimer, TROPHIES_OPINION_DEED_TIMER)
        end

        if not quest:NewScriptFrame() then
            cleanup()
            return
        end
    end

    cleanup()
end
