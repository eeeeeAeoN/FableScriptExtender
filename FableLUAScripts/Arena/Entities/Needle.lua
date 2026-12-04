-- Needle.lua
-- Entity script for Needle in Q_Arena
-- Ported from NScript::CQ_ArenaScript::CNeedle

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

local function NextHint()
    if HintNumber == 0 then
        HintNumber = 1
        return "TEXT_QST_005_V2_ARENA_NEEDLE_FIRST_HINT"
    elseif HintNumber == 1 then
        HintNumber = 2
        return "TEXT_QST_005_V2_ARENA_NEEDLE_SECOND_HINT"
    elseif HintNumber == 2 then
        HintNumber = 3
        return "TEXT_QST_005_V2_ARENA_NEEDLE_THIRD_HINT"
    else
        HintNumber = 2
        return "TEXT_QST_005_V2_ARENA_NEEDLE_FOURTH_HINT"
    end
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
    local pt = quest:GetThingWithScriptName("NeedlePoint")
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
                    line = "TEXT_QST_005_V2_ARENA_NEEDLE_FIRST_CHAT_PRE_CHAM"
                    EarlyTalk = true
                elseif S.ArenaState == 5 and not ChamTalk then
                    line = "TEXT_QST_005_V2_ARENA_NEEDLE_FIRST_CHAT_POST_CHAM"
                    ChamTalk = true
                else
                    line = NextHint()
                end
                S.SpeakCellsNPC(quest, me, hero, line, GROUP_SELECT_NONE)
            end

            if S.HitByHero(me) then
                S.HandleCellsNPCHit(quest, me, hero, "TEXT_QST_005_V2_ARENA_NEEDLE_ATTACKED")
            end
        end

        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
end
