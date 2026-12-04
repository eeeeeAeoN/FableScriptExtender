-- GhostGrannySon.lua
-- Entity script for GhostGrannySon in V_GhostGrannyNecklace
-- Port of NScript::CV_GhostGrannyNecklaceScript::CGhostGrannySon

local SCRIPT_AI_PRIORITY_HIGHEST    = 5
local HERO_ABILITY_HEAL_LIFE_SPELL  = 14 -- 0xE
local GROUP_SELECT_NONE             = 0

-- Constants from main.def
local GGN_RETURN_NECKLACE_REWARD          = 100
local GGN_RETURN_NECKLACE_MORALITY_GAIN   = 0.02
local GGN_RETURN_NECKLACE_EXPERIENCE_GAIN = 100

local function isAttackedByHero(me)
    if me:MsgIsHitBy("SCRIPT_NAME_HERO") then
        return true
    end
    if me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
        and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO") then
        return true
    end
    return false
end

function Init(quest, me)
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    quest:EntitySetAsKillable(me, false, true)
    quest:EntitySetAllStategroupsEnabled(me, false)
    quest:EntitySetOpinionReactionsEnabled(me, true)
    quest:EntitySetDeedReactionsEnabled(me, true)
    quest:EntitySetOpinionReactionMask(me, "OPINION_REACTION_MASK_EX_SCRIPT_ACQUAINTANCE")

    if not quest:GetStateBool("NecklaceReturned") then
        quest:SetThingHasInformation(me, false, false, false)
    end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetFacingAngleTowardsThing(me, hero, false)
    end

    local talkCounter = 0

    while me:IsAlive() do
        local shownItem = false
        if me:MsgIsPresentedWithItem() and g_PresentedItemName == "OBJECT_GHOST_GRANNY_NECKLACE" then
            shownItem = true
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") or shownItem then
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame() or not me:IsAlive() then
                    return
                end
            end

            hero = quest:GetHero()
            if hero and not hero:IsNull() then
                if quest:GetStateBool("NecklaceReturned") then
                    if not quest:GetStateBool("GhostToRest") then
                        if (quest:GetHealth(me) or 0.0) > 0.0 then
                            me:Speak(hero, "TEXT_QST_026_HUSBAND_TELL_MOTHER", GROUP_SELECT_NONE, false, true, false)
                        end
                    else
                        if (quest:GetHealth(me) or 0.0) > 0.0 then
                            me:Speak(hero, "TEXT_QST_026_HUSBAND_THANKS", GROUP_SELECT_NONE, false, true, false)
                        end
                    end
                elseif quest:IsObjectInThingsPossession("OBJECT_GHOST_GRANNY_NECKLACE", hero) then
                    local acceptReturn = shownItem
                    if not acceptReturn then
                        local ans = quest:GiveHeroYesNoQuestion(
                            "TEXT_QST_026_RETURN_NECKLACE_QUESTION",
                            "TEXT_OBJECT_HERO_ANSWER_YES",
                            "TEXT_OBJECT_HERO_ANSWER_NO",
                            ""
                        )
                        acceptReturn = (ans ~= 0)
                    end

                    if acceptReturn then
                        quest:SetStateBool("WifeNeededForCutscene", true)
                        local wife = quest:GetThingWithScriptName("GhostGrannyDaughterInLaw")
                        local actors = { HERO = hero, FARMER = me }
                        if wife and not wife:IsNull() then
                            actors.WIFE = wife
                        end
                        quest:FixMovieSequenceCamera(true)
                        quest:PlayCutscene("CS_GHOSTGRANNY_OUTRO", actors)
                        quest:FixMovieSequenceCamera(false)

                        quest:TakeObjectFromHero("OBJECT_GHOST_GRANNY_NECKLACE")
                        quest:GiveHeroGold(GGN_RETURN_NECKLACE_REWARD)
                        quest:GiveHeroMorality(GGN_RETURN_NECKLACE_MORALITY_GAIN)
                        quest:GiveHeroExperience(GGN_RETURN_NECKLACE_EXPERIENCE_GAIN)

                        quest:SetStateBool("NecklaceReturned", true)
                        quest:ClearThingHasInformation(me)
                        quest:SetStateBool("WifeNeededForCutscene", false)
                    else
                        if (quest:GetHealth(me) or 0.0) > 0.0 then
                            me:Speak(hero, "TEXT_QST_026_HUSBAND_FIND_GIFT", GROUP_SELECT_NONE, false, true, false)
                        end
                    end
                elseif quest:GetStateBool("HeroKnowsAboutNecklace") then
                    if (quest:GetHealth(me) or 0.0) > 0.0 then
                        me:Speak(hero, "TEXT_QST_026_HUSBAND_FIND_GIFT", GROUP_SELECT_NONE, false, true, false)
                    end
                else
                    local raidOutcome = quest:GetMasterGameState("OrchardFarmRaidLastCompleted") or 0
                    if talkCounter == 0 then
                        quest:SetStateBool("WifeNeededForCutscene", true)
                        local wife = quest:GetThingWithScriptName("GhostGrannyDaughterInLaw")
                        local actors = { HERO = hero, FARMER = me }
                        if wife and not wife:IsNull() then
                            actors.WIFE = wife
                        end
                        quest:FixMovieSequenceCamera(true)
                        if raidOutcome == 2 then
                            quest:PlayCutscene("CS_GHOSTGRANNY_INTROA", actors)
                        else
                            quest:PlayCutscene("CS_GHOSTGRANNY_INTROB", actors)
                        end
                        quest:FixMovieSequenceCamera(false)
                        quest:SetStateBool("WifeNeededForCutscene", false)
                    else
                        if (quest:GetHealth(me) or 0.0) > 0.0 then
                            me:Speak(hero, "TEXT_QST_026_HUSBAND_OH_MOTHER", GROUP_SELECT_NONE, false, true, false)
                        end
                    end

                    if not quest:GetStateBool("QuestCardGiven") then
                        if (quest:GetHealth(me) or 0.0) > 0.0 then
                            if raidOutcome == 2 then
                                me:Speak(hero, "TEXT_QST_026_HUSBAND_QUESTION_A", GROUP_SELECT_NONE, false, true, false)
                            else
                                me:Speak(hero, "TEXT_QST_026_HUSBAND_QUESTION_B", GROUP_SELECT_NONE, false, true, false)
                            end
                        end

                        local ans = quest:GiveHeroYesNoQuestion(
                            "TEXT_QST_026_HUSBAND_GAME_QUESTION",
                            "TEXT_OBJECT_HERO_ANSWER_YES",
                            "TEXT_OBJECT_HERO_ANSWER_NO",
                            ""
                        )
                        if ans == 1 then
                            local activeQuest = quest:GetActiveQuestName()
                            if activeQuest == "" then activeQuest = "V_GhostGrannyNecklace" end
                            quest:GiveQuestCardDirectly("OBJECT_QUEST_CARD_GHOST_GRANNY_NECKLACE", activeQuest, false)
                            quest:SetStateBool("QuestCardGiven", true)
                            quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_GHOST_GRANNY_NECKLACE_OBJECTIVE_01", "OrchardFarm", "")
                            if (quest:GetHealth(me) or 0.0) > 0.0 then
                                me:Speak(hero, "TEXT_QST_026_HUSBAND_THANKS_FOR_CHOOSING_TO_HELP", GROUP_SELECT_NONE, false, true, false)
                            end
                        end
                    end
                end
            end

            talkCounter = talkCounter + 1
            me:ReleaseControl()
        end

        if isAttackedByHero(me) then
            if (quest:GetHealth(me) or 0.0) <= 1.0 then
                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not quest:NewScriptFrame() or not me:IsAlive() then
                        return
                    end
                end

                hero = quest:GetHero()
                if (quest:GetHealth(me) or 0.0) > 0.0 and hero and not hero:IsNull() then
                    me:Speak(hero, "TEXT_QST_026_HUSBAND_RUNS_AWAY_01", GROUP_SELECT_NONE, false, true, false)
                end

                quest:PauseAllNonScriptedEntities(true)
                quest:FadeScreenOut(1.0, 1.0)
                if not quest:Pause(2.0) then
                    quest:FadeScreenIn()
                    quest:PauseAllNonScriptedEntities(false)
                    me:ReleaseControl()
                    return
                end
                quest:RemoveThing(me, false, false)
                quest:FadeScreenIn()
                quest:PauseAllNonScriptedEntities(false)
                me:ReleaseControl()
                return
            end
        end

        if not quest:NewScriptFrame() then return end
    end
end
