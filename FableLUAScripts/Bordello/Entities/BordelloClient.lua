-- BordelloClient entity script (ported from NScript::CV_BordelloScript::CBordelloClient)

local GROUP_SELECT_NONE            = 0
local ENTITY_MOVE_WALK             = 0
local HERO_ABILITY_HEAL_LIFE_SPELL = 0xE

local BrainState   = 1
local NextLine     = 1
local SexChance    = 0
local ClientID     = 0
local CleanedUp    = false

function Init(quest, me)
    local S = BordelloState
    CleanedUp = false
    S.ClientsAlive = S.ClientsAlive + 1
    BrainState = 1
    NextLine = 1
    SexChance = math.random(0, 4)

    ClientID = 0
    for i = 0, 2 do
        if not S.ClientInUse[i + 1] then
            ClientID = i
            S.ClientInUse[i + 1] = true
            break
        end
    end

    quest:SetThingPersistent(me, true)
    quest:EntitySetOpinionReactionMask(me, "OPINION_REACTION_MASK_DONT_SCREAM")
end

function OnPersist(quest, me, context)
    BrainState = quest:PersistTransferInt(context, "BrainState", BrainState)
    ClientID   = quest:PersistTransferInt(context, "ClientID",   ClientID)
    SexChance  = quest:PersistTransferInt(context, "SexChance",  SexChance)
end

function OnPredicateFail(quest, me)
    if CleanedUp then return end
    CleanedUp = true
    local S = BordelloState
    S.ClientsAlive = S.ClientsAlive - 1
    S.ClientInUse[ClientID + 1] = false
end

local function IsHitByHeroNonHeal(me)
    return me:MsgIsHitBy("SCRIPT_NAME_HERO")
        or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
            and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
end

local function SpeakIfAlive(quest, me, key)
    if quest:GetHealth(me) > 0.0 then
        me:Speak(quest:GetHero(), key, GROUP_SELECT_NONE, false, true, false)
    end
end

function Main(quest, me)
    local S = BordelloState
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame() then
            OnPredicateFail(quest, me)
            return
        end
    end

    local insideBordello = quest:GetThingWithScriptName("M_ClientStand")
    local bordelloExit   = quest:GetThingWithScriptName("M_ClientSpawn")
    local browseTimer    = quest:RegisterTimer()

    if me:GetDefName() == "CREATURE_BS_VILLAGER_FEMALE" then
        local reachedBordello = false
        while me:IsAlive() do
            if not reachedBordello then
                if not me:IsPerformingScriptTask() and insideBordello and not insideBordello:IsNull() then
                    me:MoveToThing_NonBlocking(insideBordello, 1.0, ENTITY_MOVE_WALK, false, true, true)
                end
                if insideBordello and not insideBordello:IsNull()
                   and quest:IsDistanceBetweenThingsUnder(me, insideBordello, 5.0) then
                    reachedBordello = true
                    me:ReleaseControl()
                end
            end

            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not me:IsAlive() or not quest:NewScriptFrame() then
                        quest:DeregisterTimer(browseTimer)
                        OnPredicateFail(quest, me)
                        return
                    end
                end
                me:ClearCommands()
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                SpeakIfAlive(quest, me, "TEXT_QST_B13_WOMAN" .. (ClientID + 1) .. "_CHAT_0" .. NextLine)
                NextLine = (NextLine % 2) + 1
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                if reachedBordello then me:ReleaseControl() end
            elseif IsHitByHeroNonHeal(me) then
                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not me:IsAlive() or not quest:NewScriptFrame() then
                        quest:DeregisterTimer(browseTimer)
                        OnPredicateFail(quest, me)
                        return
                    end
                end
                me:ClearCommands()
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                SpeakIfAlive(quest, me, "TEXT_QST_B13_WOMAN" .. (ClientID + 1) .. "_ON_HIT")
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                if reachedBordello then me:ReleaseControl() end
            end

            if not quest:NewScriptFrame() then break end
        end

        quest:DeregisterTimer(browseTimer)
        me:ReleaseControl()
        OnPredicateFail(quest, me)
        return
    end

    -- Male Client Branch
    local enteredBrowse = false
    local enteredLeave  = false
    while me:IsAlive() do
        if BrainState == 1 then
            if insideBordello and not insideBordello:IsNull() then
                if not me:IsPerformingScriptTask() then
                    me:MoveToThing_NonBlocking(insideBordello, 1.0, ENTITY_MOVE_WALK, false, true, true)
                end
                if quest:IsDistanceBetweenThingsUnder(me, insideBordello, 5.0) then
                    BrainState = 2
                end
            else
                BrainState = 2
            end

            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                me:ClearCommands()
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                SpeakIfAlive(quest, me, "TEXT_QST_B13_CLIENT" .. (ClientID + 1) .. "_ENTER_0" .. NextLine)
                NextLine = (NextLine % 3) + 1
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            end

        elseif BrainState == 2 then
            if not enteredBrowse then
                enteredBrowse = true
                me:ReleaseControl()
                quest:SetTimer(browseTimer, 120)
            end

            if quest:GetTimer(browseTimer) == 0 or S.BecomeNunnery then
                BrainState = 3
            elseif me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not me:IsAlive() or not quest:NewScriptFrame() then
                        quest:DeregisterTimer(browseTimer)
                        OnPredicateFail(quest, me)
                        return
                    end
                end
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)

                if S.HeroWorksInBrothel(quest) then
                    if SexChance == 0 then
                        SpeakIfAlive(quest, me, "TEXT_QST_B13_CLIENT" .. (ClientID + 1) .. "_INTERESTED_0" .. NextLine)
                        NextLine = (NextLine % 3) + 1
                        local ans = quest:GiveHeroYesNoQuestion(
                            "TEXT_QST_B13_CLIENT" .. (ClientID + 1) .. "_SEX_QUESTION",
                            "TEXT_OBJECT_HERO_ANSWER_YES",
                            "TEXT_OBJECT_HERO_ANSWER_NO",
                            ""
                        )
                        if ans == 1 then
                            SpeakIfAlive(quest, me, "TEXT_QST_B13_CLIENT" .. (ClientID + 1) .. "_ACCEPTED_0" .. NextLine)
                            NextLine = (NextLine % 3) + 1
                            quest:GiveHeroGold(200)
                            quest:SetNumberOfTimesHeroHasHadSex(quest:GetNumberOfTimesHeroHasHadSex() + 1)
                            quest:SetCutsceneSkippable(false)
                            S.ActorWhore = me
                            S.HeroPartying = true
                            S.CutsceneArgs["$ENDLINE"] = "TEXT_QST_B13_CLIENT" .. (ClientID + 1) .. "_LEAVE_01"
                            S.PlayCutscene(quest, "CS_BORDELLO_PAIDFORSEX_QUICKIE", true)
                            quest:SetCutsceneSkippable(true)
                            BrainState = 3
                            quest:SetHeroAsHavingHadGaySex(true)
                        else
                            SpeakIfAlive(quest, me, "TEXT_QST_B13_CLIENT" .. (ClientID + 1) .. "_DECLINED_0" .. NextLine)
                            NextLine = (NextLine % 3) + 1
                        end
                    else
                        SpeakIfAlive(quest, me, "TEXT_QST_B13_CLIENT" .. (ClientID + 1) .. "_DISGUSTED_0" .. NextLine)
                        NextLine = (NextLine % 3) + 1
                    end
                else
                    SpeakIfAlive(quest, me, "TEXT_QST_B13_CLIENT" .. (ClientID + 1) .. "_BROWSE_0" .. NextLine)
                    NextLine = (NextLine % 3) + 1
                end

                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                S.ActorWhore = nil
                me:ReleaseControl()
            end

        elseif BrainState == 3 then
            if not enteredLeave then
                enteredLeave = true
                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not me:IsAlive() or not quest:NewScriptFrame() then
                        quest:DeregisterTimer(browseTimer)
                        OnPredicateFail(quest, me)
                        return
                    end
                end
            end

            if bordelloExit and not bordelloExit:IsNull() then
                if not me:IsPerformingScriptTask() then
                    me:MoveToThing_NonBlocking(bordelloExit, 1.0, ENTITY_MOVE_WALK, false, true, true)
                end
                if quest:IsDistanceBetweenThingsUnder(me, bordelloExit, 5.0) then
                    BrainState = 4
                end
            else
                BrainState = 4
            end

            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                me:ClearCommands()
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                SpeakIfAlive(quest, me, "TEXT_QST_B13_CLIENT" .. (ClientID + 1) .. "_LEAVE_0" .. NextLine)
                NextLine = (NextLine % 3) + 1
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            end

        elseif BrainState == 4 then
            quest:FadeOutAndKillEntity(me, true, 2.0, true)
            while me:IsAlive() and quest:NewScriptFrame() do
            end
            break
        end

        if not quest:NewScriptFrame() then break end
    end

    quest:DeregisterTimer(browseTimer)
    me:ReleaseControl()
    OnPredicateFail(quest, me)
end
