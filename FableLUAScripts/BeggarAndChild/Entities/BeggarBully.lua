-- BeggarBully.lua
-- Entity script for BeggarBully in V_BeggarAndChild
-- Port of NScript::CV_BeggarAndChildScript::CBeggarBully

local SCRIPT_AI_PRIORITY_HIGHEST    = 5
local HERO_ABILITY_HEAL_LIFE_SPELL  = 14 -- 0xE
local GROUP_SELECT_NONE             = 0

local DISAPPROVAL_ANIMS = {
    "ST_OPINION_DISAPPROVAL_DISMISSING_HAND_SWIPE",
    "ST_OPINION_DISAPPROVAL_NYAH_NYAH",
    "ST_OPINION_DISAPPROVAL_POINTING_AWAY_GET_OUT",
    "ST_OPINION_DISAPPROVAL_SHAKE_FIST",
    "ST_OPINION_DISAPPROVAL_POINT_AT",
}

local function isFinished(quest)
    return quest:GetStateBool("BeggarHit")
        or quest:GetStateBool("BullyHit")
        or quest:GetStateBool("BeggarLeft")
        or quest:GetStateBool("BullyLeft")
end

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

local function showExpressionTutorial(quest)
    if quest:GetStateBool("ExpressionTutorialShown") then
        return true
    end
    local msgKey = quest:IsXbox() and "TEXT_QST_015_TUTORIAL_EXPRESSIONS" or "TEXT_QST_015_TUTORIAL_EXPRESSIONS_PC"
    quest:DisplayGameInfo(msgKey)
    while not quest:MsgIsGameInfoClickedPast() do
        if not quest:NewScriptFrame() then return false end
    end
    quest:SetStateBool("ExpressionTutorialShown", true)
    return true
end

local function giveQuestCardOnce(quest)
    if not quest:GetStateBool("QuestCardGiven") then
        local activeQuest = quest:GetActiveQuestName()
        if activeQuest == "" then activeQuest = "V_BeggarAndChild" end
        quest:GiveQuestCardDirectly("OBJECT_QUEST_CARD_BEGGAR_AND_CHILD", activeQuest, false)
        quest:SetStateBool("QuestCardGiven", true)
    end
end

local function addTauntDelay(quest, seconds)
    local tauntTimer = quest:GetStateInt("TauntTimer")
    if tauntTimer and tauntTimer >= 0 then
        local cur = quest:GetTimer(tauntTimer) or 0
        quest:SetTimer(tauntTimer, cur + seconds)
    end
end

function Init(quest, me)
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() or not me:IsAlive() then
            return
        end
    end

    quest:SetIsPushableByHero(me, false)
    quest:SetThingHasInformation(me, false, false, false)
    quest:EntitySetAsKillable(me, false, true)

    local beggar = quest:GetThingWithScriptName("LookoutPointBeggar")
    local initialAngle = me:GetAngleXY()
    local function restoreFacing()
        local target = quest:GetThingWithScriptName("LookoutPointBeggar")
        if target and not target:IsNull() and target:IsAlive() then
            quest:EntitySetFacingAngleTowardsThing(me, target, false)
        elseif initialAngle then
            quest:EntitySetFacingAngle(me, initialAngle, false)
        end
    end

    local spokenAlready = false
    local belchSpokenAlready = false
    local belchedAtMe = 0
    local speakToMe = false
    local pendingExpression = nil

    while not isFinished(quest) do
        if not quest:NewScriptFrame() or not me:IsAlive() then
            me:ReleaseControl()
            return
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            speakToMe = true
        end

        if isAttackedByHero(me) then
            quest:SetStateBool("BullyHit", true)
            break
        end

        if speakToMe then
            speakToMe = false
            local hero = quest:GetHero()

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if not spokenAlready and not quest:GetStateBool("TaughtBelch") then
                spokenAlready = true
                if hero and not hero:IsNull() then
                    if (quest:GetHealth(me) or 0.0) > 0.0 then
                        me:Speak(hero, "TEXT_QST_015_BULLY_FIRST_CHAT", GROUP_SELECT_NONE, false, true, false)
                    end
                    local ans = quest:GiveHeroYesNoQuestion(
                        "TEXT_QST_015_BULLY_TEACH_OFFER",
                        "TEXT_OBJECT_HERO_ANSWER_YES",
                        "TEXT_OBJECT_HERO_ANSWER_NO",
                        ""
                    )
                    if ans == 1 then
                        if (quest:GetHealth(me) or 0.0) > 0.0 then
                            me:Speak(hero, "TEXT_QST_015_BULLY_TEACH_BELCH", GROUP_SELECT_NONE, false, true, false)
                        end
                        quest:SetPreferredQuickAccessItem("OBJECT_EXPRESSION_BELCH_DUMMY", 2, 10)
                        if not showExpressionTutorial(quest) then
                            quest:PauseAllNonScriptedEntities(false)
                            quest:EndMovieSequence()
                            me:ReleaseControl()
                            return
                        end
                        quest:SetStateBool("TaughtBelch", true)
                    elseif ans == 0 then
                        if (quest:GetHealth(me) or 0.0) > 0.0 then
                            me:Speak(hero, "TEXT_QST_015_BULLY_TEACH_BELCH_REFUSED", GROUP_SELECT_NONE, false, true, false)
                        end
                    end
                end
                giveQuestCardOnce(quest)
                addTauntDelay(quest, 5)
            elseif quest:GetStateBool("TaughtBelch") then
                if hero and not hero:IsNull() then
                    if (quest:GetStateInt("BelchedAtBeggar") or 0) > 0 then
                        if not belchSpokenAlready then
                            belchSpokenAlready = true
                            if (quest:GetHealth(me) or 0.0) > 0.0 then
                                me:Speak(hero, "TEXT_QST_015_BULLY_FRIEND_TALK", GROUP_SELECT_NONE, false, true, false)
                            end
                        else
                            if (quest:GetHealth(me) or 0.0) > 0.0 then
                                me:Speak(hero, "TEXT_QST_015_BULLY_FRIEND_SNEER_OFFER", GROUP_SELECT_NONE, false, true, false)
                            end
                        end
                    else
                        if (quest:GetHealth(me) or 0.0) > 0.0 then
                            me:Speak(hero, "TEXT_QST_015_BULLY_FRIEND_BELCH_COMMAND", GROUP_SELECT_NONE, false, true, false)
                        end
                    end
                end
                addTauntDelay(quest, 5)
            else
                if hero and not hero:IsNull() then
                    if (quest:GetHealth(me) or 0.0) > 0.0 then
                        me:Speak(hero, "TEXT_QST_015_BULLY_FRIEND_TALK_20", GROUP_SELECT_NONE, false, true, false)
                    end
                    local ans = quest:GiveHeroYesNoQuestion(
                        "TEXT_QST_015_BULLY_REPEAT_BELCH_QUESTION",
                        "TEXT_OBJECT_HERO_ANSWER_YES",
                        "TEXT_OBJECT_HERO_ANSWER_NO",
                        ""
                    )
                    if ans == 1 then
                        if (quest:GetHealth(me) or 0.0) > 0.0 then
                            me:Speak(hero, "TEXT_QST_015_BULLY_TEACH_BELCH", GROUP_SELECT_NONE, false, true, false)
                        end
                        quest:SetPreferredQuickAccessItem("OBJECT_EXPRESSION_BELCH_DUMMY", 2, 10)
                        if not showExpressionTutorial(quest) then
                            quest:PauseAllNonScriptedEntities(false)
                            quest:EndMovieSequence()
                            me:ReleaseControl()
                            return
                        end
                        quest:SetStateBool("TaughtBelch", true)
                    elseif ans == 0 then
                        if (quest:GetHealth(me) or 0.0) > 0.0 then
                            me:Speak(hero, "TEXT_QST_015_BULLY_REPEAT_BELCH_QUESTION_REFUSAL", GROUP_SELECT_NONE, false, true, false)
                        end
                    end
                end
                addTauntDelay(quest, 5)
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            restoreFacing()
        else
            local tauntTimer = quest:GetStateInt("TauntTimer")
            if tauntTimer and tauntTimer >= 0 and (quest:GetTimer(tauntTimer) or 0) <= 0 then
                local beggarTarget = quest:GetThingWithScriptName("LookoutPointBeggar")
                if beggarTarget and not beggarTarget:IsNull() then
                    quest:EntitySetFacingAngleTowardsThing(me, beggarTarget, false)
                end
                quest:SetTimer(tauntTimer, 10)

                local quickTimer = quest:RegisterTimer()
                quest:SetTimer(quickTimer, 2)
                while (quest:GetTimer(quickTimer) or 0) > 0 and not speakToMe do
                    if not quest:NewScriptFrame() or not me:IsAlive() then
                        quest:DeregisterTimer(quickTimer)
                        me:ReleaseControl()
                        return
                    end
                    if not pendingExpression then
                        local e = me:MsgExpressionPerformedTo()
                        if e then pendingExpression = e end
                    end
                    if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                        speakToMe = true
                        break
                    end
                    if isAttackedByHero(me) then
                        quest:SetStateBool("BullyHit", true)
                        break
                    end
                end
                quest:DeregisterTimer(quickTimer)

                if isFinished(quest) then break end

                if not speakToMe then
                    local anim = DISAPPROVAL_ANIMS[math.random(1, #DISAPPROVAL_ANIMS)]
                    me:PlayAnimation_NonBlocking(anim, false, false, false, true, false, false, false)

                    if beggar and not beggar:IsNull() then
                        local convoId = quest:AddNewConversation(me, false, false)
                        quest:AddPersonToConversation(convoId, beggar)
                        quest:AddLineToConversation(convoId, "TEXT_QST_015_BULLY_TAUNT", me, beggar, false)
                    end

                    if not quest:Pause(0.2) then
                        me:ReleaseControl()
                        return
                    end

                    quest:SetStateBool("BullyHasTaunted", true)
                    quest:SetTimer(tauntTimer, 12)
                    local replyTimer = quest:GetStateInt("BeggarReplyTimer")
                    if replyTimer and replyTimer >= 0 then
                        quest:SetTimer(replyTimer, 5)
                    end
                end
            end
        end

        if isFinished(quest) then break end

        local expression = pendingExpression or me:MsgExpressionPerformedTo()
        pendingExpression = nil
        if expression then
            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
            end

            local quickTimer = quest:RegisterTimer()
            quest:SetTimer(quickTimer, 2)
            while not speakToMe and (quest:GetTimer(quickTimer) or 0) > 0 do
                if not quest:NewScriptFrame() or not me:IsAlive() then
                    quest:DeregisterTimer(quickTimer)
                    me:ReleaseControl()
                    return
                end
                if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                    speakToMe = true
                    break
                end
                if isAttackedByHero(me) then
                    quest:SetStateBool("BullyHit", true)
                    break
                end
            end
            quest:DeregisterTimer(quickTimer)

            if isFinished(quest) then break end

            if not speakToMe and hero and not hero:IsNull() then
                if expression == "EXPRESSION_BELCH" then
                    belchedAtMe = belchedAtMe + 1
                    if belchedAtMe == 1 or belchedAtMe == 2 or belchedAtMe == 3 then
                        local lineKey = (belchedAtMe == 1 and "TEXT_QST_015_BULLY_FIRST_BELCH")
                            or (belchedAtMe == 2 and "TEXT_QST_015_BULLY_SECOND_BELCH")
                            or "TEXT_QST_015_BULLY_THIRD_BELCH"
                        local convoId = quest:AddNewConversation(me, false, false)
                        quest:AddPersonToConversation(convoId, hero)
                        quest:AddLineToConversation(convoId, lineKey, me, hero, false)
                    elseif belchedAtMe == 4 then
                        quest:SetStateBool("BelchedAtBully", true)
                        quest:SetStateBool("BullyLeft", true)
                    end
                elseif expression == "EXPRESSION_FART" then
                    quest:SetStateBool("BullyLeft", true)
                end
                restoreFacing()
            end
        end
    end

    me:ReleaseControl()
    quest:SetPreferredQuickAccessItem("OBJECT_EXPRESSION_BELCH_DUMMY", 2, -1)
    quest:SetPreferredQuickAccessItem("OBJECT_EXPRESSION_FART_DUMMY",  2, -1)
    quest:SetPreferredQuickAccessItem("OBJECT_EXPRESSION_SNEER_DUMMY", 2, -1)
end
