-- Shadow.lua
-- Entity script for Shadow in Q_Arena
-- Ported from NScript::CQ_ArenaScript::CShadow

local GROUP_SELECT_NONE = 0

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
    [0] = { "TEXT_QST_005_V2_ARENA_SHADOW_FIRST_HINT",   1 },
    [1] = { "TEXT_QST_005_V2_ARENA_SHADOW_SECOND_HINT",  2 },
    [2] = { "TEXT_QST_005_V2_ARENA_SHADOW_THIRD_HINT",   3 },
    [3] = { "TEXT_QST_005_V2_ARENA_SHADOW_FOURTH_HINT",  4 },
    [4] = { "TEXT_QST_005_V2_ARENA_SHADOW_FIFTH_HINT",   5 },
    [5] = { "TEXT_QST_005_V2_ARENA_SHADOW_SIXTH_HINT",   6 },
    [6] = { "TEXT_QST_005_V2_ARENA_SHADOW_SEVENTH_HINT", 5 },
}

local function NextHint()
    local entry = HINTS[HintNumber] or HINTS[6]
    HintNumber = entry[2]
    return entry[1]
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

    quest:SetCreatureBrain(me, "BRAIN_ARENA_CELLS")
    local pt = quest:GetThingWithScriptName("ShadowPoint")
    if pt and not pt:IsNull() and pt:IsAlive() then
        quest:SetWanderCentrePoint(me, pt:GetPos())
        quest:SetWanderMinDistance(me, 0.0)
        quest:SetWanderMaxDistance(me, 5.0)
    end

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if me:IsTalkedToByHero() then
                local line
                if S.ArenaState == 3 and not EarlyTalk then
                    line = "TEXT_QST_005_V2_ARENA_SHADOW_FIRST_CHAT_PRE_CHAM"
                    EarlyTalk = true
                elseif S.ArenaState == 5 and not ChamTalk then
                    line = "TEXT_QST_005_V2_ARENA_SHADOW_FIRST_CHAT_POST_CHAM"
                    ChamTalk = true
                else
                    line = NextHint()
                end
                S.SpeakCellsNPC(quest, me, hero, line, GROUP_SELECT_NONE)
            end

            if S.HitByHero(me) then
                S.HandleCellsNPCHit(quest, me, hero, "TEXT_QST_005_V2_ARENA_SHADOW_ATTACKED")
            end
        end

        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
end
