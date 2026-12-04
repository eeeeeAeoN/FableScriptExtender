-- DarkwoodTrader.lua
-- Entity script for Darkwood traders (INFECTED, SCARED, FRIENDLY) in TraderEscort
-- Port of NScript::CQ_TraderEscortScript::CDarkwoodTrader and TurnToBalv

local TE_TRADER_COMMENT_DELAY          = 5
local TE_TRADER_TO_BALVERINE_DELAY     = 140
local TE_TRADER_LOW_INFECTION_TIME     = 80
local TE_TRADER_MEDIUM_INFECTION_TIME  = 40
local TE_TRADER_HIGH_INFECTION_TIME    = 20
local TE_LEAVE_TRADER_MORALITY         = -0.02

local HERO_ABILITY_HEAL_LIFE_SPELL     = 14
local GROUP_SELECT_NONE                = 0
local ENTITY_MOVE_WALK                 = 0
local ENTITY_MOVE_RUN                  = 1
local COLOR_RED                        = { r = 255, g = 0, b = 0, a = 255 }

-- Per-entity instance state (each entity runs in an isolated Lua state)
local BrainState           = 0
local CurrentAIState       = 0
local PreviousAIState      = 0
local Infected             = 0
local GreetedBuddy         = false
local LeadToCamp           = false
local InSafeZone           = false
local TraderHealthID       = nil

local IncubationTimerID    = -1
local FollowCommentTimerID = -1
local BanterTimerID        = -1

local function EnsureTimers(quest)
    if IncubationTimerID < 0 then
        IncubationTimerID = quest:RegisterTimer()
        quest:SetTimer(IncubationTimerID, 0)
    end
    if FollowCommentTimerID < 0 then
        FollowCommentTimerID = quest:RegisterTimer()
        quest:SetTimer(FollowCommentTimerID, 0)
    end
    if BanterTimerID < 0 then
        BanterTimerID = quest:RegisterTimer()
        quest:SetTimer(BanterTimerID, 60)
    end
end

local function FindNearestOtherTrader(quest, origin)
    if not origin then return nil end
    local traders = quest:GetAllThingsWithScriptName("DarkwoodTrader")
    local best = nil
    local bestDist = nil
    for _, t in ipairs(traders) do
        if t and not t:IsNull() and t:IsAlive() and not t:IsEqualTo(origin) then
            local d = quest:GetDistanceBetweenThings(origin, t)
            if best == nil or d < bestDist then
                best = t
                bestDist = d
            end
        end
    end
    return best
end

local function FindNearestAndFurthestOtherTraders(quest, origin)
    local traders = quest:GetAllThingsWithScriptName("DarkwoodTrader")
    local nearest, nearestDist = nil, nil
    local furthest, furthestDist = nil, nil
    for _, t in ipairs(traders) do
        if t and not t:IsNull() and t:IsAlive() and not t:IsEqualTo(origin) then
            local d = quest:GetDistanceBetweenThings(origin, t)
            if nearest == nil or d < nearestDist then
                nearest = t
                nearestDist = d
            end
            if furthest == nil or d > furthestDist then
                furthest = t
                furthestDist = d
            end
        end
    end
    if nearest and furthest and nearest:IsEqualTo(furthest) then
        furthest = nil
    end
    return nearest, furthest
end

local function MakeTraderComment(quest, commentToMake, speaker, multiple)
    if not speaker or speaker:IsNull() or not speaker:IsAlive() then
        speaker = quest:GetNearestWithScriptName(quest:GetHero(), "DarkwoodTrader")
    end
    if not speaker or speaker:IsNull() or not speaker:IsAlive() then
        return false
    end

    local timerID = quest:GetStateInt("CommentTimerID") or -1
    if timerID < 0 or (quest:GetTimer(timerID) or 0) > 0 then
        return false
    end

    local hero = quest:GetHero()
    local convID = quest:AddNewConversation(speaker, false, false)
    quest:AddPersonToConversation(convID, hero)
    quest:AddLineToConversation(convID, "TEXT_QST_067_" .. speaker:GetDataString() .. "_" .. commentToMake, speaker, hero, false)

    if multiple then
        local nearTrader = FindNearestOtherTrader(quest, speaker)
        if nearTrader then
            local respKey = "TEXT_QST_067_" .. nearTrader:GetDataString() .. "_" .. commentToMake .. "_RESPONSE"
            if quest:TextEntryExists(respKey) then
                quest:AddPersonToConversation(convID, nearTrader)
                quest:AddLineToConversation(convID, respKey, nearTrader, hero, false)
            end
        end
    end

    quest:SetTimer(timerID, TE_TRADER_COMMENT_DELAY)
    return true
end

local function AcquireTraderControl(quest, me)
    while not me:AcquireControl(4) do
        if not quest:NewScriptFrame(me) or not me:IsAlive() then
            return false
        end
    end
    return true
end

local function FollowHero(quest, me)
    local hero = quest:GetHero()
    if hero then
        quest:EntityFollowThing(me, hero, 3.0, true)
        quest:SetEntityAsRegionFollowing(me, hero, true)
    end
end

local function StopFollowingHero(quest, me)
    quest:EntityStopFollowing(me)
    local hero = quest:GetHero()
    if hero then
        quest:SetEntityAsRegionFollowing(me, hero, false)
    end
end

local function MoveTraderToPosBlocking(quest, me, targetPos, stopRadius, moveRadius, moveType)
    while quest:GetDistanceBetweenThingAndPos(me, targetPos) > stopRadius do
        me:MoveToPosition_NonBlocking(targetPos, moveRadius, moveType)
        while me:IsPerformingScriptTask() do
            if not quest:NewScriptFrame(me) or not me:IsAlive() then
                return false
            end
        end
        if not quest:NewScriptFrame(me) or not me:IsAlive() then
            return false
        end
    end
    return true
end

local function TurnToBalv(quest, me)
    local pos = me:GetPos()
    local balv = quest:CreateCreature("CREATURE_BALVERINE_01", pos, "DarkwoodBalverineTrader")
    if balv and not balv:IsNull() then
        quest:EntitySetAsDrawable(balv, false)
        quest:EntityAttachToScript(balv, quest:GetActiveQuestName())

        local hero = quest:GetHero()
        local actors = {
            HERO   = hero,
            BALV   = balv,
            TRADER = me,
        }
        if quest:StartCutscene(actors, {}, true) then
            quest:RunCutscene("CS_DARKWOOD_TRADER_TRANSFORM", true, false)
            quest:EndCutscene()
        end
    end

    if not quest:Pause(0.3) then return end

    while not MakeTraderComment(quest, "TRANSFORMED", nil, true) do
        if not quest:NewScriptFrame(me) or not me:IsAlive() then return end
    end
end

local function SetBrainState(quest, me, brainState)
    BrainState = brainState
    if BrainState ~= 2 then
        return
    end

    FollowHero(quest, me)
    quest:DisplayQuestInfo(true)

    local ds = me:GetDataString()
    if ds == "INFECTED" then
        TraderHealthID = quest:AddQuestInfoBarHealth(me, COLOR_RED, "HUD_QUEST_ICON_TRADER", 1.0)
        Infected = 1
        local initTime = quest:GetStateBool("SavedNearEnd") and TE_TRADER_LOW_INFECTION_TIME or TE_TRADER_TO_BALVERINE_DELAY
        quest:SetTimer(IncubationTimerID, initTime)
    elseif ds == "SCARED" then
        TraderHealthID = quest:AddQuestInfoBarHealth(me, COLOR_RED, "HUD_QUEST_ICON_TRADER_HAT_01", 1.0)
        quest:EntitySetAsScared(me, true)
    elseif ds == "FRIENDLY" then
        TraderHealthID = quest:AddQuestInfoBarHealth(me, COLOR_RED, "HUD_QUEST_ICON_TRADER_HAT_02", 1.0)
    end
end

local function HandleInfectedIntro(quest, me)
    if not AcquireTraderControl(quest, me) then return false end

    quest:SetThingAsConscious(me, false, "")
    quest:EntitySetTargetable(me, false)
    quest:EntitySetAsDamageable(me, false)

    while not quest:GetStateBool("InfectedTraderCanGetUp") do
        if not quest:NewScriptFrame(me) or not me:IsAlive() then
            me:ReleaseControl()
            return false
        end
    end

    quest:EntitySetAsDamageable(me, true)
    quest:EntitySetTargetable(me, true)
    quest:SetThingAsConscious(me, true, "")

    local trigger = quest:GetThingWithScriptName("MK_DTBE_CUTSCENETRIGGER")
    local hero = quest:GetHero()

    while not (hero and trigger and not trigger:IsNull() and quest:IsDistanceBetweenThingsUnder(trigger, hero, 5.0)) do
        if not quest:NewScriptFrame(me) or not me:IsAlive() then
            me:ReleaseControl()
            return false
        end

        if quest:GetStateBool("MissionFailed") then
            local exitMarker = quest:GetThingWithScriptName("MK_DTEB_INFEXIT")
            if exitMarker and not exitMarker:IsNull() then
                local exitPos = exitMarker:GetPos()
                if not MoveTraderToPosBlocking(quest, me, exitPos, 2.0, 0.0, ENTITY_MOVE_RUN) then
                    me:ReleaseControl()
                    return false
                end
            end
            me:ReleaseControl()
            quest:FadeOutAndKillEntity(me, true, 2.0, true)
            return false
        end

        hero = quest:GetHero()
    end

    if me:IsDead() or (quest:GetHealth(me) or 0.0) <= 0.0 then
        me:ReleaseControl()
        while me:IsAlive() do
            if not quest:NewScriptFrame(me) then return false end
        end
        return false
    end

    -- Release control so StartCutscene can acquire TRADERI cleanly
    me:ReleaseControl()

    local trader1, trader2 = FindNearestAndFurthestOtherTraders(quest, me)
    if trader1 and (trader1:GetDataString() ~= "SCARED") and trader2 and trader2:IsAlive() then
        trader1, trader2 = trader2, trader1
    end

    local actors = {
        HERO    = hero,
        TRADERI = me,
    }
    local cutsceneToRun = nil
    if trader1 and trader1:IsAlive() then
        if trader2 and trader2:IsAlive() then
            actors.TRADERS = trader1
            actors.TRADERN = trader2
            cutsceneToRun = "CS_DARKWOOD_TRADER_INFECTED_BOTH"
        elseif trader1:GetDataString() == "SCARED" then
            actors.TRADERS = trader1
            cutsceneToRun = "CS_DARKWOOD_TRADER_INFECTED_SCARED"
        else
            actors.TRADERN = trader1
            cutsceneToRun = "CS_DARKWOOD_TRADER_INFECTED_NORMAL"
        end
    end

    local joined = false
    if quest:StartCutscene(actors, {}, true) then
        if cutsceneToRun then
            quest:RunCutscene(cutsceneToRun, true, false)
        end

        local ans = quest:GiveHeroYesNoQuestion(
            "TEXT_QST_067_INFECTED_ASK_TO_FOLLOW",
            "TEXT_OBJECT_HERO_ANSWER_YES",
            "TEXT_OBJECT_HERO_ANSWER_NO",
            ""
        )

        if ans == 1 then
            joined = true
            quest:RunCutscene("CS_DARKWOOD_TRADER_INFECTED_JOINS", true, false)
        else
            quest:RunCutscene("CS_DARKWOOD_TRADER_INFECTED_LEAVES", true, false)
        end

        quest:FixMovieSequenceCamera(false)
        quest:EndCutscene()
    end

    if not joined then
        quest:GiveHeroMorality(TE_LEAVE_TRADER_MORALITY)
        quest:RemoveThing(me, false, true)
        return false
    end

    quest:ClearThingHasInformation(me)
    return true
end

local function HandleBarrowFieldsLead(quest, me)
    StopFollowingHero(quest, me)
    quest:EntitySetAsScared(me, false)

    local ct = quest:GetStateInt("CommentTimerID") or -1
    if ct >= 0 then
        quest:SetTimer(ct, 0)
    end
    MakeTraderComment(quest, "IN_BARROW_FIELD", me, false)

    if not AcquireTraderControl(quest, me) then return false end

    local endStart = quest:GetThingWithScriptName("M_TradersStopHere")
    if not endStart or endStart:IsNull() then
        LeadToCamp = true
        return true
    end

    local endStartPos = endStart:GetPos()
    local spokeFollow = false
    local speedState = 0 -- 0=run, 1=walk, 2=stopped

    me:ClearCommands()
    me:MoveToPosition_NonBlocking(endStartPos, 1.0, ENTITY_MOVE_RUN)

    while not quest:IsDistanceBetweenThingsUnder(me, endStart, 2.0) do
        if not quest:NewScriptFrame(me) or not me:IsAlive() then
            me:ReleaseControl()
            return false
        end

        local hero = quest:GetHero()
        local dTrader = quest:GetDistanceBetweenThings(me, endStart)
        local dHero = hero and quest:GetDistanceBetweenThings(hero, endStart) or 0.0
        local traderAhead = dHero > dTrader

        if (hero and quest:IsDistanceBetweenThingsUnder(me, hero, 9.0)) or not traderAhead then
            if (hero and quest:IsDistanceBetweenThingsUnder(me, hero, 5.0)) or not traderAhead then
                if speedState ~= 0 then
                    me:ClearCommands()
                    me:MoveToPosition_NonBlocking(endStartPos, 1.0, ENTITY_MOVE_RUN)
                    speedState = 0
                end
            else
                if speedState ~= 1 then
                    me:ClearCommands()
                    me:MoveToPosition_NonBlocking(endStartPos, 1.0, ENTITY_MOVE_WALK)
                    speedState = 1
                end
            end
            spokeFollow = false
        else
            me:ClearCommands()
            me:ClearAllActions()
            if not spokeFollow then
                quest:EntitySetFacingAngleTowardsThing(me, hero)
                local convID = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(convID, hero)
                quest:AddLineToConversation(convID, "TEXT_QST_067_" .. me:GetDataString() .. "_FOLLOW_ME", me, hero, false)
                if not quest:Pause(1.0) then
                    me:ReleaseControl()
                    return false
                end
                spokeFollow = true
                speedState = 2
            end
        end
    end

    local endHero = quest:GetHero()
    if endHero then
        quest:EntitySetFacingAngleTowardsThing(me, endHero)
    end
    MakeTraderComment(quest, "THANKS_10", me, false)
    LeadToCamp = true
    return true
end

local function HandleRockTrollFear(quest, me)
    local runOffPosMarker = quest:GetThingWithScriptName("DTE_RunOffPos")
    StopFollowingHero(quest, me)
    quest:EntitySetAsScared(me, true)

    if not AcquireTraderControl(quest, me) then return false end

    if runOffPosMarker and not runOffPosMarker:IsNull() then
        local runOffPos = runOffPosMarker:GetPos()
        if not MoveTraderToPosBlocking(quest, me, runOffPos, 3.0, 1.0, ENTITY_MOVE_RUN) then
            me:ReleaseControl()
            return false
        end
    end

    while quest:GetStateBool("TradersShouldBeScared") do
        if not quest:NewScriptFrame(me) or not me:IsAlive() then
            me:ReleaseControl()
            return false
        end
    end

    me:ReleaseControl()
    FollowHero(quest, me)

    local hero = quest:GetHero()
    while not (hero and quest:IsDistanceBetweenThingsUnder(me, hero, 20.0)) do
        if not quest:NewScriptFrame(me) or not me:IsAlive() then return false end
        hero = quest:GetHero()
    end

    local convID = quest:AddNewConversation(me, false, false)
    quest:AddPersonToConversation(convID, hero)
    quest:AddLineToConversation(convID, "TEXT_QST_067_" .. me:GetDataString() .. "_KILLED_EARTH_TROLL", me, hero, false)
    return true
end

local function HandleDarkwood4BuddyGreeting(quest, me)
    local hero = quest:GetHero()
    local nearest = hero and quest:GetNearestWithScriptName(hero, "DarkwoodTrader") or nil
    if nearest and not nearest:IsNull() then
        quest:SetStateString("TraderToTalk", nearest:GetDataString())
    end

    local buddy = quest:GetThingWithScriptName("TE_CampTrader_A")
    if buddy and not buddy:IsNull() and buddy:IsAlive() then
        StopFollowingHero(quest, me)
        if not AcquireTraderControl(quest, me) then return false end

        local buddyPos = buddy:GetPos()
        if not MoveTraderToPosBlocking(quest, me, buddyPos, 5.0, 3.0, ENTITY_MOVE_WALK) then
            me:ReleaseControl()
            return false
        end

        local healEffect = quest:CreateEffectAtPos("HEAL_LEVEL2", me:GetPos(), 0.0, false, false)
        quest:ModifyThingHealth(me, 1000.0, false)

        local ds = me:GetDataString()
        if ds == quest:GetStateString("TraderToTalk") then
            local convID = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(convID, buddy)
            quest:AddLineToConversation(convID, "TEXT_QST_067_" .. ds .. "_GREET_ALLY_10", me, buddy, false)
            quest:AddLineToConversation(convID, "TEXT_QST_067_" .. ds .. "_GREET_ALLY_RESPONSE", buddy, me, false)
            quest:AddLineToConversation(convID, "TEXT_QST_067_" .. ds .. "_GREET_ALLY_20", me, buddy, false)

            if not quest:Pause(2.0) then
                me:ReleaseControl()
                return false
            end
            if healEffect and not healEffect:IsNull() then
                quest:RemoveThing(healEffect, false, true)
            end
            while quest:IsConversationActive(convID) do
                if not quest:NewScriptFrame(me) or not me:IsAlive() then
                    me:ReleaseControl()
                    return false
                end
            end
        else
            me:PlayAnimation_NonBlocking("STANDARD_WAVE", false, false, false)
            while me:IsPerformingScriptTask() do
                if not quest:NewScriptFrame(me) or not me:IsAlive() then
                    me:ReleaseControl()
                    return false
                end
            end
            if not quest:Pause(2.0) then
                me:ReleaseControl()
                return false
            end
        end

        GreetedBuddy = true
        if healEffect and not healEffect:IsNull() and healEffect:IsAlive() then
            quest:RemoveThing(healEffect, false, true)
        end
        me:ReleaseControl()
        FollowHero(quest, me)
    end
    return true
end

function Init(quest, me)
    BrainState      = 0
    CurrentAIState  = 0
    PreviousAIState = 0
    Infected        = 0
    GreetedBuddy    = false
    LeadToCamp      = false
    InSafeZone      = false
    TraderHealthID  = nil

    local ds = me:GetDataString()
    if ds == "INFECTED" then
        BrainState = 1
    end

    EnsureTimers(quest)
    quest:SetTimer(IncubationTimerID, 0)
    quest:SetTimer(FollowCommentTimerID, 0)
    quest:SetTimer(BanterTimerID, 60)

    quest:MiniMapAddMarker(me, "HUD_ORB_GREEN_SMALL")
    quest:SetThingPersistent(me, true)
    quest:SetEntityAsFollowingHeroThroughTeleporters(me, false)

    if ds == "INFECTED" then
        quest:EntitySetWillBeUsingNarrator(me, "INFECTED_TRADER")
    elseif ds == "SCARED" then
        quest:EntitySetWillBeUsingNarrator(me, "SCARED_TRADER")
    elseif ds == "FRIENDLY" then
        quest:EntitySetWillBeUsingNarrator(me, "FRIENDLY_TRADER")
    end
end

function OnPersist(quest, me, context)
    BrainState = quest:PersistTransferInt(context, "BrainState", BrainState)
end

function OnPredicateFail(quest, me)
    if IncubationTimerID >= 0 and (quest:GetTimer(IncubationTimerID) or 0) > 0 then
        local count = (quest:GetStateInt("TradersStillAliveCounter") or 0) - 1
        quest:SetStateInt("TradersStillAliveCounter", count)

        local ct = quest:GetStateInt("CommentTimerID") or -1
        if ct >= 0 then
            quest:SetTimer(ct, 0)
        end

        local nearTrader = FindNearestOtherTrader(quest, me)
        if me:MsgIsKilledBy("SCRIPT_NAME_HERO") then
            MakeTraderComment(quest, "HERO_KILLED_TRADER", nearTrader, false)
        elseif count == 2 then
            MakeTraderComment(quest, "TRADER_DIED", nearTrader, true)
        elseif count == 1 then
            MakeTraderComment(quest, "LAST_TRADER", nearTrader, false)
        end

        quest:SetMasterGameState("DarkwoodAllTradersAlive", false)
    end
end

function Main(quest, me)
    EnsureTimers(quest)

    if not quest:NewScriptFrame(me) or not me:IsAlive() then return end

    while not quest:GetStateBool("IntroFinished") do
        if not quest:NewScriptFrame(me) or not me:IsAlive() then return end
        me:MsgIsTalkedToBy("SCRIPT_NAME_HERO")
    end

    if BrainState == 1 then
        if not HandleInfectedIntro(quest, me) then
            return
        end
    end

    SetBrainState(quest, me, 2)
    quest:SetStateInt(
        "TradersStillAliveCounter",
        (quest:GetStateInt("TradersStillAliveCounter") or 0) + 1
    )
    quest:SetTimer(BanterTimerID, 30)

    while true do
        if not LeadToCamp and quest:IsRegionLoaded("BarrowFields") then
            if not HandleBarrowFieldsLead(quest, me) then return end
        end

        if quest:GetStateBool("EndStarted") then
            break
        end

        if quest:GetStateBool("TradersShouldBeScared") then
            if not HandleRockTrollFear(quest, me) then return end
        end

        local dw4Loaded = quest:IsRegionLoaded("Darkwood4")
        if not InSafeZone and dw4Loaded then
            quest:EntitySetAsScared(me, false)
            InSafeZone = true
        elseif InSafeZone and not dw4Loaded then
            quest:EntitySetAsScared(me, true)
            InSafeZone = false
        end

        if not GreetedBuddy and dw4Loaded then
            if not HandleDarkwood4BuddyGreeting(quest, me) then return end
        end

        if (quest:GetStateInt("BalverinesToSurpriseHeroNeeded") or 0) > 0 and not InSafeZone then
            quest:EntitySetAsScared(me, true)
        end

        -- Incubation countdown runs only for Infected traders outside Darkwood4/BarrowFields after SavedInMiddle
        if Infected == 0
            or not quest:GetStateBool("SavedInMiddle")
            or dw4Loaded
            or quest:IsRegionLoaded("BarrowFields")
        then
            quest:SetTimer(IncubationTimerID, TE_TRADER_TO_BALVERINE_DELAY)
        end

        local incLeft = quest:GetTimer(IncubationTimerID) or 0
        if incLeft <= 0 then
            quest:SetStateInt(
                "TradersStillAliveCounter",
                (quest:GetStateInt("TradersStillAliveCounter") or 0) - 1
            )
            me:ReleaseControl()
            TurnToBalv(quest, me)
            while me:IsAlive() do
                if not quest:NewScriptFrame(me) then return end
            end
            return
        elseif incLeft < TE_TRADER_HIGH_INFECTION_TIME and Infected < 4 then
            if MakeTraderComment(quest, "INFECTED_HIGH", me, false) then
                Infected = 4
            end
        elseif incLeft < TE_TRADER_MEDIUM_INFECTION_TIME and Infected < 3 then
            if MakeTraderComment(quest, "INFECTED_MEDIUM", me, false) then
                Infected = 3
            end
        elseif incLeft < TE_TRADER_LOW_INFECTION_TIME and Infected < 2 then
            if MakeTraderComment(quest, "INFECTED_LOW", me, false) then
                Infected = 2
            end
        end

        -- Hit / spell reactions (ignoring Hero Heal Life spell = 14)
        local anyHitOrSpell = me:MsgIsHitBy("") or me:MsgIsHitByAnySpecialAbilityFrom("")
        local wasHealFromHero = me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO")
        if anyHitOrSpell and not wasHealFromHero then
            quest:SetTimer(FollowCommentTimerID, 5)
            local ct = quest:GetStateInt("CommentTimerID") or -1

            if (quest:GetHealth(me) or 0.0) > 5.0 then
                local heroHitOrAggroSpell = me:MsgIsHitBy("SCRIPT_NAME_HERO")
                    or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO") and not wasHealFromHero)

                if not heroHitOrAggroSpell then
                    MakeTraderComment(quest, "UNDER_ATTACK", me, false)
                    if ct >= 0 then quest:SetTimer(ct, 3) end
                else
                    MakeTraderComment(quest, "HERO_HIT_ME", me, false)
                    if ct >= 0 then quest:SetTimer(ct, 2) end
                end
            end
        end

        -- Periodic banter / follow state remarks
        if CurrentAIState == PreviousAIState then
            if (quest:GetTimer(BanterTimerID) or 0) <= 0 and not LeadToCamp then
                local said = false
                if (quest:GetStateInt("TradersStillAliveCounter") or 0) == 1 then
                    said = MakeTraderComment(quest, "BANTER_SOLO", me, false)
                else
                    local timesBantered = quest:GetStateInt("TimesBantered") or 0
                    if timesBantered == 0 then
                        said = MakeTraderComment(quest, "BANTER_FIRST", me, true)
                    elseif timesBantered == 1 then
                        said = MakeTraderComment(quest, "BANTER_SECOND", me, true)
                    elseif timesBantered == 2 then
                        said = MakeTraderComment(quest, "BANTER_THIRD", me, true)
                    elseif timesBantered == 3 then
                        said = MakeTraderComment(quest, "BANTER_FOURTH", me, true)
                    else
                        said = MakeTraderComment(quest, "BANTER", me, false)
                    end
                end

                if said then
                    quest:SetTimer(BanterTimerID, math.random(0, 19) + 30)
                    quest:SetStateInt("TimesBantered", (quest:GetStateInt("TimesBantered") or 0) + 1)
                else
                    quest:SetTimer(BanterTimerID, math.random(0, 14) + 25)
                end
            end
        else
            if (quest:GetTimer(FollowCommentTimerID) or 0) <= 0 and CurrentAIState == 2 then
                MakeTraderComment(quest, "FOLLOWING", me, false)
                quest:SetTimer(FollowCommentTimerID, 10)
            end
        end

        PreviousAIState = CurrentAIState
        CurrentAIState = me:GetCurrentStateGroupType()

        if not quest:NewScriptFrame(me) or not me:IsAlive() then
            return
        end
    end

    -- EndStarted: move to BarrowFields camp and thank the hero
    if TraderHealthID ~= nil then
        quest:RemoveQuestInfoElement(TraderHealthID)
        TraderHealthID = nil
    end
    quest:MiniMapRemoveMarker(me)

    local traderEndPos = quest:GetThingWithScriptName("TraderEndPos")
    StopFollowingHero(quest, me)
    quest:EntitySetAsScared(me, false)

    local hp = quest:GetHealth(me) or 0.0
    quest:ModifyThingHealth(me, 30.0 - hp, false)

    if not AcquireTraderControl(quest, me) then return end

    if traderEndPos and not traderEndPos:IsNull() then
        while quest:IsDistanceBetweenThingsOver(me, traderEndPos, 7.0) do
            if not me:IsPerformingScriptTask() then
                me:MoveToThing_NonBlocking(traderEndPos, 4.0, ENTITY_MOVE_RUN)
            end
            if not quest:NewScriptFrame(me) or not me:IsAlive() then
                me:ReleaseControl()
                return
            end
        end
    end

    me:ReleaseControl()

    local ds = me:GetDataString()
    while true do
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if not AcquireTraderControl(quest, me) then return end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if (quest:GetHealth(me) or 0.0) > 0.0 then
                local hero = quest:GetHero()
                if hero then
                    me:Speak(hero, "TEXT_QST_067_" .. ds .. "_THANKS", GROUP_SELECT_NONE, false, true, false)
                end
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            me:ReleaseControl()
        end

        if not quest:NewScriptFrame(me) or not me:IsAlive() then
            return
        end
    end
end
