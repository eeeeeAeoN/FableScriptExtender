-- CellWhisper.lua
-- Entity script for CellWhisper in Q_Arena
-- Ported from NScript::CQ_ArenaScript::CCellWhisper

local GROUP_SELECT_NONE = 0

local ROUND_COMMENTS = {
    [0] = "TEXT_QST_005_V2_ARENA_WHISPER_COMMENT_THIRD_ROUND",
    [1] = "TEXT_QST_005_V2_ARENA_WHISPER_COMMENT_FOURTH_ROUND",
    [2] = "TEXT_QST_005_V2_ARENA_WHISPER_COMMENT_FIFTH_ROUND",
    [3] = "TEXT_QST_005_V2_ARENA_WHISPER_COMMENT_SIXTH_ROUND",
    [4] = "TEXT_QST_005_V2_ARENA_WHISPER_COMMENT_SEVENTH_ROUND",
}

function Main(quest, me)
    local S = ArenaState
    if not me:IsAlive() then return end

    quest:EntitySetOpinionReactionsEnabled(me, false)
    quest:EntityUnsetAsOpinionSource(me)
    quest:EntitySetInFaction(me, "FACTION_HERO")
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)

    quest:SetCreatureBrain(me, "BRAIN_PASSIVE_OVERRIDE")
    local pt = quest:GetThingWithScriptName("FlickPoint")
    if pt and not pt:IsNull() and pt:IsAlive() then
        quest:SetWanderCentrePoint(me, pt:GetPos())
        quest:SetWanderMinDistance(me, 0.0)
        quest:SetWanderMaxDistance(me, 5.0)
    end
    quest:SetScriptingStateGroup(me, 4)

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if me:IsTalkedToByHero() then
                local span = math.max(1, S.ArenaRound - 2)
                local idx = math.random(0, span - 1)
                local line = ROUND_COMMENTS[idx] or ROUND_COMMENTS[0]
                S.SpeakCellsNPC(quest, me, hero, line, GROUP_SELECT_NONE)
            end

            if S.HitByHero(me) then
                S.HandleCellsNPCHit(quest, me, hero, "TEXT_QST_005_WHISPER_ENEMY_BEENHITATSTART_10")
            end
        end

        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
end
