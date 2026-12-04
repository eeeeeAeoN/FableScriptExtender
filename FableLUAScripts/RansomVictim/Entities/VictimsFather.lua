-- VictimsFather.lua
-- Entity script for VictimsFather in Q_RansomVictim
-- Ported from NScript::CQ_RansomVictimScript::CVictimsFather

local SCRIPT_AI_PRIORITY_HIGHEST    = 5
local GROUP_SELECT_NONE             = 0
local GROUP_SELECT_RANDOM_NO_REPEAT = 2

local RV_ACCEPTED_GOLD_REWARD   = 2500
local RV_ACCEPTED_RENOWN_REWARD = 400
local RV_KILLED_GUARD_GOLD      = 2200
local RV_HERO_GOOD_MORALITY     = 0.03
local RV_HERO_TELL_MORALITY     = 0.01

local IntroDone                = false
local ReactedToBodyguardsDeath = false

function OnPersist(quest, me, context)
    IntroDone                = quest:PersistTransferBool(context, "IntroDone", IntroDone)
    ReactedToBodyguardsDeath = quest:PersistTransferBool(context, "ReactedToBodyguardsDeath", ReactedToBodyguardsDeath)
end

function Init(quest, me)
    me:SetIsPushableByHero(false)
    quest:EntitySetOpinionReactionsEnabled(me, false)
    quest:EntitySetDeedReactionsEnabled(me, false)
end

local function HandleHit(quest, me, hero)
    local S = RansomVictimState
    quest:StartMovieSequence("")
    quest:PauseAllNonScriptedEntities(true)
    if quest:GetHealth(me) > 0.0 then
        me:Speak(hero, "TEXT_QST_B06_FATHER_ON_HIT", GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false)
        while me:IsPerformingScriptTask() do
            if not quest:NewScriptFrame(me) then
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                return false
            end
        end
    end
    quest:EntitySetThingAsAllyOfThing(me, hero)
    quest:EntitySetThingAsAllyOfThing(hero, me)
    S.HitChief = S.HitChief + 1
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    return true
end

function Main(quest, me)
    local S = RansomVictimState
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
    S.seh_Father = me

    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_OPTIONAL")
    quest:SetThingHasInformation(me, false, true, false)

    local overHereTimer = quest:RegisterTimer()
    local turningTimer  = quest:RegisterTimer()
    quest:SetTimer(overHereTimer, 0)
    quest:SetTimer(turningTimer, 0)

    local hero = quest:GetHero()

    -- Phase 1: Pre-Intro
    while not IntroDone do
        hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if quest:GetTimer(turningTimer) == 0 then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                quest:SetTimer(turningTimer, 1)
            end

            if quest:GetTimer(overHereTimer) == 0 and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0) then
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, "TEXT_QST_B06_FATHER_OVER_HERE", me, hero, false)
                quest:SetTimer(overHereTimer, 15)
            end

            if me:IsTalkedToByHero() then
                quest:StartMovieSequence("")
                quest:PauseAllNonScriptedEntities(true)
                S.PlayCutscene(quest, "CS_RANSOM_INTRO", "NULL")
                quest:GiveHeroGold(7500)

                if not S.QuestStartScreened then
                    local activeQuest = S.GetQuestName(quest)
                    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_RANSOM_VICTIM_B_OBJECTIVE_02", "WitchwoodCavern", "Witchwood1")
                    quest:KickOffQuestStartScreen(activeQuest, true, false)
                    S.QuestStartScreened = true
                end

                IntroDone = true
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                break
            end

            if S.HitByHero(me) then
                if not HandleHit(quest, me, hero) then
                    quest:DeregisterTimer(overHereTimer)
                    quest:DeregisterTimer(turningTimer)
                    me:ReleaseControl()
                    return
                end
            end
        end
        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(overHereTimer)
            quest:DeregisterTimer(turningTimer)
            me:ReleaseControl()
            return
        end
    end

    quest:DeregisterTimer(overHereTimer)
    quest:DeregisterTimer(turningTimer)

    quest:MiniMapRemoveMarker(me)
    if S.ExtraAssistanceGiven then
        quest:ClearThingHasInformation(me)
    end

    -- Phase 2: Pre-Rescue
    while not S.RescuedVictim do
        hero = quest:GetHero()
        local bodyguard = quest:GetThingWithScriptName("VictimsFatherGuard")
        local guardAlive = bodyguard and not bodyguard:IsNull() and bodyguard:IsAlive()

        if hero and not hero:IsNull() then
            if me:IsTalkedToByHero() then
                local activeQuest = S.GetQuestName(quest)
                if not S.ExtraAssistanceGiven and guardAlive and S.HitChief <= 2 then
                    quest:StartMovieSequence("")
                    quest:PauseAllNonScriptedEntities(true)

                    me:Speak(hero, "TEXT_QST_B06_FATHER_OFFER", GROUP_SELECT_NONE, false, true, false)
                    while me:IsPerformingScriptTask() do
                        if not quest:NewScriptFrame(me) then
                            quest:PauseAllNonScriptedEntities(false)
                            quest:EndMovieSequence()
                            me:ReleaseControl()
                            return
                        end
                    end

                    local answer = quest:GiveHeroYesNoQuestion(
                        "TEXT_QST_B06_CHIEF_ASKS_FOR_HELP",
                        "TEXT_OBJECT_HERO_ANSWER_YES",
                        "TEXT_OBJECT_HERO_ANSWER_NO",
                        ""
                    )
                    if answer < 0 or quest:IsActiveThreadTerminating() then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        me:ReleaseControl()
                        return
                    end

                    if answer == 1 then
                        S.ExtraAssistanceGiven = true
                        quest:ClearThingHasInformation(me)
                        quest:SetQuestGoldReward(activeQuest, RV_ACCEPTED_GOLD_REWARD)
                        quest:SetQuestRenownReward(activeQuest, RV_ACCEPTED_RENOWN_REWARD)
                        me:Speak(hero, "TEXT_QST_B06_FATHER_ACCEPTED_HELP_10", GROUP_SELECT_NONE, false, true, false)
                    else
                        me:Speak(hero, "TEXT_QST_B06_FATHER_NOT_ACCEPTED_HELP_10", GROUP_SELECT_NONE, false, true, false)
                    end
                    while me:IsPerformingScriptTask() do
                        if not quest:NewScriptFrame(me) then break end
                    end

                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                elseif S.ExtraAssistanceGiven or guardAlive then
                    quest:StartMovieSequence("")
                    quest:PauseAllNonScriptedEntities(true)
                    me:Speak(hero, "TEXT_QST_B06_FATHER_REMIND", GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false)
                    while me:IsPerformingScriptTask() do
                        if not quest:NewScriptFrame(me) then break end
                    end
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                else
                    quest:StartMovieSequence("")
                    quest:PauseAllNonScriptedEntities(true)
                    me:Speak(hero, "TEXT_QST_B06_FATHER_KILLED_BODYGUARD_TALK", GROUP_SELECT_NONE, false, true, false)
                    while me:IsPerformingScriptTask() do
                        if not quest:NewScriptFrame(me) then break end
                    end
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                end
            end

            if S.HitByHero(me) then
                if not HandleHit(quest, me, hero) then
                    me:ReleaseControl()
                    return
                end
            end

            if not ReactedToBodyguardsDeath and not guardAlive and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0) then
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, "TEXT_QST_B06_FATHER_KILLED_BODYGUARD_10", me, hero, false)
                quest:SetQuestGoldReward(S.GetQuestName(quest), RV_KILLED_GUARD_GOLD)
                ReactedToBodyguardsDeath = true
            end
        end

        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    -- Phase 3: Post-Rescue
    local chiefMarker = quest:GetThingWithScriptName("MK_RVG_CHIEF")
    if chiefMarker and not chiefMarker:IsNull() and chiefMarker:IsAlive() then
        quest:EntityTeleportToPosition(me, chiefMarker:GetPos(), 0.0, false)
    end
    quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_OPTIONAL")
    quest:SetThingHasInformation(me, false, true, false)

    while true do
        hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if me:IsTalkedToByHero() then
                local victim = quest:GetThingWithScriptName("Victim")
                if victim and not victim:IsNull() and victim:IsAlive() then
                    S.ThanksCutsceneStarting = true
                    if not quest:NewScriptFrame(me) then
                        me:ReleaseControl()
                        return
                    end

                    quest:StartMovieSequence("")
                    quest:PauseAllNonScriptedEntities(true)
                    S.PlayCutscene(quest, "CS_RANSOM_OUTRO_GOOD", "NULL")
                    quest:SetMasterGameState("RansomVictimSaveVictim", true)

                    local answer = quest:GiveHeroYesNoQuestion(
                        "TEXT_QST_B06_QUESTION_REVEAL_BROTHERS_TREACHERY",
                        "TEXT_OBJECT_HERO_ANSWER_YES",
                        "TEXT_OBJECT_HERO_ANSWER_NO",
                        ""
                    )
                    if answer < 0 or quest:IsActiveThreadTerminating() then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        me:ReleaseControl()
                        return
                    end

                    if answer == 1 then
                        S.PlayCutscene(quest, "CS_RANSOM_OUTRO_GOOD_TELL", "NULL")
                        quest:GiveHeroMorality(RV_HERO_TELL_MORALITY)
                    else
                        S.PlayCutscene(quest, "CS_RANSOM_OUTRO_GOOD_NOTELL", "NULL")
                    end

                    S.MissionSucceeded = true
                    quest:SetCategoryActivity("ChiefsSonSurvived", true)
                    quest:GiveHeroMorality(RV_HERO_GOOD_MORALITY)
                    quest:SetMasterGameState("RansomVictimSaveVictim", false)
                    quest:SetMasterGameState("RansomVictimHaveVictimKilled", false)

                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                else
                    quest:StartMovieSequence("")
                    quest:PauseAllNonScriptedEntities(true)
                    me:Speak(hero, "TEXT_QST_B06_FATHER_REMIND", GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false)
                    while me:IsPerformingScriptTask() do
                        if not quest:NewScriptFrame(me) then break end
                    end
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                end
            end

            if S.HitByHero(me) then
                if not HandleHit(quest, me, hero) then
                    me:ReleaseControl()
                    return
                end
            end
        end

        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end
end
