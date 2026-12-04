-- FishCompOrganiser entity script (ported from NScript::CV_FishingCompetitionScript::CFishCompOrganiser)

local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14
local ENTITY_MOVE_RUN              = 1

local activeConv = -1
local commentHitByHero = false

function OnPredicateFail(quest, me)
    if me:MsgIsKilledBy("SCRIPT_NAME_HERO") then
        FishingCompetitionState.OrganiserKilled = true
        quest:CreateThread("EndCompetition")
    end
end

local function SpeakConversationLine(quest, me, dialogue)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return end
    activeConv = quest:AddNewConversation(me, false, false)
    quest:AddPersonToConversation(activeConv, hero)
    quest:AddLineToConversation(activeConv, dialogue, me, hero, false)
end

local function CheckForFish(quest)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return false end
    for _, defName in ipairs(FishingCompetitionConstants.FishDefNames) do
        if quest:IsObjectInThingsPossession(defName, hero) then
            return true
        end
    end
    return false
end

local function CheckForRod(quest)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return false end
    for _, defName in ipairs(FishingCompetitionConstants.FishRodDefNames) do
        if quest:IsObjectInThingsPossession(defName, hero) then
            return true
        end
    end
    return false
end

local function GetPrizeCategory(fishWeight)
    local C = FishingCompetitionConstants
    for i = C.FishingPrizes, 0, -1 do
        if fishWeight >= C.FishPrizeWeights[i] then
            return i
        end
    end
    return 0
end

local function PlayFishCutscene(quest, me, hero, defName, csArgs)
    me:ReleaseControl()
    if quest:IsInMovieSequence() then
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
    end
    local actors = { FISH = me }
    if hero and not hero:IsNull() then actors.HERO = hero end
    quest:PlayCutscene(defName, actors, {}, csArgs or {}, true)
end

local function GetBiggestFishWeight(quest, me, hero, runCutsceneFn)
    local S = FishingCompetitionState
    local C = FishingCompetitionConstants
    local fishWeight = -1.0

    if hero and not hero:IsNull() then
        for _, defName in ipairs(C.FishDefNames) do
            if quest:IsObjectInThingsPossession(defName, hero) then
                local w = quest:GetBestFishWeight(defName)
                if w > fishWeight then
                    fishWeight = w
                end
            end
        end
    end

    quest:SetHackGameInfoFormattedString("TEXT_QST_B15_FISHSIZE", { S.FormatWeight2DP(fishWeight) })
    if runCutsceneFn then
        runCutsceneFn("CS_FISHCOMP_CHECKFISH_OUTPUTSIZE", {})
    else
        PlayFishCutscene(quest, me, hero, "CS_FISHCOMP_CHECKFISH_OUTPUTSIZE", {})
    end
    quest:ClearHackGameInfoString()
    return fishWeight
end

local function AskForFish(quest, me, hero)
    local S = FishingCompetitionState
    local C = FishingCompetitionConstants
    local bonus    = S.CompetitionWon and "_BONUS" or ""
    local dialogue = (S.AttackCounter > 0) and "TEXT_CS_B15_FISH_QUESTION_NASTY" or "TEXT_CS_B15_FISH_QUESTION"

    me:ReleaseControl()
    if quest:IsInMovieSequence() then
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
    end

    local actors = { FISH = me }
    if hero and not hero:IsNull() then actors.HERO = hero end
    local sessionStarted = quest:StartCutscene(actors, {}, true)

    local function runInSession(defName, csArgs)
        if sessionStarted then
            quest:RunCutscene(defName, true, false, csArgs or {})
        else
            PlayFishCutscene(quest, me, hero, defName, csArgs)
        end
    end

    local function finishSession()
        if sessionStarted then
            quest:EndCutscene()
            sessionStarted = false
        end
    end

    runInSession("CS_FISHCOMP_CHECKFISH_QUESTION", { ["$ARG1"] = dialogue .. bonus })

    if not CheckForFish(quest) then
        local csArgs = {
            ["$ARG1"] = (S.AttackCounter > 0) and "TEXT_CS_B15_FISH_NOFISH_NASTY" or "TEXT_CS_B15_FISH_NOFISH"
        }
        if CheckForRod(quest) then
            csArgs["$ARG2"] = "CAM_FC_ORGHERO"
            csArgs["$ARG3"] = "TEXT_CS_B15_FISH_NONEWPRIZE"
        elseif S.RodOfChampsGiven then
            csArgs["$ARG2"] = "CAM_FC_HEROORG"
            csArgs["$ARG3"] = "TEXT_CS_B15_NOROD_10"
            csArgs["$ARG4"] = "TEXT_CS_B15_NOROD_CHAMP_10"
        elseif not S.RodHintGiven then
            csArgs["$ARG2"] = "CAM_FC_HEROORG"
            csArgs["$ARG3"] = "TEXT_CS_B15_NOROD_10"
            csArgs["$ARG4"] = "TEXT_CS_B15_NOROD_20"
            S.RodHintGiven = true
        else
            csArgs["$ARG2"] = "CAM_FC_ORGHERO"
            csArgs["$ARG3"] = "TEXT_CS_B15_NOROD_REMINDER"
        end
        runInSession("CS_FISHCOMP_CHECKFISH_GENERIC", csArgs)
        finishSession()
        return
    end

    local catchSize = GetBiggestFishWeight(quest, me, hero, runInSession)
    if not S.CompetitionWon then
        local ans = quest:GiveHeroYesNoQuestion(
            "TEXT_QST_B15_FISH_ENTER_QUESTION",
            "TEXT_OBJECT_HERO_ANSWER_YES",
            "TEXT_OBJECT_HERO_ANSWER_NO",
            ""
        )
        if ans ~= 1 then
            local refuseTag = (S.AttackCounter > 0) and "TEXT_CS_B15_FISH_REFUSE_NASTY" or "TEXT_CS_B15_FISH_REFUSE"
            runInSession("CS_FISHCOMP_CHECKFISH_GENERIC", { ["$ARG1"] = refuseTag })
            finishSession()
            return
        end
    end

    local prizeCategory = GetPrizeCategory(catchSize)

    if catchSize > S.BiggestFish then
        S.BiggestFish = catchSize
        quest:UpdateOnlineScore_FishingCompo(catchSize)
        quest:UpdateScore_FishingCompetition(catchSize)

        if S.CompetitionWon then
            runInSession("CS_FISHCOMP_CHECKFISH_GENERIC", { ["$ARG1"] = "TEXT_CS_B15_FISH_BIGGER_BONUS" })
        elseif catchSize < S.BiggestCompetitorFish then
            runInSession("CS_FISHCOMP_CHECKFISH_GIVETIP", { ["$ARG1"] = "TEXT_CS_B15_FISH_BIGGEST_PERSONAL" })
        elseif prizeCategory == S.PrizeNumber then
            local arg1 = (prizeCategory ~= 0) and "TEXT_CS_B15_FISH_BIGGEST_NO_PRIZE" or "TEXT_CS_B15_FISH_NEED_BIGGER"
            runInSession("CS_FISHCOMP_CHECKFISH_GIVETIP", { ["$ARG1"] = arg1 })
        else
            local prizeCutscene = "CS_FISHCOMP_CHECKFISH_PRIZE"
            local prizeArgs     = {}
            if S.PrizeNumber < 0 then S.PrizeNumber = 0 end

            while S.PrizeNumber < prizeCategory do
                if not quest:NewScriptFrame() then
                    finishSession()
                    return
                end
                S.PrizeNumber = S.PrizeNumber + 1
                local idxStr  = tostring(S.PrizeNumber)
                prizeCutscene = prizeCutscene .. idxStr
                local prizeDef = C.FishPrizeDefNames[S.PrizeNumber]
                prizeArgs["$PRIZE" .. idxStr] = prizeDef
                if prizeDef == "OBJECT_FISHING_ROD_UPGRADED" then
                    S.RodOfChampsGiven = true
                end
            end

            runInSession(prizeCutscene, prizeArgs)

            if S.PrizeNumber == C.FishingPrizes then
                S.CompetitionWon = true
                quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_FISHING_COMPETITION_OBJECTIVE_02", "", "")
            end
        end
    elseif catchSize == S.BiggestFish then
        runInSession("CS_FISHCOMP_CHECKFISH_GIVETIP", { ["$ARG1"] = "TEXT_CS_B15_FISH_SAMESIZE" .. bonus })
    elseif not S.CompetitionWon then
        runInSession("CS_FISHCOMP_CHECKFISH_GIVETIP", { ["$ARG1"] = "TEXT_CS_B15_FISH_SMALLER" })
    else
        runInSession("CS_FISHCOMP_CHECKFISH_GENERIC", {
            ["$ARG1"] = "TEXT_CS_B15_FISH_COMMENT_BONUS" .. tostring(prizeCategory)
        })
    end

    finishSession()

    if catchSize > S.BiggestCompetitorFish then
        S.BiggestCompetitorFish = catchSize
        S.Winner                = "HERO"
        S.GenerateSignText(quest)
    end
end

local function HitByHeroNonHeal(me)
    return me:MsgIsHitBy("SCRIPT_NAME_HERO")
        or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
            and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
end

function Main(quest, me)
    local S = FishingCompetitionState
    activeConv       = -1
    commentHitByHero = false

    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then OnPredicateFail(quest, me); return end

    quest:EntitySetAsKillable(me, false, false)

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() then OnPredicateFail(quest, me); return end
        if not quest:NewScriptFrame() then return end
    end

    quest:SetThingHasInformation(me, false, true, false)
    quest:SetThingPersistent(me, true)
    quest:SetIsPushableByHero(me, false)
    quest:EntitySetAsUseMovementInActions(me, false)
    quest:EntityAttachToScript(me, S.GetQuestName(quest))

    local commentTimer = 0

    while S.CompetitionRunning do
        if not me:IsAlive() then
            OnPredicateFail(quest, me)
            me:ReleaseControl()
            return
        end
        if not quest:NewScriptFrame() then
            me:ReleaseControl()
            return
        end

        commentTimer = commentTimer - 1
        local hero = quest:GetHero()

        if S.CompetitorsJustGotAttacked then
            S.CompetitorsJustGotAttacked = false
            if activeConv ~= -1 then
                quest:RemoveConversation(activeConv, false)
                activeConv = -1
            end
            SpeakConversationLine(quest, me, "TEXT_QST_B15_ORGANISER_RUNAWAY")
            quest:CreateThread("SuspendCompetition")
            quest:ClearThingHasInformation(me)

            local exitMkr = quest:GetThingWithScriptName("MK_FC_EXIT")
            if exitMkr and not exitMkr:IsNull() then
                me:MoveToThing(exitMkr, 0.5, ENTITY_MOVE_RUN, true, false, true, false)
                while not quest:IsDistanceBetweenThingsUnder(me, exitMkr, 1.0) do
                    if not me:IsAlive() then OnPredicateFail(quest, me); me:ReleaseControl(); return end
                    if not quest:NewScriptFrame() then me:ReleaseControl(); return end
                end
            end
            me:FadeOutAndKillEntity(true, 0.5, true)
        elseif me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if activeConv ~= -1 then
                quest:RemoveConversation(activeConv, false)
                activeConv = -1
            end

            if S.DoneIntro then
                AskForFish(quest, me, hero)
            else
                PlayFishCutscene(quest, me, hero, "CS_FISHCOMP_INTRO", {})
                S.DoneIntro = true
                local activeQuest = S.GetQuestName(quest)
                quest:GiveQuestCardDirectly("OBJECT_QUEST_CARD_FISHING_COMPETITION", activeQuest, false)
                quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_FISHING_COMPETITION_OBJECTIVE_01", "", "")
            end

            commentTimer = 15 * (math.random(0, 9) + 5)
            while S.CompetitionRunning and me:IsAlive() and not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame() then return end
            end
        elseif HitByHeroNonHeal(me) then
            if activeConv ~= -1 then
                quest:RemoveConversation(activeConv, false)
                activeConv = -1
            end

            PlayFishCutscene(quest, me, hero, "CS_FISHCOMP_HIT" .. tostring(S.HitCount), {})
            S.AttackDayCount = quest:GetDayCount()
            S.AttackCounter  = S.AttackCounter + 2
            S.HitCount       = S.HitCount + 1
            commentHitByHero = true

            if S.HitCount > 2 then
                S.CompetitorsAttacked = true
                quest:CreateThread("SuspendCompetition")
            end

            commentTimer = 15 * (math.random(0, 9) + 5)
            while S.CompetitionRunning and me:IsAlive() and not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame() then return end
            end
        elseif hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0) and commentTimer <= 0 then
            quest:EntitySetFacingAngleTowardsThing(me, hero, false)
            local dialogue
            if S.CommentIRanAway then
                dialogue = "TEXT_QST_B15_COMMENT_IRANAWAY"
                S.CommentIRanAway = false
            elseif commentHitByHero then
                dialogue = "TEXT_QST_B15_COMMENT_HEROHITME"
                commentHitByHero = false
            elseif not S.DoneIntro then
                dialogue = "TEXT_QST_B15_COMMENT_TALKTOME"
            elseif S.AttackCounter > 0 then
                dialogue = "TEXT_QST_B15_COMMENT_RANDOMCHAT_NASTY"
            elseif S.CompetitionWon then
                dialogue = "TEXT_QST_B15_COMMENT_RANDOMCHAT_WON"
            else
                dialogue = "TEXT_QST_B15_COMMENT_RANDOMCHAT"
            end
            SpeakConversationLine(quest, me, dialogue)
            commentTimer = 15 * (math.random(0, 29) + 60)
        end
    end

    me:ReleaseControl()
    if not S.CompetitionRunning and me:IsAlive() then
        quest:RemoveThing(me, false, true)
    end
end
