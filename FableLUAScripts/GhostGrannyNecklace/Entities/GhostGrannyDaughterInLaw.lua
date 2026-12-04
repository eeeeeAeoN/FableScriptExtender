-- GhostGrannyDaughterInLaw.lua
-- Entity script for GhostGrannyDaughterInLaw in V_GhostGrannyNecklace
-- Port of NScript::CV_GhostGrannyNecklaceScript::CGhostGrannyDaughterInLaw

local SCRIPT_AI_PRIORITY_HIGHEST    = 5
local HERO_ABILITY_HEAL_LIFE_SPELL  = 14 -- 0xE
local GROUP_SELECT_NONE             = 0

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

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetFacingAngleTowardsThing(me, hero, false)
    end

    local talkCounter = 0

    while me:IsAlive() do
        if quest:GetStateBool("WifeNeededForCutscene") then
            me:ReleaseControl()
        end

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
                    if (quest:GetHealth(me) or 0.0) > 0.0 then
                        me:Speak(hero, "TEXT_QST_026_WIFE_THANKS", GROUP_SELECT_NONE, false, true, false)
                    end
                elseif quest:IsObjectInThingsPossession("OBJECT_GHOST_GRANNY_NECKLACE", hero) then
                    if (quest:GetHealth(me) or 0.0) > 0.0 then
                        me:Speak(hero, "TEXT_QST_026_WIFE_GIVE_GIFT", GROUP_SELECT_NONE, false, true, false)
                    end
                elseif quest:GetStateBool("HeroKnowsAboutNecklace") then
                    if (quest:GetHealth(me) or 0.0) > 0.0 then
                        me:Speak(hero, "TEXT_QST_026_WIFE_FIND_GIFT", GROUP_SELECT_NONE, false, true, false)
                    end
                else
                    if talkCounter == 0 then
                        local raidOutcome = quest:GetMasterGameState("OrchardFarmRaidLastCompleted") or 0
                        if (quest:GetHealth(me) or 0.0) > 0.0 then
                            if raidOutcome == 2 then
                                me:Speak(hero, "TEXT_QST_026_WIFE_INTRO", GROUP_SELECT_NONE, false, true, false)
                            else
                                me:Speak(hero, "TEXT_QST_026_WIFE_INTRO_B", GROUP_SELECT_NONE, false, true, false)
                            end
                        end
                    end
                    if (quest:GetHealth(me) or 0.0) > 0.0 then
                        me:Speak(hero, "TEXT_QST_026_WIFE_PLEASE_HELP", GROUP_SELECT_NONE, false, true, false)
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
                    me:Speak(hero, "TEXT_QST_026_WIFE_RUNS_AWAY_01", GROUP_SELECT_NONE, false, true, false)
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
