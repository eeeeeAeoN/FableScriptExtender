-- BS_Teacher entity script (ported from NScript::CV_HeroDollsScript::CBS_Teacher)

local GROUP_SELECT_NONE          = 0
local SCRIPT_AI_PRIORITY_HIGHEST = 5

local kidIntro = nil

local function SpeakWait(quest, speaker, key)
    local hero = quest:GetHero()
    if quest:GetHealth(speaker) > 0.0 and hero and not hero:IsNull() then
        speaker:Speak(hero, key, GROUP_SELECT_NONE, false, true, false)
        while speaker:IsPerformingScriptTask() do
            if not speaker:IsAlive() or not quest:NewScriptFrame() then return false end
        end
    end
    return true
end

local function Acquire(quest, thing)
    if not thing or thing:IsNull() then return false end
    while not thing:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not thing:IsAlive() or not quest:NewScriptFrame() then return false end
    end
    return true
end

function Main(quest, me)
    local S = HeroDollsState

    if kidIntro and not kidIntro:IsNull() and kidIntro:IsAlive() then
        quest:ClearThingHasInformation(kidIntro)
    end

    local hasAnyDolls = S.HeroHasAnyDolls(quest)
    quest:Pause(0.5)

    local acquiredMe = false

    while not S.HeroDollScriptEnded do
        if not quest:NewScriptFrame() then
            if acquiredMe and me and not me:IsNull() then me:ReleaseControl() end
            return
        end

        if S.HeroHasAllDolls(quest) then
            quest:SetMasterGameState("HeroDollsScriptUsingTeacher", true)
            quest:SetThingHasInformation(me, false, true, false)

            if not Acquire(quest, me) then
                quest:ClearThingHasInformation(me)
                quest:SetMasterGameState("HeroDollsScriptUsingTeacher", false)
                return
            end
            acquiredMe = true

            while true do
                local hero = quest:GetHero()
                if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(hero, me, 20.0) then
                    break
                end
                if not me:IsAlive() or not quest:NewScriptFrame() then
                    me:ReleaseControl()
                    quest:ClearThingHasInformation(me)
                    quest:SetMasterGameState("HeroDollsScriptUsingTeacher", false)
                    return
                end
            end

            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                me:FollowThing(hero, 1.0, true)
            end

            while true do
                hero = quest:GetHero()
                if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(hero, me, 5.0) then
                    break
                end
                if not me:IsAlive() or not quest:NewScriptFrame() then
                    me:ReleaseControl()
                    quest:ClearThingHasInformation(me)
                    quest:SetMasterGameState("HeroDollsScriptUsingTeacher", false)
                    return
                end
            end

            me:ClearCommands()
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            local ok = SpeakWait(quest, me, "TEXT_QST_083_TEACHER_INTRODUCTION")
            local breakLoop = false

            if ok then
                local ans = quest:GiveHeroYesNoQuestion(
                    "TEXT_QST_083_TEACHER_QUESTION",
                    "TEXT_OBJECT_HERO_ANSWER_YES",
                    "TEXT_OBJECT_HERO_ANSWER_NO",
                    ""
                )
                if ans == 1 then
                    ok = SpeakWait(quest, me, "TEXT_QST_083_TEACHER_DO_SWAP")
                    if ok then
                        S.RemoveHeroDolls(quest)
                        quest:GiveHeroObject("OBJECT_DOLL_JACK_OF_BLADES_01", -1, false)
                        S.HeroDollScriptEnded = true
                    end
                else
                    ok = SpeakWait(quest, me, "TEXT_QST_083_TEACHER_DONT_SWAP")
                    breakLoop = true
                end
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

            if not ok then
                me:ReleaseControl()
                quest:ClearThingHasInformation(me)
                quest:SetMasterGameState("HeroDollsScriptUsingTeacher", false)
                return
            end

            if breakLoop then break end
        elseif not S.KidIntroDone and hasAnyDolls then
            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                kidIntro = quest:GetNearestWithDefName(hero, "CREATURE_BS_VILLAGER_BOY")
                if kidIntro and not kidIntro:IsNull() and kidIntro:GetName() ~= "" then
                    kidIntro = quest:GetNearestWithDefName(kidIntro, "CREATURE_BS_VILLAGER_BOY")
                end
            end

            if kidIntro and not kidIntro:IsNull() then
                quest:SetThingHasInformation(kidIntro, false, true, false)
                if not Acquire(quest, kidIntro) then
                    quest:ClearThingHasInformation(kidIntro)
                    if acquiredMe then me:ReleaseControl() end
                    return
                end

                hero = quest:GetHero()
                if hero and not hero:IsNull() then
                    kidIntro:FollowThing(hero, 1.0, true)
                end

                if not quest:NewScriptFrame() then
                    quest:ClearThingHasInformation(kidIntro)
                    kidIntro:ReleaseControl()
                    if acquiredMe then me:ReleaseControl() end
                    return
                end

                while true do
                    hero = quest:GetHero()
                    if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(hero, kidIntro, 5.0) then
                        break
                    end
                    if not kidIntro:IsAlive() or not quest:NewScriptFrame() then
                        quest:ClearThingHasInformation(kidIntro)
                        kidIntro:ReleaseControl()
                        if acquiredMe then me:ReleaseControl() end
                        return
                    end
                end

                while not (quest:IsHeroControlledByPlayer() and not quest:IsInCutscene() and not quest:IsHeroInTavernGame()) do
                    if not quest:NewScriptFrame() then
                        quest:ClearThingHasInformation(kidIntro)
                        kidIntro:ReleaseControl()
                        if acquiredMe then me:ReleaseControl() end
                        return
                    end
                end

                kidIntro:ClearCommands()
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                local ok = SpeakWait(quest, kidIntro, "TEXT_QST_083_DOLLKID_INTRODUCTION")
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()

                quest:ClearThingHasInformation(kidIntro)
                kidIntro:ReleaseControl()
                if not ok then
                    if acquiredMe then me:ReleaseControl() end
                    return
                end

                local activeQuest = S.GetQuestName(quest)
                quest:GiveHeroQuestCardDirectly("OBJECT_QUEST_CARD_HERO_DOLLS", activeQuest, false)
                quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_HERO_DOLLS_OBJECTIVE_01", "", "")
                S.KidIntroDone = true
            end
        else
            local hero = quest:GetHero()
            if hero and not hero:IsNull() and hero:MsgReceivedInventoryItem() then
                if S.HeroHasAnyDolls(quest) then
                    hasAnyDolls = true
                end
            end
        end
    end

    quest:ClearThingHasInformation(me)
    if acquiredMe and me and not me:IsNull() then
        me:ReleaseControl()
    end
    quest:SetMasterGameState("HeroDollsScriptUsingTeacher", false)

    local activeQuest = S.GetQuestName(quest)
    quest:SetQuestAsCompleted(activeQuest, false, false, false)
    quest:DeactivateQuestLater(activeQuest, 0)
end
