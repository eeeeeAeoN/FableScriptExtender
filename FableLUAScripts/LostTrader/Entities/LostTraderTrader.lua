-- LostTraderTrader entity script (ported from NScript::CV_LostTraderScript::CLostTraderTrader)

local GROUP_SELECT_NONE           = 0
local SCRIPT_AI_PRIORITY_HIGH     = 3
local SCRIPT_AI_PRIORITY_HIGHEST  = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

local stateBrain      = 1
local YellForHelp     = 0
local YellAtHero      = 0
local RandomComment   = 0
local PredicateFailed = false

local YELL_FOR_HELP_LINES = {
    [0] = "TEXT_QST_042_LOSTTRADER_LOST",
    [1] = "TEXT_QST_042_LOSTTRADER_ANYONE",
    [2] = "TEXT_QST_042_LOSTTRADER_ANYBODY",
    [3] = "TEXT_QST_042_LOSTTRADER_STUPID",
    [4] = "TEXT_QST_042_LOSTTRADER_BROTHER",
    [5] = "TEXT_QST_042_LOSTTRADER_WHCIHWAY",
}

local YELL_AT_HERO_LINES = {
    [0] = "TEXT_QST_042_LOSTTRADER_HEAR",
    [1] = "TEXT_QST_042_LOSTTRADER_HERE",
    [2] = "TEXT_QST_042_LOSTTRADER_CAN_HEAR",
    [3] = "TEXT_QST_042_LOSTTRADER_THISWAY",
    [4] = "TEXT_QST_042_LOSTTRADER_WHO",
    [5] = "TEXT_QST_042_LOSTTRADER_HELP",
}

local RANDOM_COMMENT_LINES = {
    [0] = "TEXT_QST_042_LOSTTRADER_QUICK",
    [1] = "TEXT_QST_042_LOSTTRADER_FOLLOW",
    [2] = "TEXT_QST_042_LOSTTRADER_SCARY",
    [3] = "TEXT_QST_042_LOSTTRADER_STUPID",
    [4] = "TEXT_QST_042_LOSTTRADER_BROTHER",
    [5] = "TEXT_QST_042_LOSTTRADER_BANTER",
}

function Init(quest, me)
    stateBrain      = 1
    YellForHelp     = 0
    YellAtHero      = 0
    RandomComment   = 0
    PredicateFailed = false

    quest:EntitySetAsAllowedToFollowHero(me, true)
    quest:EntitySetAsScared(me, true)
    quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_OPTIONAL")
    quest:SetEntityAsRegionFollowing(me, quest:GetHero(), false)
    quest:EntitySetAsAllowedToChangeRegionFollowingState(me, false)
end

function OnPersist(quest, me, context)
    stateBrain = quest:PersistTransferInt(context, "stateBrain", stateBrain)
end

function OnPredicateFail(quest, me)
    if PredicateFailed then return end
    PredicateFailed = true
    local S = LostTraderState
    if me:MsgIsKilledBy("") then
        S.ReasonForFailure    = 0
        S.g_bLostTraderKilled = true
    end
end

local function CheckAlive(quest, me)
    if me:MsgIsKilledBy("") then
        OnPredicateFail(quest, me)
        return false
    end
    return me:IsAlive()
end

local function SayLine(quest, me, key)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return end
    local cid = quest:AddNewConversation(me, false, false)
    quest:AddPersonToConversation(cid, hero)
    quest:AddLineToConversation(cid, key, me, hero, false)
end

local function CheckFriendlyFireAllyReset(quest, me)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return end

    local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
        or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
            and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

    if hitByHero then
        quest:EntitySetThingAsAllyOfThing(me, hero)
        quest:EntitySetThingAsAllyOfThing(hero, me)
    end
end

local function TraderYellForHelp(quest, me)
    local idx = YellForHelp
    if idx > 5 then
        idx = math.random(0, 4)
    end
    SayLine(quest, me, YELL_FOR_HELP_LINES[idx] or YELL_FOR_HELP_LINES[5])
    YellForHelp = YellForHelp + 1
end

local function TraderYellAtHero(quest, me)
    local idx = YellAtHero
    if idx > 5 then
        idx = math.random(0, 4)
    end
    SayLine(quest, me, YELL_AT_HERO_LINES[idx] or YELL_AT_HERO_LINES[5])
    YellAtHero = YellAtHero + 1
end

local function MakeRandomComment(quest, me)
    local idx = RandomComment
    RandomComment = RandomComment + 1
    if idx > 5 then
        RandomComment = 6
        idx = math.random(0, 4)
    end
    SayLine(quest, me, RANDOM_COMMENT_LINES[idx] or RANDOM_COMMENT_LINES[5])
end

function Main(quest, me)
    local S = LostTraderState
    local C = LostTraderConstants

    if not quest:NewScriptFrame() then return end
    if not CheckAlive(quest, me) then return end

    local hasControl = false
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGH) do
        if not CheckAlive(quest, me) or not quest:NewScriptFrame() then return end
    end
    hasControl = true

    while true do
        local hero = quest:GetHero()

        if stateBrain == 1 then
            while hero and not hero:IsNull() and quest:IsDistanceBetweenThingsOver(me, hero, C.OuterTraderDistance) do
                CheckFriendlyFireAllyReset(quest, me)
                if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
                    if hasControl then me:ReleaseControl() end
                    return
                end
                hero = quest:GetHero()
            end
            stateBrain = 2

        elseif stateBrain == 2 then
            local yellTimer = quest:RegisterTimer()
            quest:SetTimer(yellTimer, math.random(2, 4))

            -- Outer distance band (50.0 .. 110.0)
            while hero and not hero:IsNull() and quest:IsDistanceBetweenThingsOver(me, hero, C.MiddleTraderDistance) do
                if math.random(0, C.TraderYellForHelpRandomValue - 1) == 0 and quest:GetTimer(yellTimer) == 0 then
                    TraderYellForHelp(quest, me)
                    quest:SetTimer(yellTimer, math.random(5, 7))
                end

                CheckFriendlyFireAllyReset(quest, me)

                if quest:IsDistanceBetweenThingsOver(me, hero, C.OuterTraderDistance) then
                    stateBrain = 1
                    break
                end

                if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
                    quest:DeregisterTimer(yellTimer)
                    if hasControl then me:ReleaseControl() end
                    return
                end
                hero = quest:GetHero()
            end

            if stateBrain ~= 1 and hero and not hero:IsNull() then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)

                -- Inner distance band (12.0 .. 50.0)
                while quest:IsDistanceBetweenThingsOver(me, hero, C.InnerTraderDistance) do
                    if math.random(0, C.TraderYellAtHeroRandomValue - 1) == 0 and quest:GetTimer(yellTimer) == 0 then
                        TraderYellAtHero(quest, me)
                        quest:SetTimer(yellTimer, math.random(5, 6))
                    end

                    CheckFriendlyFireAllyReset(quest, me)

                    if quest:IsDistanceBetweenThingsOver(me, hero, C.MiddleTraderDistance) then
                        break
                    end

                    if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
                        quest:DeregisterTimer(yellTimer)
                        if hasControl then me:ReleaseControl() end
                        return
                    end
                    hero = quest:GetHero()
                end

                if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, C.InnerTraderDistance) then
                    stateBrain = 3
                end
            end

            quest:DeregisterTimer(yellTimer)

        elseif stateBrain == 3 then
            if hasControl then me:ReleaseControl(); hasControl = false end
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not CheckAlive(quest, me) or not quest:NewScriptFrame() then return end
            end
            hasControl = true

            hero = quest:GetHero()
            while hero and not hero:IsNull() and quest:IsDistanceBetweenThingsOver(me, hero, 3.0) do
                CheckFriendlyFireAllyReset(quest, me)
                if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
                    if hasControl then me:ReleaseControl() end
                    return
                end
                hero = quest:GetHero()
            end

            me:ClearCommands()
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
                me:Speak(hero, "TEXT_QST_042_LOSTTRADER_INTRO_10", GROUP_SELECT_NONE, false, true, false)
                while me:IsPerformingScriptTask() do
                    if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        if hasControl then me:ReleaseControl() end
                        return
                    end
                end
            end

            if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
                me:Speak(hero, "TEXT_QST_042_LOSTTRADER_INTRO_20", GROUP_SELECT_NONE, false, true, false)
                while me:IsPerformingScriptTask() do
                    if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        if hasControl then me:ReleaseControl() end
                        return
                    end
                end
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if hasControl then me:ReleaseControl(); hasControl = false end
            stateBrain = 4

        elseif stateBrain == 4 then
            quest:DisplayQuestInfo(true)
            quest:AddQuestInfoBarHealth(me, { R = 0, G = 0, B = 255, A = 255 }, "HUD_QUEST_ICON_TRADER_HAT_01", 1.0)
            if hero and not hero:IsNull() then
                quest:EntityFollowThing(me, hero, 1.0, true)
            end
            quest:EntitySetOpinionReactionsEnabled(me, false)

            if hasControl then me:ReleaseControl(); hasControl = false end
            S.ReachedTrader = true

            local speakTimer = quest:RegisterTimer()
            quest:SetTimer(speakTimer, 5)
            local brother = quest:GetThingWithScriptName("LostTraderBrother")

            while brother and not brother:IsNull()
                  and not quest:IsDistanceBetweenThingsUnder(me, brother, C.DistanceForBrotherToReunite) do
                if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                    quest:StartMovieSequence()
                    quest:PauseAllNonScriptedEntities(true)
                    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                        if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
                            quest:PauseAllNonScriptedEntities(false)
                            quest:EndMovieSequence()
                            quest:DeregisterTimer(speakTimer)
                            return
                        end
                    end
                    hasControl = true

                    hero = quest:GetHero()
                    if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
                        me:Speak(hero, "TEXT_QST_042_LOSTTRADER_GET_BACK", GROUP_SELECT_NONE, false, true, false)
                        while me:IsPerformingScriptTask() do
                            if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
                                quest:PauseAllNonScriptedEntities(false)
                                quest:EndMovieSequence()
                                me:ReleaseControl()
                                quest:DeregisterTimer(speakTimer)
                                return
                            end
                        end
                    end

                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    me:ReleaseControl()
                    hasControl = false
                end

                CheckFriendlyFireAllyReset(quest, me)

                if me:MsgIsHitBy("") then
                    SayLine(quest, me, "TEXT_QST_042_LOSTTRADER_QUICK")
                end

                if not S.g_bTraderHit then
                    if math.random(0, C.TraderCommentRandomValue - 1) ~= 0 and quest:GetTimer(speakTimer) == 0 then
                        quest:SetTimer(speakTimer, math.random(10, 14))
                        quest:EntitySetOpinionReactionsEnabled(me, true)
                        MakeRandomComment(quest, me)
                    end
                end

                if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
                    quest:DeregisterTimer(speakTimer)
                    if hasControl then me:ReleaseControl() end
                    return
                end
                brother = quest:GetThingWithScriptName("LostTraderBrother")
            end

            quest:DeregisterTimer(speakTimer)
            quest:EntitySetAsScared(me, false)
            quest:EntityStopFollowing(me)
            if hasControl then me:ReleaseControl(); hasControl = false end
            stateBrain = 5

        else
            -- stateBrain == 5: reunited, wait for cleanup
        end

        if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
            if hasControl then me:ReleaseControl() end
            return
        end
    end
end
