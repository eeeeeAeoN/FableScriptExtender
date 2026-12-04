-- NOVI_LiveFather.lua
-- Entity script for NOVI_LiveFather (Father before the bandit attack)
-- Functional parity port of NScript::CQ_NewOakValeIntroScript::CNOVI_LiveFather (Q_NewOakValeIntro.c)

local BD_VIOLENCE = 2
local MORALITY_CHANGE_PER_DEED = 0.001

local function SpeakLine(quest, me, hero, speechKey)
    if not speechKey or speechKey == "" then return end
    if quest:GetHealth(me) > 0.0 then
        me:Speak(hero, speechKey, 0, false, true, false)
        while me:IsPerformingTask() do
            if not quest:NewScriptFrame(me) then break end
        end
    end
end

local function AddBadDeed(quest, whichDeed)
    local badDeeds = (quest:GetStateInt("BadDeedsPerformed") or 0) + 1
    quest:SetStateInt("BadDeedsPerformed", badDeeds)
    local goodDeeds = quest:GetStateInt("GoodDeedsPerformed") or 0

    quest:GiveHeroMorality(-MORALITY_CHANGE_PER_DEED)

    local alreadyDone = quest:GetStateBool("WhichBadDeedsPerformed_" .. whichDeed) or false

    if badDeeds == 1 and goodDeeds == 0 then
        quest:DisplayGameInfo("TEXT_QST_048_SCRMSG_DID_FIRST_BAD_DEED")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame() then return end
        end
        quest:AddLogbookTutorialEntry("TEXT_QST_LOG_BASICS_MAP")
        quest:SetStateBool("WhichBadDeedsPerformed_" .. whichDeed, true)
        return
    end

    if not alreadyDone then
        quest:DisplayGameInfo("TEXT_QST_048_SCRMSG_DID_BAD_DEED")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame() then return end
        end
        quest:SetStateBool("WhichBadDeedsPerformed_" .. whichDeed, true)
    end
end

function Init(quest, me)
    quest:Log("NOVI_LiveFather: Init() started.")
    me:TakeExclusiveControl()
    quest:EntitySetAsDamageable(me, false)
    quest:EntitySetAsKillable(me, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:SetThingHasInformation(me, false, true, false)
    quest:SetIsPushableByHero(me, false)
    quest:EntitySetDeedReactionsEnabled(me, false)
end

function Main(quest, me)
    quest:Log("NOVI_LiveFather: Main() started.")

    if not quest:NewScriptFrame(me) then return end

    local hero = quest:GetHero()

    -- Ensure exclusive control and continuous scripting handle on startup (both fresh start and save load)
    me:TakeExclusiveControl()
    quest:EntitySetDeedReactionsEnabled(me, false)
    while not me:AcquireControl() do
        if not quest:NewScriptFrame(me) then return end
    end

    -- Intro cutscene
    if not quest:GetStateBool("DadFinishedIntro") then
        me:ReleaseControl()
        if hero then
            quest:StartCutscene({ Hero = hero, Father = me })
            quest:RunCutscene("CS_OAKVALE_INTRO_FATHER", true, false)
            quest:EndCutscene()
        end

        me:TakeExclusiveControl()
        quest:EntitySetDeedReactionsEnabled(me, false)
        while not me:AcquireControl() do
            if not quest:NewScriptFrame(me) then return end
        end
        quest:SetAllSoundsAsMuted(false)
        quest:SetStateBool("DadFinishedIntro", true)
        quest:Pause(0.2)
        quest:CameraResetToViewBehindHero(0.0)
        quest:CameraDefault()

        if quest:IsXbox() then
            quest:DisplayGameInfo("TEXT_QST_048_INSTRUCTION_HIGHLIGHTING")
        else
            quest:DisplayGameInfo("TEXT_QST_048_INSTRUCTION_HIGHLIGHTING_PC")
        end

        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end

        local deedCounter = quest:AddQuestInfoCounter("HUD_DEED_GOOD_ICON", 0, 1.0)
        quest:SetStateInt("GUIGoodDeedCounter", deedCounter)
        quest:DisplayQuestInfo(true)
    end

    while true do
        local penniesGiven = quest:GetStateInt("DadPenniesGiven") or 0

        if me:IsTalkedToByHero() then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            local goodDeeds = quest:GetStateInt("GoodDeedsPerformed") or 0
            local badDeeds = quest:GetStateInt("BadDeedsPerformed") or 0

            if goodDeeds == 0 and badDeeds == 0 then
                SpeakLine(quest, me, hero, "TEXT_QST_048_DAD_DONE_NOTHING_YET")

            elseif goodDeeds <= penniesGiven then
                if badDeeds <= 0 then
                    SpeakLine(quest, me, hero, "TEXT_QST_048_DAD_DO_MORE")
                    if hero and quest:IsObjectInThingsPossession("OBJECT_CHOCOLATE_BOX_UNGIVEABLE", hero) then
                        SpeakLine(quest, me, hero, "TEXT_QST_048_DAD_GIVE_PRESENT_ALT")
                    end
                else
                    SpeakLine(quest, me, hero, "TEXT_QST_048_DAD_ANTISOCIAL")
                end

            else
                local diff = goodDeeds - penniesGiven
                penniesGiven = goodDeeds
                quest:SetStateInt("DadPenniesGiven", penniesGiven)
                quest:GiveHeroGold(diff)

                if badDeeds > 0 then
                    SpeakLine(quest, me, hero, "TEXT_QST_048_DAD_GIVE_REWARD_PART_BAD")
                else
                    SpeakLine(quest, me, hero, "TEXT_QST_048_DAD_GIVE_REWARD_JUST_GOOD")
                end

                if hero and quest:IsObjectInThingsPossession("OBJECT_CHOCOLATE_BOX_UNGIVEABLE", hero) then
                    SpeakLine(quest, me, hero, "TEXT_QST_048_DAD_GIVE_PRESENT")
                elseif quest:GetHeroGold() <= 3 then
                    SpeakLine(quest, me, hero, "TEXT_QST_048_DAD_IS_ENOUGH")
                    local activeQuest = quest:GetActiveQuestName()
                    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_OAKVALE_INTRO_OBJECTIVE_01", "", "")
                else
                    SpeakLine(quest, me, hero, "TEXT_QST_048_DAD_YOU_HAVE_ENOUGH")
                end
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

        else
            local wasHit = me:MsgIsHitByHero() or me:MsgIsHitByAnySpecialAbilityFromHero()
            if wasHit and not me:MsgIsHitByHealLifeFromHero() then
                if hero then
                    quest:EntitySetThingAsAllyOfThing(me, hero)
                    quest:EntitySetThingAsAllyOfThing(hero, me)
                end
                AddBadDeed(quest, BD_VIOLENCE)

                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)

                SpeakLine(quest, me, hero, "TEXT_QST_048_DAD_TEMPER")

                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            end
        end

        if not quest:NewScriptFrame(me) then break end
    end

    me:ReleaseControl()
end
