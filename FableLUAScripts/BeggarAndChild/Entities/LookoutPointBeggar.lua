-- LookoutPointBeggar.lua
-- Entity script for LookoutPointBeggar in V_BeggarAndChild
-- Port of NScript::CV_BeggarAndChildScript::CLookoutPointBeggar

local SCRIPT_AI_PRIORITY_HIGHEST    = 5
local HERO_ABILITY_HEAL_LIFE_SPELL  = 14 -- 0xE
local GROUP_SELECT_NONE             = 0

local DISAPPROVAL_ANIMS = {
    "ST_OPINION_DISAPPROVAL_DISMISSING_HAND_SWIPE",
    "ST_OPINION_DISAPPROVAL_CALLING_OVER_FOR_FIGHT",
    "ST_OPINION_DISAPPROVAL_POINTING_AWAY_GET_OUT",
    "ST_OPINION_DISAPPROVAL_SHAKE_FIST",
    "ST_OPINION_DISAPPROVAL_POINT_AT",
}

local TAUNT_REPLIES = {
    "TEXT_QST_015_BEGGAR_TAUNT_REPLY_01",
    "TEXT_QST_015_BEGGAR_TAUNT_REPLY_02",
    "TEXT_QST_015_BEGGAR_TAUNT_REPLY_03",
    "TEXT_QST_015_BEGGAR_TAUNT_REPLY_04",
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

    local bully = quest:GetThingWithScriptName("BeggarBully")
    local initialAngle = me:GetAngleXY()
    local function restoreFacing()
        local target = quest:GetThingWithScriptName("BeggarBully")
        if target and not target:IsNull() and target:IsAlive() then
            quest:EntitySetFacingAngleTowardsThing(me, target, false)
        elseif initialAngle then
            quest:EntitySetFacingAngle(me, initialAngle, false)
        end
    end

    local spokenAlready = false
    local criedAtBeggar = 0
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
            quest:SetStateBool("BeggarHit", true)
            break
        end

        if speakToMe then
            speakToMe = false
            local hero = quest:GetHero()

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if not spokenAlready and not quest:GetStateBool("TaughtBattleCry") then
                spokenAlready = true
                if hero and not hero:IsNull() then
                    if (quest:GetStateInt("BelchedAtBeggar") or 0) ~= 0 then
                        if (quest:GetHealth(me) or 0.0) > 0.0 then
                            me:Speak(hero, "TEXT_QST_015_BEGGAR_FIRST_SPEAK_BELCH", GROUP_SELECT_NONE, false, true, false)
                        end
                    else
                        if (quest:GetHealth(me) or 0.0) > 0.0 then
                            me:Speak(hero, "TEXT_QST_015_BEGGAR_FIRST_SPEAK", GROUP_SELECT_NONE, false, true, false)
                        end
                    end

                    local ans = quest:GiveHeroYesNoQuestion(
                        "TEXT_QST_015_BEGGAR_TEACH_OFFER",
                        "TEXT_OBJECT_HERO_ANSWER_YES",
                        "TEXT_OBJECT_HERO_ANSWER_NO",
                        ""
                    )
                    if ans == 1 then
                        if (quest:GetHealth(me) or 0.0) > 0.0 then
                            me:Speak(hero, "TEXT_QST_015_BEGGAR_TEACH_BATTLE_CRY", GROUP_SELECT_NONE, false, true, false)
                        end
                        quest:SetPreferredQuickAccessItem("OBJECT_EXPRESSION_FART_DUMMY", 3, 10)
                        if not showExpressionTutorial(quest) then
                            quest:PauseAllNonScriptedEntities(false)
                            quest:EndMovieSequence()
                            me:ReleaseControl()
                            return
                        end
                        quest:SetStateBool("TaughtBattleCry", true)
                    elseif ans == 0 then
                        if (quest:GetHealth(me) or 0.0) > 0.0 then
                            me:Speak(hero, "TEXT_QST_015_BEGGAR_TEACH_REFUSED", GROUP_SELECT_NONE, false, true, false)
                        end
                    end
                end
                giveQuestCardOnce(quest)
                addTauntDelay(quest, 5)
            elseif (quest:GetStateInt("BelchedAtBeggar") or 0) == 0 then
                if hero and not hero:IsNull() then
                    if quest:GetStateBool("TaughtBattleCry") then
                        if (quest:GetHealth(me) or 0.0) > 0.0 then
                            me:Speak(hero, "TEXT_QST_015_BEGGAR_REPEAT_BATTLE_CRY", GROUP_SELECT_NONE, false, true, false)
                        end
                    else
                        local ans = quest:GiveHeroYesNoQuestion(
                            "TEXT_QST_015_BEGGAR_TEACH_OFFER_REPEAT",
                            "TEXT_OBJECT_HERO_ANSWER_YES",
                            "TEXT_OBJECT_HERO_ANSWER_NO",
                            ""
                        )
                        if ans == 1 then
                            if (quest:GetHealth(me) or 0.0) > 0.0 then
                                me:Speak(hero, "TEXT_QST_015_BEGGAR_TEACH_BATTLE_CRY", GROUP_SELECT_NONE, false, true, false)
                            end
                            quest:SetPreferredQuickAccessItem("OBJECT_EXPRESSION_FART_DUMMY", 3, 10)
                            if not showExpressionTutorial(quest) then
                                quest:PauseAllNonScriptedEntities(false)
                                quest:EndMovieSequence()
                                me:ReleaseControl()
                                return
                            end
                            quest:SetStateBool("TaughtBattleCry", true)
                        elseif ans == 0 then
                            if (quest:GetHealth(me) or 0.0) > 0.0 then
                                me:Speak(hero, "TEXT_QST_015_BEGGAR_TEACH_OFFER_REPEAT_FAIL", GROUP_SELECT_NONE, false, true, false)
                            end
                        end
                    end
                end
                giveQuestCardOnce(quest)
                addTauntDelay(quest, 5)
            else
                if hero and not hero:IsNull() then
                    if quest:GetStateBool("TaughtBattleCry") then
                        if (quest:GetHealth(me) or 0.0) > 0.0 then
                            me:Speak(hero, "TEXT_QST_015_BEGGAR_REPEAT_BATTLE_CRY", GROUP_SELECT_NONE, false, true, false)
                        end
                    else
                        if (quest:GetHealth(me) or 0.0) > 0.0 then
                            me:Speak(hero, "TEXT_QST_015_BEGGAR_REPEAT_BELCH_RETURN", GROUP_SELECT_NONE, false, true, false)
                        end
                        local ans = quest:GiveHeroYesNoQuestion(
                            "TEXT_QST_015_BEGGAR_TEACH_OFFER_REPEAT",
                            "TEXT_OBJECT_HERO_ANSWER_YES",
                            "TEXT_OBJECT_HERO_ANSWER_NO",
                            ""
                        )
                        if ans == 1 then
                            if (quest:GetHealth(me) or 0.0) > 0.0 then
                                me:Speak(hero, "TEXT_QST_015_BEGGAR_TEACH_BATTLE_CRY", GROUP_SELECT_NONE, false, true, false)
                            end
                            quest:SetPreferredQuickAccessItem("OBJECT_EXPRESSION_FART_DUMMY", 3, 10)
                            if not showExpressionTutorial(quest) then
                                quest:PauseAllNonScriptedEntities(false)
                                quest:EndMovieSequence()
                                me:ReleaseControl()
                                return
                            end
                            quest:SetStateBool("TaughtBattleCry", true)
                        elseif ans == 0 then
                            if (quest:GetHealth(me) or 0.0) > 0.0 then
                                me:Speak(hero, "TEXT_QST_015_BEGGAR_TEACH_OFFER_REPEAT_FAIL_BELCH", GROUP_SELECT_NONE, false, true, false)
                            end
                        end
                    end
                end
                giveQuestCardOnce(quest)
                addTauntDelay(quest, 5)
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            restoreFacing()
        elseif quest:GetStateBool("BullyHasTaunted") then
            local replyTimer = quest:GetStateInt("BeggarReplyTimer")
            if not replyTimer or replyTimer < 0 or (quest:GetTimer(replyTimer) or 0) <= 0 then
                local bullyTarget = quest:GetThingWithScriptName("BeggarBully")
                if bullyTarget and not bullyTarget:IsNull() then
                    quest:EntitySetFacingAngleTowardsThing(me, bullyTarget, false)
                end
                quest:SetStateBool("BullyHasTaunted", false)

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
                        quest:SetStateBool("BeggarHit", true)
                        break
                    end
                end
                quest:DeregisterTimer(quickTimer)

                if isFinished(quest) then break end

                if not speakToMe then
                    local anim = DISAPPROVAL_ANIMS[math.random(1, #DISAPPROVAL_ANIMS)]
                    me:PlayAnimation_NonBlocking(anim, false, false, false, true, false, false, false)

                    if bully and not bully:IsNull() then
                        local line = TAUNT_REPLIES[math.random(1, #TAUNT_REPLIES)]
                        local convoId = quest:AddNewConversation(me, false, false)
                        quest:AddPersonToConversation(convoId, bully)
                        quest:AddLineToConversation(convoId, line, me, bully, false)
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
                    quest:SetStateBool("BeggarHit", true)
                    break
                end
            end
            quest:DeregisterTimer(quickTimer)

            if isFinished(quest) then break end

            if not speakToMe and hero and not hero:IsNull() then
                if expression == "EXPRESSION_BELCH" then
                    local count = (quest:GetStateInt("BelchedAtBeggar") or 0) + 1
                    quest:SetStateInt("BelchedAtBeggar", count)
                    if count == 1 or count == 2 or count == 3 then
                        local lineKey = (count == 1 and "TEXT_QST_015_BEGGAR_FIRST_BELCH_REPLY")
                            or (count == 2 and "TEXT_QST_015_BEGGAR_SECOND_BELCH_REPLY")
                            or "TEXT_QST_015_BEGGAR_THIRD_BELCH_REPLY"
                        local convoId = quest:AddNewConversation(me, false, false)
                        quest:AddPersonToConversation(convoId, hero)
                        quest:AddLineToConversation(convoId, lineKey, me, hero, false)
                    elseif count == 4 then
                        quest:SetStateBool("BeggarLeft", true)
                        quest:SetStateBool("BelchedAtBully", true)
                    end
                elseif expression == "EXPRESSION_FART" then
                    criedAtBeggar = criedAtBeggar + 1
                    local lineKey = (criedAtBeggar == 1 and "TEXT_QST_015_BEGGAR_FIRST_BATTLE_CRY_REPLY")
                        or (criedAtBeggar == 2 and "TEXT_QST_015_BEGGAR_SECOND_BATTLE_CRY_REPLY")
                        or "TEXT_QST_015_BEGGAR_THIRD_BATTLE_CRY_REPLY"
                    local convoId = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(convoId, hero)
                    quest:AddLineToConversation(convoId, lineKey, me, hero, false)
                end
                restoreFacing()
            end
        end
    end

    me:ReleaseControl()
end
