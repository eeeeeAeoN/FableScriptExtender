-- AT_ConvoySpy entity script (ported from NScript::CQ_AmbushTradersScript::CAT_ConvoySpy)

local GROUP_SELECT_RANDOM_NO_REPEAT = 2
local SCRIPT_AI_PRIORITY_HIGHEST    = 5
local ENTITY_MOVE_WALK              = 0
local ENTITY_MOVE_RUN               = 1

function Init(quest, me)
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetThingAsAllyOfThing(me, hero)
        quest:EntitySetThingAsAllyOfThing(hero, me)
    end
    quest:EntitySetOpinionReactionsEnabled(me, 34, false)
    quest:SetThingHasInformation(me, false, false, false)
end

function OnPredicateFail(quest, me)
    local S  = AmbushTradersState
    local kc = tonumber(quest:GetMasterGameState("AmbushTradersKillCount")) or 0
    quest:SetMasterGameState("AmbushTradersKillCount", kc + 1)

    if me:MsgIsKilledBy("") then
        S.SpyDead = true
        quest:SetMasterGameState("AmbushTradersSpyDead", true)
    end

    if quest:IsRegionLoaded("BowerstonePosh") and S.QuestSuccessSpeechComplete then
        S.SpyExited = true
    end
end

local function PlayConvLine(quest, me, tag)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return end
    local cid = quest:AddNewConversation(me, false, false)
    quest:AddPersonToConversation(cid, hero)
    quest:AddLineToConversation(cid, tag, me, hero, false)
end

local function Acquire(quest, thing)
    if not thing or thing:IsNull() then return false end
    while not thing:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not thing:IsAlive() or not quest:NewScriptFrame() then return false end
    end
    return true
end

function Main(quest, me)
    local S = AmbushTradersState
    local C = AmbushTradersConstants
    if not quest:NewScriptFrame() then return end
    if not quest:NewScriptFrame() or not quest:NewScriptFrame() then return end
    if not me:IsAlive() then OnPredicateFail(quest, me); return end

    S.RefreshSpyAllegiences(quest)

    local hasControl = false
    if S.SpyFollowingHero then
        if not Acquire(quest, me) then OnPredicateFail(quest, me); return end
        hasControl = true
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            me:FollowThing(hero, 1.0, true)
        end
    end

    S.SpyWanderReset = true

    if quest:IsRegionLoaded("DesertedFarm") and me:GetDataString() == "WaitForTrigger" then
        while not S.ConvoyTrigger2 do
            if not me:IsAlive() then OnPredicateFail(quest, me); if hasControl then me:ReleaseControl() end; return end
            if not quest:NewScriptFrame() then if hasControl then me:ReleaseControl() end; return end
        end
    end

    local targetMarker = quest:GetThingWithScriptName("M_AT_ConvoyExitPoint")
    if not S.SpyContactMade and not S.SpyHeroProximity then
        if not hasControl then
            if not Acquire(quest, me) then OnPredicateFail(quest, me); return end
            hasControl = true
        end
        if targetMarker and not targetMarker:IsNull() then
            me:MoveToPosition(targetMarker:GetPos(), 1.0, ENTITY_MOVE_WALK)
        end
    end

    local noEntryMkr      = quest:GetThingWithScriptName("M_AT_NoEntry")
    local noEntryResetMkr = quest:GetThingWithScriptName("M_AT_ResetNoEntry")
    local lastSpeechTick  = -1

    while me:IsAlive() do
        local hero = quest:GetHero()

        if not S.SpyHeroProximity and hero and not hero:IsNull()
           and quest:IsDistanceBetweenThingsUnder(me, hero, C.SpyHeroProx) then
            S.SpyHeroProximity = true
        end

        if S.EnableSpeechSpy and S.SpeechSpyTick ~= lastSpeechTick then
            lastSpeechTick = S.SpeechSpyTick
            S.RunSpySpeechMarker(quest, me)
        end

        if (S.SpySeenBySentry or S.SpyHeroProximity) and not S.SpyContactMade and not S.SpyReachedNoEntryMarker then
            if S.SpyWanderReset then
                if hasControl and hero and not hero:IsNull() then
                    me:ClearCommands()
                    me:FollowThing(hero, 2.0, true)
                    quest:SetEntityAsRegionFollowing(hero, me, true)
                end
                S.SpyWanderReset = false
            end
            if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 3.0) then
                S.SpyWanderReset = true
            end
        end

        if not S.SpyContactMade then
            if noEntryMkr and not noEntryMkr:IsNull() and noEntryMkr:IsAlive()
               and quest:IsDistanceBetweenThingsUnder(me, noEntryMkr, 2.0) and not S.SpyReachedNoEntryMarker then
                quest:EntityStopFollowing(me)
                if hasControl then me:ReleaseControl(); hasControl = false end
                if hero and not hero:IsNull() then quest:SetEntityAsRegionFollowing(hero, me, false) end
                S.SpyReachedNoEntryMarker = true
            elseif noEntryResetMkr and not noEntryResetMkr:IsNull() and noEntryResetMkr:IsAlive()
                   and hero and not hero:IsNull()
                   and quest:IsDistanceBetweenThingsUnder(hero, noEntryResetMkr, 2.0) and S.SpyReachedNoEntryMarker then
                if not hasControl then
                    if not Acquire(quest, me) then OnPredicateFail(quest, me); return end
                    hasControl = true
                end
                me:ClearCommands()
                me:FollowThing(hero, 2.0, true)
                quest:SetEntityAsRegionFollowing(hero, me, true)
                S.SpyReachedNoEntryMarker = false
            end
        end

        -- Outro in BowerstonePosh
        if quest:IsRegionLoaded("BowerstonePosh") and not S.QuestSuccessSpeechComplete then
            quest:FadeScreenOutUntilNextCallToFadeScreenIn(0.5, 0.0)
            quest:EntityStopFollowing(me)
            if not hasControl then
                if not Acquire(quest, me) then OnPredicateFail(quest, me); return end
                hasControl = true
            end
            me:ClearAllActions()

            hero = quest:GetHero()
            local hasHero = Acquire(quest, hero)
            local actors  = { SPY = me }
            if hero and not hero:IsNull() then actors.HERO = hero end

            if S.SpyHealthBarID > 0 then
                quest:RemoveQuestInfoElement(S.SpyHealthBarID)
            end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            quest:FixMovieSequenceCamera(true)

            local outroCS = S.BanditContactKilledBeforeQuestEnd
                and "CS_AMBUSH_TRADERS_OUTRO_NOTANYA"
                or "CS_AMBUSH_TRADERS_OUTRO_TANYA"
            quest:PlayCutscene(outroCS, actors, {}, {}, true)

            quest:FixMovieSequenceCamera(false)
            quest:GiveHeroGold(C.QuestSuccessReward)
            quest:GiveHeroWeapon(C.QuestSuccessBonus, false)
            S.QuestSuccessSpeechComplete = true
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if hasHero and hero and not hero:IsNull() then hero:ReleaseControl() end
        end

        -- Exit on fail or outro complete
        if S.QuestFailed or S.QuestSuccessSpeechComplete then
            if not hasControl then
                if not Acquire(quest, me) then OnPredicateFail(quest, me); return end
                hasControl = true
            end
            local exitMkr = quest:IsRegionLoaded("BowerstonePosh")
                and quest:GetThingWithScriptName("M_AT_BanditExitPoint")
                or quest:GetNearestWithDefName(me, "REGION_EXIT_POINT")
            if exitMkr and not exitMkr:IsNull() and exitMkr:IsAlive() then
                me:MoveToPosition(exitMkr:GetPos(), 1.0, ENTITY_MOVE_RUN)
                while not quest:IsDistanceBetweenThingsUnder(me, exitMkr, 2.0) do
                    if not me:IsAlive() then OnPredicateFail(quest, me); me:ReleaseControl(); return end
                    if not quest:NewScriptFrame() then me:ReleaseControl(); return end
                end
                S.SpyExited = true
                me:ReleaseControl()
                me:FadeOutAndKillEntity(true, 1.0, true)
                return
            end
        end

        -- Convoy exit / escape
        if targetMarker and not targetMarker:IsNull()
           and quest:IsDistanceBetweenThingsUnder(me, targetMarker, 5.0)
           and not S.SpyContactMade and not S.SpyHeroProximity then
            table.insert(S.TeleportInfo, {
                appearanceSeed = quest:EntityGetAppearanceSeed(me),
                defName        = me:GetDefName(),
                health         = quest:GetHealth(me),
                scriptName     = "AT_ConvoySpy",
                itemsCarried   = quest:GetItemDefNamesFromContainer(me) or {},
            })
            if quest:IsRegionLoaded("DesertedFarm") then
                quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_AMBUSH_TRADERS_OBJECTIVE_03", "GibbetWoods", "BowerstoneSlums")
                if hasControl then me:ReleaseControl(); hasControl = false end
                me:FadeOutAndKillEntity(true, 1.0, true)
                while not quest:IsRegionLoaded("GibbetWoods") do
                    if not quest:NewScriptFrame() then return end
                end
                while true do
                    if not quest:NewScriptFrame() then return end
                end
            elseif quest:IsRegionLoaded("GibbetWoods") then
                S.SpyEscaped = true
                if hasControl then me:ReleaseControl(); hasControl = false end
                me:FadeOutAndKillEntity(true, 1.0, true)
                return
            end
        end

        -- Talked to by Hero
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if S.SpyFollowingHero then
                PlayConvLine(quest, me, "TEXT_QST_003_SPY_FOLLOWING")
            elseif not S.SpyContactMade then
                S.SpyContactMade = true
                quest:EntitySetAsScared(me, false)
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                if hasControl then
                    me:ClearCommands()
                    me:ReleaseControl()
                    hasControl = false
                end
                if not Acquire(quest, me) then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    OnPredicateFail(quest, me)
                    return
                end
                hasControl = true
                hero = quest:GetHero()
                if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
                    me:Speak(hero, "TEXT_QST_003_SPY_FOLLOW", GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false)
                    while me:IsPerformingScriptTask() do
                        if not me:IsAlive() or not quest:NewScriptFrame() then break end
                    end
                end
                if hasControl then me:ReleaseControl(); hasControl = false end
                S.ProcessInitialSpyExtraction(quest, me, false)
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                if not me:IsAlive() then OnPredicateFail(quest, me); return end
            end
        end

        -- Expressions
        local expr = me:MsgExpressionPerformedTo()
        if expr == "EXPRESSION_FOLLOW" then
            PlayConvLine(quest, me, "TEXT_QST_003_SPY_FOLLOW")
            if not S.SpyContactMade then
                S.SpyContactMade = true
                hasControl = S.ProcessInitialSpyExtraction(quest, me, hasControl)
            end
            S.SpyFollowingHero = true
        elseif expr == "EXPRESSION_WAIT" then
            S.SpyFollowingHero = false
            PlayConvLine(quest, me, "TEXT_QST_003_SPY_WAIT")
        end

        if not quest:NewScriptFrame() then if hasControl then me:ReleaseControl() end; return end
    end

    OnPredicateFail(quest, me)
    if hasControl then me:ReleaseControl() end
end
