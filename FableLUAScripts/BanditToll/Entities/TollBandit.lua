-- TollBandit entity script for BanditToll (ported from NScript::CV_BanditTollScript::CTollBandit)

local KILL_TRADER_TRIGGER_DISTANCE    = 40.0
local TOLL_BANDIT_CALL_HERO_DISTANCE  = 15.0
local TOLL_BANDIT_WARN_OVER_DISTANCE  = 10.0
local TOLL_BANDIT_HERO_LEFT_DISTANCE  = 20.0
local TOLL_BANDIT_PAY_DISTANCE        = 5.0
local TOLL_BANDIT_CALL_HERO_TIMER     = 10
local TOLL_BANDIT_WARN_HERO_TIMER     = 30
local TOLL_BANDIT_FEE                 = 400
local TOLL_BANDIT_FEE_WITH_FOLLOWER   = 700
local TOLL_BANDIT_CLOSE_TO_EXIT       = 2.0
local TOLL_BANDIT_TIME_TO_FADE        = 1.5

local function SetUpBanditToll(quest, me)
    local blockWay = quest:GetThingWithScriptName("M_TollBanditBlockWay")
    local hero = quest:GetHero()

    local blockade1, blockade2, blockade3
    if blockWay and not blockWay:IsNull() and quest:IsDistanceBetweenThingsOver(blockWay, hero, quest:GetDistanceBetweenThings(me, hero)) then
        local spawnMarker = quest:GetThingWithScriptName("M_TollBandit")
        if spawnMarker and not spawnMarker:IsNull() then
            quest:EntityTeleportToThing(me, spawnMarker, false)
        end
        blockade1 = quest:GetThingWithScriptName("BanditBlockadeFar1")
        blockade2 = quest:GetThingWithScriptName("BanditBlockadeFar2")
        blockade3 = quest:GetThingWithScriptName("BanditBlockadeFar3")
    else
        if blockWay and not blockWay:IsNull() then
            quest:EntityTeleportToThing(me, blockWay, false)
        end
        blockade1 = quest:GetThingWithScriptName("BanditBlockadeNear1")
        blockade2 = quest:GetThingWithScriptName("BanditBlockadeNear2")
        blockade3 = quest:GetThingWithScriptName("BanditBlockadeNear3")
    end

    if blockade1 and not blockade1:IsNull() then
        local b1 = quest:CreateCreature("CREATURE_BANDIT_ARCHER_LEVEL1", blockade1:GetPos(), "BlockingBandit")
        if b1 and not b1:IsNull() then quest:EntitySetFacingAngle(b1, blockade1:GetAngleXY(), true) end
    end
    if blockade2 and not blockade2:IsNull() then
        local b2 = quest:CreateCreature("CREATURE_BANDIT_GRUNT_LEVEL1", blockade2:GetPos(), "BlockingBandit")
        if b2 and not b2:IsNull() then quest:EntitySetFacingAngle(b2, blockade2:GetAngleXY(), true) end
    end
    if blockade3 and not blockade3:IsNull() then
        local b3 = quest:CreateCreature("CREATURE_BANDIT_ARCHER_LEVEL1", blockade3:GetPos(), "BlockingBandit")
        if b3 and not b3:IsNull() then quest:EntitySetFacingAngle(b3, blockade3:GetAngleXY(), true) end
    end
end

local function ShouldIFlee(quest, me, escapeMarker)
    if not quest:GetStateBool("BanditsFlee") then
        return false
    end

    me:ReleaseControl()
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() then return true end
    end

    if escapeMarker and not escapeMarker:IsNull() then
        local escPos = escapeMarker:GetPos()
        while me:IsAlive() and quest:GetDistanceBetweenThingAndPos(me, escPos) > (TOLL_BANDIT_CLOSE_TO_EXIT + 2.0) do
            me:MoveToPosition_NonBlocking(escPos, TOLL_BANDIT_CLOSE_TO_EXIT, ENTITY_MOVE_RUN)
            while me:IsPerformingScriptTask() do
                if not quest:NewScriptFrame() then return true end
            end
            if not quest:NewScriptFrame() then return true end
        end
    end

    me:FadeOutAndKillEntity(true, TOLL_BANDIT_TIME_TO_FADE, true)
    return true
end

local function SpeakIfAlive(quest, me, key, method)
    if (quest:GetHealth(me) or 0.0) > 0.0 then
        me:Speak(quest:GetHero(), key, method or GROUP_SELECT_NONE)
    end
end

local function OfferTollPaymentDialog(quest, me)
    local hero = quest:GetHero()
    local followers = quest:GetFollowingEntityList(hero)
    local fee = (#followers > 0) and TOLL_BANDIT_FEE_WITH_FOLLOWER or TOLL_BANDIT_FEE
    quest:SetStateInt("BanditTollFee", fee)

    local questionKey = (fee == TOLL_BANDIT_FEE_WITH_FOLLOWER)
        and "TEXT_QST_011_TOLLBANDIT_QUESTION_WITH_FOLLOWER"
        or  "TEXT_QST_011_TOLLBANDIT_QUESTION_NO_FOLLOWER"

    local ans = quest:GiveHeroYesNoQuestion(questionKey, "TEXT_OBJECT_HERO_ANSWER_YES", "TEXT_OBJECT_HERO_ANSWER_NO", "")

    if ans == 1 and quest:GetHeroGold() >= fee then
        quest:SetStateBool("TollPaid", true)
        quest:GiveHeroGold(-fee)
        quest:EntityGiveGold(me, fee)
        return true
    elseif ans == 1 then
        SpeakIfAlive(quest, me, "TEXT_QST_011_TOLLBANDIT_HERO_NOT_ENOUGH_MONEY", GROUP_SELECT_RANDOM)
    elseif ans == 0 and quest:GetHeroGold() >= fee then
        SpeakIfAlive(quest, me, "TEXT_QST_011_TOLLBANDIT_HERO_HAS_MONEY", GROUP_SELECT_RANDOM)
    else
        SpeakIfAlive(quest, me, "TEXT_QST_011_TOLLBANDIT_HERO_FAR_NO_MONEY", GROUP_SELECT_NONE)
    end
    return false
end

function Init(quest, me)
    if quest:GetStateInt("TollBandit_TollState") <= 0 then
        quest:SetStateInt("TollBandit_TollState", 1)
    end
    quest:EntitySetInFaction(me, "FACTION_BANDITS_FRIENDLY")
    quest:EntitySetThingAsWantingMoney(me, false)
end

function Main(quest, me)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() then return end
    end

    SetUpBanditToll(quest, me)
    quest:SetStateBool("StartCheckTollPaid", true)

    local escapeMarker = quest:GetThingWithScriptName("M_BanditEscapePoint")

    local tollState = quest:GetStateInt("TollBandit_TollState")
    if tollState <= 0 then tollState = 1 end

    if quest:GetStateBool("BanditsAngered") then
        tollState = 6
    elseif (tollState == 5 and not quest:GetStateBool("TollPaid"))
        or (tollState == 6 and not quest:GetStateBool("BanditsAngered")) then
        tollState = 2
    end
    quest:SetStateInt("TollBandit_TollState", tollState)

    quest:SetThingHasInformation(me, false, true, false)

    -- State 1: Assassinates the reluctant trader as the Hero approaches
    while tollState == 1 and me:IsAlive() do
        if not quest:NewScriptFrame() then return end

        local hero = quest:GetHero()
        if quest:IsDistanceBetweenThingsUnder(me, hero, KILL_TRADER_TRIGGER_DISTANCE)
           and not quest:GetStateBool("TraderDead") then
            local relTrader = quest:GetThingWithScriptName("ReluctantTrader")
            local convoId = quest:AddNewConversation(me, false, false)
            if relTrader and not relTrader:IsNull() then
                quest:AddPersonToConversation(convoId, relTrader)
                quest:AddLineToConversation(convoId, "TEXT_QST_011_TOLLBANDIT_TRADER_REFUSES_20", relTrader, me, false)
                quest:AddLineToConversation(convoId, "TEXT_QST_011_TOLLBANDIT_TRADER_REFUSES_30", me, relTrader, false)
            end
            quest:SetStateBool("AssassinateReluctantTrader", true)

            while quest:IsConversationActive(convoId) do
                if not quest:NewScriptFrame() then return end
            end

            tollState = 2
            quest:SetStateInt("TollBandit_TollState", tollState)

            if relTrader and not relTrader:IsNull() then
                local convo2 = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(convo2, relTrader)
                quest:AddLineToConversation(convo2, "TEXT_QST_011_TOLLBANDIT_TRADER_DIES_10", me, relTrader, false)
            end

            quest:EntitySetFacingAngleTowardsThing(me, hero, false)
            me:PlayAnimation_NonBlocking("ST_WAVE_SPECIAL_02", false, false, false)

            local convo3 = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(convo3, hero)
            quest:AddLineToConversation(convo3, "TEXT_QST_011_TOLLBANDIT_CALL_HERO_OVER_10", me, hero, false)
        end

        if quest:GetStateBool("TraderDead") then
            tollState = 2
            quest:SetStateInt("TollBandit_TollState", tollState)
        end

        if ShouldIFlee(quest, me, escapeMarker) then return end
    end

    local callHeroTimer = quest:RegisterTimer()
    quest:SetTimer(callHeroTimer, TOLL_BANDIT_CALL_HERO_TIMER)

    -- State 2: Initial hail and toll demand
    while tollState == 2 and not quest:GetStateBool("BanditsAngered") and me:IsAlive() do
        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(callHeroTimer)
            return
        end

        local hero = quest:GetHero()
        quest:EntitySetFacingAngleTowardsThing(me, hero, false)

        if quest:GetStateBool("TollPaid") then
            tollState = 4
            quest:SetStateInt("TollBandit_TollState", tollState)
            break
        end

        if not quest:IsDistanceBetweenThingsUnder(me, hero, 6.0) then
            if quest:GetTimer(callHeroTimer) == 0
               and quest:IsDistanceBetweenThingsUnder(me, hero, TOLL_BANDIT_CALL_HERO_DISTANCE) then
                quest:SetTimer(callHeroTimer, TOLL_BANDIT_CALL_HERO_TIMER)
                me:PlayAnimation_NonBlocking("ST_WAVE_SPECIAL_02", false, true, true)
                while me:IsPerformingScriptTask() do
                    if not quest:NewScriptFrame() then
                        quest:DeregisterTimer(callHeroTimer)
                        return
                    end
                end
                local convoId = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(convoId, hero)
                quest:AddLineToConversation(convoId, "TEXT_QST_011_TOLLBANDIT_CALL_HERO_OVER_10", me, hero, false)
            end
        else
            local followers = quest:GetFollowingEntityList(hero)
            local fee = (#followers > 0) and TOLL_BANDIT_FEE_WITH_FOLLOWER or TOLL_BANDIT_FEE
            quest:SetStateInt("BanditTollFee", fee)

            me:PlayAnimation_NonBlocking("HALT", false, false, false)
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if fee == TOLL_BANDIT_FEE then
                SpeakIfAlive(quest, me, "TEXT_QST_011_TOLLBANDIT_HERO_TALK_5", GROUP_SELECT_NONE)
            else
                SpeakIfAlive(quest, me, "TEXT_QST_011_TOLLBANDIT_HERO_WITH_FOLLOWER_TALK_10", GROUP_SELECT_NONE)
            end

            SpeakIfAlive(quest, me, "TEXT_QST_011_TOLLBANDIT_HERO_TALK_10", GROUP_SELECT_NONE)

            if quest:GetHeroGold() < fee then
                SpeakIfAlive(quest, me, "TEXT_QST_011_TOLLBANDIT_HERO_TALK_NO_MONEY", GROUP_SELECT_NONE)
                tollState = 3
                quest:SetStateInt("TollBandit_TollState", tollState)
            else
                SpeakIfAlive(quest, me, "TEXT_QST_011_TOLLBANDIT_HERO_TALK_MONEY", GROUP_SELECT_NONE)
                tollState = 4
                quest:SetStateInt("TollBandit_TollState", tollState)
                OfferTollPaymentDialog(quest, me)
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end

        if ShouldIFlee(quest, me, escapeMarker) then
            quest:DeregisterTimer(callHeroTimer)
            return
        end
    end

    quest:DeregisterTimer(callHeroTimer)

    local warningTimer = quest:RegisterTimer()

    -- State 3: Hero had insufficient gold
    while tollState == 3 and not quest:GetStateBool("BanditsAngered") and me:IsAlive() do
        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(warningTimer)
            return
        end

        local hero = quest:GetHero()
        quest:EntitySetFacingAngleTowardsThing(me, hero, false)

        if quest:GetTimer(warningTimer) == 0 and quest:IsDistanceBetweenThingsUnder(me, hero, TOLL_BANDIT_WARN_OVER_DISTANCE) then
            quest:SetTimer(warningTimer, TOLL_BANDIT_WARN_HERO_TIMER)
            local convoId = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(convoId, hero)
            quest:AddLineToConversation(convoId, "TEXT_QST_011_TOLLBANDIT_HERO_NEAR_NO_MONEY", me, hero, false)
            me:PlayAnimation_NonBlocking("ST_POINT", false, true, true)
            while me:IsPerformingScriptTask() do
                if not quest:NewScriptFrame() then
                    quest:DeregisterTimer(warningTimer)
                    return
                end
            end
        elseif quest:IsDistanceBetweenThingsOver(me, hero, TOLL_BANDIT_WARN_OVER_DISTANCE) then
            local convoId = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(convoId, hero)
            quest:AddLineToConversation(convoId, "TEXT_QST_011_TOLLBANDIT_HERO_FAR_NO_MONEY", me, hero, false)
            tollState = 4
            quest:SetStateInt("TollBandit_TollState", tollState)
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            SpeakIfAlive(quest, me, "TEXT_QST_011_TOLLBANDIT_HERO_TALK_NO_MONEY", GROUP_SELECT_NONE)
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end

        if quest:GetHeroGold() >= quest:GetStateInt("BanditTollFee") then
            tollState = 4
            quest:SetStateInt("TollBandit_TollState", tollState)
        end

        if ShouldIFlee(quest, me, escapeMarker) then
            quest:DeregisterTimer(warningTimer)
            return
        end
    end

    quest:SetTimer(warningTimer, 0)
    local heroHasLeft = false
    local gateBandit = quest:GetNearestWithScriptName(quest:GetHero(), "TollBandit")

    -- State 4: Waiting for Hero to pay toll
    while tollState == 4 and not quest:GetStateBool("BanditsAngered") and me:IsAlive() do
        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(warningTimer)
            return
        end

        local hero = quest:GetHero()
        quest:EntitySetFacingAngleTowardsThing(me, hero, false)

        if quest:GetStateBool("TollPaid") then
            tollState = 5
            quest:SetStateInt("TollBandit_TollState", tollState)
            if gateBandit and gateBandit == me then
                local convoId = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(convoId, hero)
                quest:AddLineToConversation(convoId, "TEXT_QST_011_TOLLBANDIT_TOLLPAID_10", me, hero, false)
                quest:AddLineToConversation(convoId, "TEXT_QST_011_TOLLBANDIT_TOLLPAID_20", me, hero, false)
                quest:AddLineToConversation(convoId, "TEXT_QST_011_TOLLBANDIT_TOLLPAID_30", me, hero, false)
                me:PlayAnimation_NonBlocking("ST_SALUTE", false, true, true)
                while me:IsPerformingScriptTask() do
                    if not quest:NewScriptFrame() then
                        quest:DeregisterTimer(warningTimer)
                        return
                    end
                end
                while quest:IsConversationActive(convoId) do
                    if not quest:NewScriptFrame() then
                        quest:DeregisterTimer(warningTimer)
                        return
                    end
                end
            end
            break
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            SpeakIfAlive(quest, me, "TEXT_QST_011_TOLLBANDIT_IMPATIENT", GROUP_SELECT_RANDOM)
            OfferTollPaymentDialog(quest, me)
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        else
            local triggeredLeave = false
            if not heroHasLeft and quest:IsDistanceBetweenThingsOver(me, hero, TOLL_BANDIT_HERO_LEFT_DISTANCE) then
                heroHasLeft = true
                triggeredLeave = true
            elseif heroHasLeft and quest:IsDistanceBetweenThingsUnder(me, hero, TOLL_BANDIT_PAY_DISTANCE) then
                heroHasLeft = false
                if quest:GetHeroGold() >= quest:GetStateInt("BanditTollFee") then
                    local convoId = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(convoId, hero)
                    quest:AddLineToConversation(convoId, "TEXT_QST_011_TOLLBANDIT_HERO_HAS_MONEY_10", me, hero, false)
                    quest:AddLineToConversation(convoId, "TEXT_QST_011_TOLLBANDIT_HERO_HAS_MONEY_20", me, hero, false)
                    while quest:IsConversationActive(convoId) do
                        if not quest:NewScriptFrame() then
                            quest:DeregisterTimer(warningTimer)
                            return
                        end
                    end
                else
                    local convoId = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(convoId, hero)
                    quest:AddLineToConversation(convoId, "TEXT_QST_011_TOLLBANDIT_HERO_NOT_ENOUGH_MONEY_10", me, hero, false)
                    quest:AddLineToConversation(convoId, "TEXT_QST_011_TOLLBANDIT_HERO_NOT_ENOUGH_MONEY_20", me, hero, false)
                    while quest:IsConversationActive(convoId) do
                        if not quest:NewScriptFrame() then
                            quest:DeregisterTimer(warningTimer)
                            return
                        end
                    end
                    me:PlayAnimation_NonBlocking("ST_POINT", false, true, true)
                    while me:IsPerformingScriptTask() do
                        if not quest:NewScriptFrame() then
                            quest:DeregisterTimer(warningTimer)
                            return
                        end
                    end
                end
                triggeredLeave = true
            end

            if not triggeredLeave and quest:GetTimer(warningTimer) == 0
               and quest:IsDistanceBetweenThingsUnder(me, hero, TOLL_BANDIT_PAY_DISTANCE) then
                quest:SetTimer(warningTimer, TOLL_BANDIT_WARN_HERO_TIMER)
                local convoId = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(convoId, hero)

                if quest:GetHeroGold() >= quest:GetStateInt("BanditTollFee") then
                    local lineKey
                    if math.random(0, 3) == 0 then
                        lineKey = "TEXT_QST_011_TOLLBANDIT_IMPATIENT_10"
                    elseif math.random(0, 3) == 0 then
                        lineKey = "TEXT_QST_011_TOLLBANDIT_IMPATIENT_20"
                    else
                        lineKey = "TEXT_QST_011_TOLLBANDIT_IMPATIENT_30"
                    end
                    quest:AddLineToConversation(convoId, lineKey, me, hero, false)
                else
                    quest:AddLineToConversation(convoId, "TEXT_QST_011_TOLLBANDIT_HERO_CLOSE_NO_MONEY", me, hero, false)
                    me:PlayAnimation_NonBlocking("ST_POINT", false, true, true)
                    while me:IsPerformingScriptTask() do
                        if not quest:NewScriptFrame() then
                            quest:DeregisterTimer(warningTimer)
                            return
                        end
                    end
                end
            end
        end

        if ShouldIFlee(quest, me, escapeMarker) then
            quest:DeregisterTimer(warningTimer)
            return
        end
    end

    -- State 5: Toll paid
    quest:ClearThingHasInformation(me)
    quest:SetTimer(warningTimer, 0)

    while tollState == 5 and not quest:GetStateBool("BanditsAngered") and me:IsAlive() do
        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(warningTimer)
            return
        end

        local hero = quest:GetHero()
        quest:EntitySetFacingAngleTowardsThing(me, hero, false)

        if quest:GetTimer(warningTimer) == 0 and quest:IsDistanceBetweenThingsUnder(me, hero, TOLL_BANDIT_PAY_DISTANCE) then
            quest:SetTimer(warningTimer, TOLL_BANDIT_WARN_HERO_TIMER)
            local convoId = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(convoId, hero)
            quest:AddLineToConversation(convoId, "TEXT_QST_011_TOLLBANDIT_HERO_PAID_NOT_MOVED", me, hero, false)
        end

        if ShouldIFlee(quest, me, escapeMarker) then
            quest:DeregisterTimer(warningTimer)
            return
        end
    end

    quest:DeregisterTimer(warningTimer)

    -- State 6: Bandits angered -> fight or flee when leader dies
    if quest:GetStateBool("BanditsAngered") then
        tollState = 6
        quest:SetStateInt("TollBandit_TollState", tollState)
    end

    while tollState == 6 and me:IsAlive() do
        if quest:GetStateBool("BanditsFlee") then
            ShouldIFlee(quest, me, escapeMarker)
            return
        end

        local hero = quest:GetHero()
        quest:EntitySetInFaction(me, "FACTION_BANDITS")
        me:FollowThing_NonBlocking(hero, 1.0, true)
        quest:GiveThingBestEnemyTarget(me, hero)
        me:ReleaseControl()

        while not quest:GetStateBool("BanditsFlee") and me:IsAlive() do
            if not quest:NewScriptFrame() then return end
        end
    end
end
