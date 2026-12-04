-- Roth.lua
-- Entity script for Roth in Q_Arena
-- Ported from NScript::CQ_ArenaScript::CRoth

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local GROUP_SELECT_NONE          = 0

local EarlyTalk  = false
local ChamTalk   = false
local HintNumber = 0

function OnPersist(quest, me, context)
    EarlyTalk  = quest:PersistTransferBool(context, "EarlyTalk", EarlyTalk)
    ChamTalk   = quest:PersistTransferBool(context, "ChamTalk", ChamTalk)
    HintNumber = quest:PersistTransferInt(context, "HintNumber", HintNumber)
end

function Init(quest, me)
    quest:EntitySetOpinionReactionsEnabled(me, false)
    quest:EntitySetDeedReactionsEnabled(me, false)
end

local HINTS = {
    [0] = { "TEXT_QST_005_V2_ARENA_ROTH_FIRST_HINT",  1 },
    [1] = { "TEXT_QST_005_V2_ARENA_ROTH_SECOND_HINT", 2 },
    [2] = { "TEXT_QST_005_V2_ARENA_ROTH_THIRD_HINT",  3 },
    [3] = { "TEXT_QST_005_V2_ARENA_ROTH_FOURTH_HINT", 4 },
    [4] = { "TEXT_QST_005_V2_ARENA_ROTH_FIFTH_HINT",  5 },
    [5] = { "TEXT_QST_005_V2_ARENA_ROTH_SIXTH_HINT",  4 },
}

local function NextHint()
    local entry = HINTS[HintNumber] or HINTS[5]
    HintNumber = entry[2]
    return entry[1]
end

local function GetWimpLine(mult)
    if mult <= 1 then return "TEXT_QST_005_V2_ARENA_ROTH_SHORT_ARENA" end
    if mult <= 3 then return "TEXT_QST_005_V2_ARENA_ROTH_MIDDLE_ARENA" end
    if mult == 4 then return "TEXT_QST_005_V2_ARENA_ROTH_GOOD_ARENA" end
    return "TEXT_QST_005_V2_ARENA_ROTH_EXCELLENT_ARENA"
end

function Main(quest, me)
    local S = ArenaState
    if not me:IsAlive() then return end

    quest:EntityUnsetAsOpinionSource(me)
    quest:EntitySetInFaction(me, "FACTION_HERO")
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)

    while S.ArenaState == 2 do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:SetCreatureBrain(me, "BRAIN_PASSIVE_OVERRIDE")
    local rothPoint = quest:GetThingWithScriptName("RothPoint")
    if rothPoint and not rothPoint:IsNull() and rothPoint:IsAlive() then
        quest:SetWanderCentrePoint(me, rothPoint:GetPos())
        quest:SetWanderMinDistance(me, 0.0)
        quest:SetWanderMaxDistance(me, 4.0)
    end
    quest:SetScriptingStateGroup(me, 4)
    quest:SetThingHasInformation(me, false, true, false)

    local tellHeroTimer = quest:RegisterTimer()
    quest:SetTimer(tellHeroTimer, 0)
    local goingToTellHero = 0

    while true do
        local hero = quest:GetHero()

        if S.PlayerLeaving then
            quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_ARENA_OBJECTIVE_05", "Arena", "KnotholeGlade")
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    quest:DeregisterTimer(tellHeroTimer)
                    return
                end
            end
            if hero and not hero:IsNull() then
                while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then
                        me:ReleaseControl()
                        quest:DeregisterTimer(tellHeroTimer)
                        return
                    end
                end
            end

            quest:StartMovieSequence("")
            quest:PauseAllNonScriptedEntities(true)
            quest:FixMovieSequenceCamera(true)
            quest:PlayCutscene(
                "CS_ARENA_ROTHWIMP",
                { Hero = hero, Roth = me },
                nil,
                { ["$SAY"] = GetWimpLine(S.GoldMultiplier) },
                true
            )
            quest:FixMovieSequenceCamera(false)
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

            if hero and not hero:IsNull() then hero:ReleaseControl() end
            me:ReleaseControl()

            S.PlayerLeaving = false
            EarlyTalk = true
            ChamTalk  = true
        end

        if S.ArenaState == 5 and hero and not hero:IsNull() then
            if goingToTellHero == 0 then
                quest:SetTimer(tellHeroTimer, 10)
                goingToTellHero = 1
            elseif goingToTellHero == 1 then
                if quest:GetTimer(tellHeroTimer) <= 0 then
                    quest:SetWanderCentrePoint(me, hero:GetPos())
                    quest:SetTimer(tellHeroTimer, 3)
                    goingToTellHero = 2
                end
            elseif goingToTellHero == 2 then
                if quest:IsDistanceBetweenThingsUnder(me, hero, 5.0) then
                    local cid = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(cid, hero)
                    quest:AddLineToConversation(cid, "TEXT_QST_005_V2_ARENA_ROTH_COME_ON", me, hero, false)
                    if rothPoint and not rothPoint:IsNull() and rothPoint:IsAlive() then
                        quest:SetWanderCentrePoint(me, rothPoint:GetPos())
                    end
                    quest:SetTimer(tellHeroTimer, 10)
                    goingToTellHero = 1
                elseif quest:GetTimer(tellHeroTimer) <= 0 then
                    quest:SetWanderCentrePoint(me, hero:GetPos())
                    quest:SetTimer(tellHeroTimer, 3)
                end
            end
        end

        if hero and not hero:IsNull() then
            if me:IsTalkedToByHero() then
                local line
                if S.ArenaState == 3 and not EarlyTalk then
                    line = "TEXT_QST_005_V2_ARENA_ROTH_FIRST_CHAT_PRE_CHAM"
                    EarlyTalk = true
                elseif S.ArenaState == 5 and not ChamTalk then
                    line = "TEXT_QST_005_V2_ARENA_ROTH_FIRST_CHAT_POST_CHAM"
                    ChamTalk = true
                else
                    line = NextHint()
                end
                S.SpeakCellsNPC(quest, me, hero, line, GROUP_SELECT_NONE)
            end

            if S.HitByHero(me) then
                S.HandleCellsNPCHit(quest, me, hero, "TEXT_QST_005_V2_ARENA_ROTH_ATTACKED")
            end
        end

        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(tellHeroTimer)
            return
        end
    end
end
